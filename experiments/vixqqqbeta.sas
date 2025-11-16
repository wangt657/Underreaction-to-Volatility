%macro vixqqqbeta(beginyear, endyear);

ods exclude all;
ods noresults;

%local START END sfilter msfvars msevars beginyear0;
options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;

%let sfilter = (exchcd in (2) and shrcd in (73));
%let START=01JAN&beginyear;  
%let END  =31DEC&endyear;
%let msfvars = permno date ret;
%let msevars = exchcd shrcd ticker;

%crspmerge(s=d,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

data storage.qqq; set crsp_d; where ticker="QQQ"; run;


%let sfilter = (exchcd in (1 2 3) and shrcd in (10,11));

%let msevars = exchcd shrcd;
%crspmerge(s=d,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

proc sql;
create table _crsp2
as select a.*, intnx('month',a.date,0,'E') as rankdate, b.mktrf, a.ret-b.rf as exret
from crsp_d(where=(not missing(ret) and ret>=-1)) a left join ff.factors_daily b
on a.date=b.date;
quit;


data vix;
set storage.vixfactorday1;
if dvix>0 then dvixpos=dvix; else dvixpos=0;
if dvix>0 then posind=1; else posind=0;
monthend=intnx('month',date,0,'E');
run;

proc sql;
create table vix 
as select a.*, b.ret as qqqret
from vix a left join storage.qqq b 
on a.futdate=b.date;
quit;


proc sort data=vix; by monthend; run;
proc means data=vix noprint; by monthend; output out=vixcount sum(posind)=pnum; run;

proc sql;
create table _crsp2
as select a.*, b.dvix, b.dvixpos, b.qqqret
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
qqqret=qqqret*100;
run;


proc sort data=_crsp2; by permno rankdate; run;
proc reg data=_crsp2(where=(not missing (exret) and not missing(qqqret) and not missing(dvix))) 
noprint edf outest=storage.vixqqqbeta;
      model exret=qqqret dvix;
	  by permno rankdate;
run;

proc reg data=_crsp2(where=(not missing (exret) and not missing(qqqret) and not missing(dvix))) 
noprint edf outest=vixbetajoint;
      model exret=qqqret dvix dvixpos;
	  by permno rankdate;
run;

proc sql;
create table storage.vixqqqbeta
as select a.*, b.dvixpos+b.dvix as vixbetapos, b.dvix as vixbetaneg, b.dvixpos
from storage.vixqqqbeta a left join vixbetajoint b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;

data storage.vixqqqbeta;
set storage.vixqqqbeta; 
where (_edf_>=14 or (_edf_>=12 and rankdate='30sep2001'd));
vixbeta=dvix;
qqqbeta=qqqret;
keep rankdate permno vixbeta qqqbeta 
 vixbetapos vixbetaneg ;
run;

proc sql;
create table storage.vixqqqbeta 
as select a.*, b.meone, b.filterprc, b.exchcd, b.pnum, b.nnum, b.me_p20
from storage.vixqqqbeta a left join storage.vixbeta b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;


ods exclude none;
ods results;

PROC DATASETS LIB=work NOlist MEMTYPE=view kill;RUN; QUIT;
PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;

%mend;

libname storage '/scratch/ou/wangtong';
%vixqqqbeta(2000, 2022);


%portrettable(vixbeta, vixqqqbeta, storage.vixout, ng=5, keepportret=1, portretname=vixportm, 
begindate='1Jan2001'd,enddate='30Nov2022'd, datafilter=filterprc>5 and exchcd=3,  
betalist=vixbeta  qqqbeta ,longterm=6, charnw=1);

