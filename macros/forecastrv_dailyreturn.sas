%macro forecastrv_dailyreturn();

ods exclude all;
ods noresults;

data storage.spxrvdaily;
set ff.factors_daily;
where '1jan1976'd<=date<'1jan2019'd;
keep date rv monthend;
rv=(mktrf+rf)**2;
monthend=intnx('month',date,0,'E');
run;

proc means data=storage.spxrvdaily noprint; by monthend; var rv; output out=rvmonthly sum=rv; run;

data dates;
set crsp.dsi;
where '1jan1976'd<=date<'1jan2019'd;
ind=_n_;
monthend=intnx('month',date,0,'E');
keep ind date monthend;
run;

proc sql;
create table eomdates
as select *
from dates 
group by monthend
having date=max(date);
quit;

proc sql;
create table dates
as select a.*, b.date as futdate1m 
from dates a left join dates b 
on a.ind+22=b.ind;
quit;

proc sql;
create table dates
as select a.*, b.date as lagdate5 
from dates a left join dates b 
on a.ind-5=b.ind;
quit;

proc sql;
create table dates
as select a.*, b.date as lagdate22 
from dates a left join dates b 
on a.ind-22=b.ind;
quit;


proc sql;
create table dates
as select distinct a.*, sum(b.rv) as futrv1m, count(b.date) as nfut
from dates a left join storage.spxrvdaily b 
on a.date<b.date<=a.futdate1m
group by a.date;
quit;

proc sql;
create table dates
as select distinct a.*, sum(b.rv) as lagrv5
from dates a left join storage.spxrvdaily b 
on a.lagdate5<b.date<=a.date
group by a.date;
quit;

proc sql;
create table dates
as select distinct a.*, sum(b.rv) as lagrv22, count(b.date) as nlag
from dates a left join storage.spxrvdaily b 
on a.lagdate22<b.date<=a.date
group by a.date;
quit;

proc sql;
create table bvpred
as select a.*,b.rv as lagrv
from dates a left join storage.spxrvdaily b 
on a.date=b.date;
quit;

data bvpred; 
set bvpred; 
futrv1m=futrv1m*12;
lagrv=lagrv*252;
lagrv5=lagrv5/5*252;
lagrv22=lagrv22*12;
run;

proc sql;
create table regdata
as select intnx('month',a.date,1,'E') format yymmdd10. as monthend, b.date,  
 b.futrv1m, lagrv, lagrv5, lagrv22, nfut, nlag
from eomdates(where=(date>'1dec1980'd)) a left join bvpred b 
on b.date<=a.date;
quit;

proc sort data=regdata; by monthend; run;

proc reg data=regdata(where=(nlag=22 and nfut=22)) edf noprint outest=predcoef;
by monthend;
model futrv1m=lagrv lagrv5 lagrv22;
run;

proc sql;
create table bvpred2
as select a.*, b._edf_, b.intercept,  b.lagrv as lagrvcoef, b.lagrv5 as lagrv5coef, b.lagrv22 as lagrv22coef
from bvpred(where=(date>'1dec1980'd)) a inner join eomdates c 
on a.date=c.date
left join predcoef b
on intck('month',a.date,b.monthend)=0;
quit;

*rvhat is the prediction of the next month's rv at monthend;
proc sql;
create table bvpred2
as select a.*, b.rv as futrv1calm, b._freq_ as monthtd
from bvpred2 a left join rvmonthly b 
on intck('month',a.date,b.monthend)=1;
quit;

data storage.dailyrvpred; set bvpred2; 
rvhat=intercept+lagrv*lagrvcoef+lagrv5*lagrv5coef+lagrv22*lagrv22coef;
rvsurp=futrv1calm/monthtd*22*12-rvhat;
monthend=intnx('month',date,1,'E');
format monthend yymmdd10.;
keep rvsurp monthend;
run;

PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;

ods exclude none;
ods results;

%mend;

