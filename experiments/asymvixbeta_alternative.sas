%macro asymvixbetaalt;
ods exclude all;
ods noresults;

options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;

%let START=01JAN1986;  
%let END  =31DEC2022;
%let sfilter = (exchcd in (1 2 3) and shrcd in (10,11));
%let msfvars = permno date ret;
%let msevars = exchcd shrcd;

%crspmerge(s=d,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

proc sql;
create table _crsp2
as select a.*, intnx('month',a.date,0,'E') as rankdate, b.mktrf,  a.ret-b.rf as exret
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
create table _crsp2
as select a.*, b.dvix, b.dvixpos
from _crsp2 a left join vix b
on a.date=b.futdate;
quit;

data _crsp2;
set _crsp2;
exret=exret*100;
mktrf=mktrf*100;
if mktrf<0 then mktrfneg=mktrf; else mktrfneg=0;
run;

proc sort data=_crsp2; by permno rankdate; run;


proc reg data=_crsp2(where=(not missing (exret) and not missing(mktrf) and not missing(dvix))) 
noprint edf outest=vixbetajoint;
      model exret=mktrf dvix dvixpos mktrfneg;
	  by permno rankdate;
run;

data storage.vixbetaasymalt;
set vixbetajoint; 
where (_edf_>=14 or (_edf_>=12 and rankdate='30sep2001'd));
vixbetaposalt=dvixpos+dvix;
vixbetanegalt=dvix;
run;
%mend;

