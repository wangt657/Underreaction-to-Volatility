%macro vixbeta(beginyear, endyear);

ods exclude all;
ods noresults;

%local START END sfilter msfvars msevars beginyear0;
options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;

%let START=01JAN&beginyear;  
%let END  =31DEC&endyear;
%let sfilter = (exchcd in (1 2 3) and shrcd in (10,11));
%let msfvars = permno date ret;
%let msevars = exchcd shrcd;

%crspmerge(s=d,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

proc sql;
create table _crsp2
as select a.*, intnx('month',a.date,0,'E') as rankdate, b.mktrf, (b.mktrf+b.rf)**2 as mktsqr, a.ret-b.rf as exret
from crsp_d(where=(not missing(ret) and ret>=-1)) a left join ff.factors_daily b
on a.date=b.date;
quit;


data vix;
set storage.vixfactorday1;
if dvix>0 then dvixpos=dvix; else dvixpos=0;
if dvix>0 then posind=1; else posind=0;
monthend=intnx('month',date,0,'E');
run;

proc sort data=vix; by monthend; run;
proc means data=vix noprint; by monthend; output out=vixcount sum(posind)=pnum; run;

proc sql;
create table _crsp2
as select a.*, b.dvix, b.dvixpos, a.mktrf/b.lagvix as mktrfsc, a.mktsqr/(b.lagvix**2) as mktsqrsc, b.dvix/b.lagvix as dvixsc
from _crsp2 a left join vix b
on a.date=b.futdate;
quit;

data _crsp2;
set _crsp2;
exret=exret*100;
mktrf=mktrf*100;
mktsqr=mktsqr*10000;
mktrfsc=mktrfsc*100;
mktsqrsc=mktsqrsc*10000;
run;

proc sort data=_crsp2; by permno rankdate; run;
proc reg data=_crsp2(where=(not missing (exret) and not missing(mktrf) and not missing(dvix))) noprint edf outest=storage.vixbeta;
      model exret=mktrf dvix;
	  by permno rankdate;
run;

proc reg data=_crsp2(where=(not missing (exret) and not missing(mktrf) and not missing(dvix))) 
noprint edf outest=vixbetajoint;
      model exret=mktrf dvix dvixpos;
	  by permno rankdate;
run;

proc reg data=_crsp2(where=(not missing (exret) and not missing(mktrf))) noprint edf outest=mktbeta;
      model exret=mktrf;
	  by permno rankdate;
run;

proc reg data=_crsp2(where=(not missing (exret) and not missing(dvix))) noprint edf outest=vixbetasingle;
      model exret=dvix;
	  by permno rankdate;
run;

proc reg data=_crsp2(where=(not missing (exret) and not missing(mktrf) and not missing(dvix) and not missing(mktsqr))) 
noprint edf outest=vixbeta3f;
      model exret=mktrf mktsqr dvix;
	  by permno rankdate;
run;

proc reg data=_crsp2(where=(not missing (exret) and not missing(mktrfsc) and not missing(dvixsc) and not missing(mktsqrsc))) 
noprint edf outest=vixbeta3fsc;
      model exret=mktrfsc mktsqrsc dvixsc;
	  by permno rankdate;
run;

proc sql;
create table storage.vixbeta
as select a.*, b.mktrf as mktbetasingle
from storage.vixbeta a left join mktbeta b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;

proc sql;
create table storage.vixbeta
as select a.*, b.dvix as vixbetasingle
from storage.vixbeta a left join vixbetasingle b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;


proc sql;
create table storage.vixbeta
as select a.*, b.mktsqr as coskew, b.dvix as vixbeta3f, b.mktrf as mktbeta3f
from storage.vixbeta a left join vixbeta3f b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;

proc sql;
create table storage.vixbeta
as select a.*, b.mktsqrsc as coskewsc, b.dvixsc as vixbeta3fsc, b.mktrfsc as mktbeta3fsc
from storage.vixbeta a left join vixbeta3fsc b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;


proc sql;
create table storage.vixbeta
as select a.*, b.dvixpos+b.dvix as vixbetapos, b.dvix as vixbetaneg, b.dvixpos
from storage.vixbeta a left join vixbetajoint b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;

data storage.vixbeta;
set storage.vixbeta; 
where (_edf_>14 or (_edf_>=12 and rankdate='30sep2001'd));
vixbeta=dvix;
mktbeta=mktrf;
keep rankdate permno mktbetasingle vixbeta mktbeta 
 vixbetapos vixbetaneg  
coskew vixbeta3f coskewsc vixbeta3fsc mktbeta3fsc 
mktbeta3f dvixpos ;
run;


%let beginyear0=%eval(&beginyear-1); 
%let START=01JAN&beginyear0;  
%let END  =31DEC&endyear;
%let sfilter = (exchcd in (1 2 3) and shrcd in (10,11));
%let msfvars = permno date prc shrout;
%let msevars = exchcd shrcd;

%crspmerge(s=m,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

proc sql;
create table storage.vixbeta
as select distinct a.*, abs(b.prc*b.shrout) as meone, abs(b.prc) as filterprc, b.exchcd
from storage.vixbeta a left join (select *, intnx('month',date,0,'E') as monthend from crsp_m) b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;

proc sql;
create table  storage.vixbeta
as select a.*, b.pnum, b._freq_-b.pnum as nnum
from storage.vixbeta a left join vixcount(where=(not missing(monthend))) b 
on a.rankdate=b.monthend;
quit;


proc sort data=crsp_m; by date; run;
data crsp_m; set crsp_m; me=abs(prc)*shrout; monthend=intnx('month',date,0,'E');run;

proc univariate data=crsp_m(where=(exchcd=1)) noprint;
   by monthend;
   var me;
   output out=nysebp pctlpts=20  pctlpre=me_ 
   pctlname=P20;
run;
 
 proc sql;
 create table storage.vixbeta
 as select a.*, b.me_p20
 from storage.vixbeta a left join nysebp b 
 on a.rankdate=b.monthend;
 quit;


ods exclude none;
ods results;

PROC DATASETS LIB=work NOlist MEMTYPE=view kill;RUN; QUIT;
PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;


%mend;
