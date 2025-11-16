%macro fvixbeta(beginyear, endyear,suffix);

ods exclude all;
ods noresults;

%local START END sfilter msfvars msevars beginyear0;
options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;


%let sfilter = (exchcd in (1 2 3) );
%let START=01JAN&beginyear;  
%let END  =31DEC&endyear;
%let msfvars = permno date ret;
%let msevars = exchcd shrcd;
%crspmerge(s=d,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

proc sql;
create table _crsp2
as select a.*, intnx('month',a.date,0,'E') as rankdate, b.mktrf, a.ret-b.rf as exret
from crsp_d(where=(not missing(ret) and ret>=-1)) a left join ff.factors_daily b
on a.date=b.date;
quit;


proc sql;
create table _crsp2
as select a.*, b.mimicret
from _crsp2 a left join storage.mimicret b
on a.date=b.date;
quit;

data _crsp2;
set _crsp2;
exret=exret*100;
mktrf=mktrf*100;
run;


proc sort data=_crsp2; by permno rankdate; run;
proc reg data=_crsp2(where=(not missing (exret) and not missing(mktrf) and not missing(mimicret))) 
noprint edf outest=storage.fvixbeta&suffix;
      model exret=mktrf mimicret;
	  by permno rankdate;
run;



data storage.fvixbeta&suffix;
set storage.fvixbeta&suffix; 
where (_edf_>14 or (_edf_>=12 and rankdate='30sep2001'd));
fvixbeta=mimicret;
mktbeta=mktrf;
keep rankdate permno fvixbeta mktbeta ;
run;


%let beginyear0=%eval(&beginyear-1); 
%let START=01JAN&beginyear0;  
%let END  =31DEC&endyear;
%let sfilter = (exchcd in (1 2 3));
%let msfvars = permno date prc shrout;
%let msevars = exchcd shrcd;

%crspmerge(s=m,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

proc sql;
create table storage.fvixbeta&suffix
as select distinct a.*, abs(b.prc*b.shrout) as meone, abs(b.prc) as filterprc, b.exchcd, b.shrcd
from storage.fvixbeta&suffix a left join (select *, intnx('month',date,0,'E') as monthend from crsp_m) b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;


data storage.fvixbeta&suffix;
set storage.fvixbeta&suffix;
shrcd2=mod(shrcd,10);
shrcd1=int(shrcd/10);
if 6<=month(rankdate) then compyear=year(rankdate); else compyear=year(rankdate)-1; 
run;



ods exclude none;
ods results;

PROC DATASETS LIB=work NOlist MEMTYPE=view kill;RUN; QUIT;
PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;

%mend;



