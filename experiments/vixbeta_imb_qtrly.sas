%macro vixbeta_imb_qtrly();

ods exclude all;
ods noresults;

options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;

%let START=01JAN1993;  
%let END  =31DEC2020;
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
create table _crsp2
as select a.*, b.sto
from _crsp2 a left join storage.oibdata b 
on a.permno=b.permno
and a.date=b.date;
quit;

proc sort data=_crsp2; by permno rankdate ;run;
proc reg data=_crsp2(where=(not missing (sto) and not missing(dvix))) noprint edf outest=storage.vixbeta_sto_qtr;
      model sto=mktrf dvix;
	  by permno rankdate;
run;


data storage.vixbeta_sto_qtr;
set storage.vixbeta_sto_qtr; 
where _edf_>=40;
vixbeta=dvix;
keep rankdate permno vixbeta;
run;



%let START=01JAN1992;  
%let END  =31DEC2020;
%let sfilter = (exchcd in (1 2 3) and shrcd in (10,11));
%let msfvars = permno date prc shrout;
%let msevars = exchcd shrcd;

%crspmerge(s=m,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

proc sql;
create table storage.vixbeta_sto_qtr
as select distinct a.*, abs(b.prc*b.shrout) as meone, abs(b.prc) as filterprc, b.exchcd
from storage.vixbeta_sto_qtr a left join (select *, intnx('month',date,0,'E') as monthend from crsp_m) b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;


ods exclude none;
ods results;

PROC DATASETS LIB=work NOlist MEMTYPE=view kill;RUN; QUIT;
PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;


%mend;
