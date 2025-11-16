%macro vixbetawinsor(beginyear, endyear);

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
as select a.*, intnx('month',a.date,0,'E') as rankdate,  b.rf, b.mktrf+b.rf as mktret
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
as select a.*, b.dvix, b.dvixpos
from _crsp2 a left join vix b
on a.date=b.futdate;
quit;

data _crsp2;
set _crsp2;


if mktret>0 then do;
 if ret>4*mktret then ret=4*mktret;
 if ret<-2*mktret then ret=-2*mktret;
end;

else do;
 if ret<4*mktret then ret=4*mktret;
 if ret>-2*mktret then ret=-2*mktret;
end;

exret=(ret-rf)*100;
mktrf=(mktret-rf)*100;

drop ret mktret rf;
run;

proc sort data=_crsp2; by permno rankdate; run;
proc reg data=_crsp2(where=(not missing (exret) and not missing(mktrf) and not missing(dvix))) noprint edf 
outest=storage.vixbetawin;
      model exret=mktrf dvix;
	  by permno rankdate;
run;

proc reg data=_crsp2(where=(not missing (exret) and not missing(mktrf) and not missing(dvix))) 
noprint edf outest=vixbetajoint;
      model exret=mktrf dvix dvixpos;
	  by permno rankdate;
run;



proc sql;
create table storage.vixbetawin
as select a.*, b.dvixpos+b.dvix as vixbetapos, b.dvix as vixbetaneg, b.dvixpos
from storage.vixbetawin a left join vixbetajoint b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;

data storage.vixbetawin;
set storage.vixbetawin; 
where (_edf_>=14 or (_edf_>=12 and rankdate='30sep2001'd));
vixbeta=dvix;
mktbeta=mktrf;
keep rankdate permno vixbeta mktbeta 
 vixbetapos vixbetaneg  
 ;
run;

proc sql;
create table storage.vixbetawin
as select distinct a.*, b.meone, b.filterprc, b.exchcd, b.pnum, b.nnum, b.me_p20
from storage.vixbetawin a left join storage.vixbeta b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;

ods exclude none;
ods results;

PROC DATASETS LIB=work NOlist MEMTYPE=view kill;RUN; QUIT;
PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;


%mend;
