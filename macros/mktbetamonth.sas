%macro mktbetamonthly;

libname storage '/scratch/ou/wangtong';

options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;

%let START=01JAN1981;  
%let END  =31DEC2022;
%let sfilter = ;
%let msfvars = permno date ret;
%let msevars = exchcd shrcd ;

%crspmerge(s=m,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

proc sql;
create table crsp_mreg
as select a.permno, intnx('month',a.date,0,'E') as rankdate, b.ret, intnx('month',b.date,0,'E') as monthend
from crsp_m(where=(date>'1jan1985'd and exchcd in (1 2 3) and shrcd in (10,11))) a left join crsp_m(keep=permno date ret) b 
on a.permno=b.permno
and 0<=intck('month',b.date,a.date)<=35;
quit;

data mktret; 
set ff.factors_monthly;
where date>"&START"d;
monthend=intnx('month',date,0,'E');
keep monthend mktrf;
run;

proc sql;
create table crsp_mreg
as select a.*, b.mktrf
from crsp_mreg a left join mktret b 
on a.monthend=b.monthend;
quit;

proc sort data=crsp_mreg; by permno rankdate; run;

proc reg data=crsp_mreg(where=(rankdate>'1jan1985'd and not missing(ret))) edf outest=storage.mktbetam noprint;
by permno rankdate;
model ret=mktrf;
run;

%mend;