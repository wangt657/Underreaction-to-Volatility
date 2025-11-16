%macro vixbeta_qtrly(beginyear, endyear);

ods exclude all;
ods noresults;

options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;

%let START=01JAN&beginyear;  
%let END  =31DEC&endyear;
%let sfilter = (exchcd in (1 2 3) and shrcd in (10,11));
%let msfvars = permno date ret;
%let msevars = exchcd shrcd;

%crspmerge(s=d,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

proc sql;
create table _crsp2
as select a.*, intnx('qtr',a.date,0,'E') as rankdate, 
 b.dvix,  b.mktrf
from crsp_d(where=(not missing(ret) and ret>=-1)) a left join storage.vixfactorday1 b
on a.date=b.futdate;
quit;


proc sql;
create table vixfactor
as select *, intnx('qtr',futdate,0,'E') as rankdate
from storage.vixfactorday1;
quit;

proc reg data=vixfactor noprint;
by rankdate;
model dvix=mktrf;
output out=vixres
r=dvixres;
run;

proc sql;
create table _crsp2
as select a.*, b.dvixres, case when b.dvixres>0 then 1 else 0 end as dvixsign
from _crsp2 a left join vixres b 
on a.date=b.futdate;
quit;

proc sort data=_crsp2; by permno rankdate dvixsign; run;

data _crsp2;
 set _crsp2; 
if dvix>0 then dvixpos=dvix; else dvixpos=0; 
run;

proc reg data=_crsp2(where=(not missing (ret) and not missing(dvix))) noprint edf outest=storage.vixbeta_qtr;
      model ret=mktrf dvix;
	  by permno rankdate;
run;

proc reg data=_crsp2(where=(not missing (ret) and not missing(dvix))) noprint edf outest=vixbetaasym_qtr;
      model ret=mktrf dvixpos dvix;
	  by permno rankdate;
run;

proc means data=_crsp2(where=(not missing (ret) and not missing(dvix))) noprint; by permno rankdate dvixsign;
var ret; output out=monthlyret mean=ret; run;


data storage.vixbeta_qtr;
set storage.vixbeta_qtr; 
where _edf_>=40;
vixbeta=dvix;
keep rankdate permno vixbeta;
run;

proc sql;
create table storage.vixbeta_qtr
as select a.*, b.dvix as vixbetaneg, b.dvixpos+b.dvix as vixbetapos, b.dvix as vixbetaasym
from storage.vixbeta_qtr a left join vixbetaasym_qtr b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;


proc sql;
create table storage.vixbeta_qtr
as select a.*, b.ret as retposv
from storage.vixbeta_qtr a left join monthlyret(where=(dvixsign=1)) b
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;

proc sql;
create table storage.vixbeta_qtr
as select a.*, b.ret as retnegv
from storage.vixbeta_qtr a left join monthlyret(where=(dvixsign=0)) b
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;


%let beginyear0=%eval(&beginyear-1); 
%let START=01JAN&beginyear0;  
%let END  =31DEC&endyear;
%let sfilter = (exchcd in (1 2 3) and shrcd in (10,11));
%let msfvars = permno date prc shrout;
%let msevars = exchcd shrcd;

%crspmerge(s=m,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

proc sql;
create table storage.vixbeta_qtr
as select distinct a.*, abs(b.prc*b.shrout) as meone, abs(b.prc) as filterprc, b.exchcd
from storage.vixbeta_qtr a left join (select *, intnx('month',date,0,'E') as monthend from crsp_m) b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;


ods exclude none;
ods results;

PROC DATASETS LIB=work NOlist MEMTYPE=view kill;RUN; QUIT;
PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;


%mend;
