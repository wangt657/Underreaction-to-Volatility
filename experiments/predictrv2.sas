libname storage '/scratch/ou/wangtong';

ods exclude all;
ods noresults;

data dates;
set crsp.dsi;
where '31dec2022'd>=date>='1jan1986'd;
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

proc sort data=storage.spxrv; by monthend; run;
proc means data=storage.spxrv noprint; by monthend; var rv; output out=spxrvmonth sum=rv; run; 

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
from dates a left join storage.spxrv b 
on a.date<b.date<=a.futdate1m
group by a.date;
quit;

data mktdaily; set ff.factors_daily; where date>'1jan1986'd; mktsqr=(mktrf+rf)**2; keep mktsqr date; run;

proc sql;
create table dates
as select distinct a.*, sum(b.mktsqr) as futrv1mdaily, max(b.date) as maxfutd
from dates a left join mktdaily b 
on a.date<b.date<=a.futdate1m
group by a.date;
quit;

proc sql;
create table dates
as select distinct a.*, sum(b.rv) as lagrv5
from dates a left join storage.spxrv b 
on a.lagdate5<b.date<=a.date
group by a.date;
quit;

proc sql;
create table dates
as select distinct a.*, sum(b.rv) as lagrv22, count(b.date) as nlag
from dates a left join storage.spxrv b 
on a.lagdate22<b.date<=a.date
group by a.date;
quit;

proc sql;
create table bvpred
as select a.*,b.rv as lagrv
from dates a left join storage.spxrv b 
on a.date=b.date;
quit;

proc sort data=cboe.cboe out=tmp nodupkey; by date; run;
data tmp; set tmp; if date<'22sep2003'd and vxo^=. then vix=vxo; run;

proc sql;
create table bvpred
as select a.*,(b.vix/100)**2 as vix
from bvpred a left join tmp b 
on a.date=b.date;
quit;

proc sql;
create table bvpredmonthly
as select a.*
from bvpred a inner join eomdates b 
on a.date=b.date;
quit;

proc sql;
create table bvpredmonthly
as select distinct a.*, sum(b.mktsqr) as futrvcalm, max(b.date) as nextmend
from bvpredmonthly a left join mktdaily b 
on intck('month',a.date,b.date)=1
group by a.date;
quit;

proc sql;
create table bvpredmonthly
as select distinct a.*, sum(b.rv) as futrvcalm2
from bvpredmonthly a left join storage.spxrv b 
on intck('month',a.date,b.date)=1
group by a.date;
quit;


/*
data bvpred; 
set bvpred; 
futrv1m=futrv1m*12;
lagrv=lagrv*252;
lagrv5=lagrv5/5*252;
lagrv22=lagrv22*12;
run;
*/

proc sql;
create table regdata
as select intnx('month',a.date,0,'E') format yymmdd10. as monthend, b.date, 
b.vix,  b.futrv1m, b.futrv1mdaily, lagrv, lagrv5, lagrv22, nfut, nlag
from eomdates(where=(date>='1jan1992'd)) a left join bvpred(where=(date>='1jan1990'd)) b 
on b.maxfutd<=a.date;
quit;

/*
proc sql;
create table regdata
as select intnx('month',a.date,0,'E') format yymmdd10. as monthend, b.date, 
b.vix,  b.futrv1m, b.futrv1mdaily, lagrv, lagrv5, lagrv22, nfut, nlag, b.futrvcalm
from eomdates(where=(date>='1jan1992'd)) a left join bvpredmonthly(where=(date>='1jan1990'd)) b 
on b.nextmend<=a.date;
quit;
*/
proc sort data=regdata; by monthend; run;

/*
%if &usevix=1 %then %do;
proc reg data=regdata(where=(nlag=22 and nfut=22)) edf noprint outest=predcoef;
by monthend;
model futrv1m=vix lagrv lagrv5 lagrv22;
run;

proc sql;
create table bvpred2
as select a.*, b._edf_, b.intercept, b.vix as vixcoef, b.lagrv as lagrvcoef,
 b.lagrv5 as lagrv5coef, b.lagrv22 as lagrv22coef
from bvpred(where=(date>'1jan1988'd)) a inner join eomdates c 
on a.date=c.date
left join predcoef b
on intck('month',a.date,b.monthend)=0;
quit;


proc sql;
create table bvpred2
as select a.*, b.rv as nextmrv, b._freq_ as nextn
from bvpred2 a left join spxrvmonth b 
on intck('month',a.monthend,b.monthend)=1;
quit;

data bvpred2; set bvpred2; 
rvhat=intercept+vix*vixcoef+lagrv*lagrvcoef+lagrv5*lagrv5coef+lagrv22*lagrv22coef;
rvsurp=nextmrv-rvhat/22*nextn;
run;
%end;
*/
*(where=(nlag=22 and nfut=22));

proc reg data=regdata edf noprint outest=predcoef;
by monthend;
model futrvcalm = vix lagrv lagrv5 lagrv22;
run;

proc sql;
create table bvpred2
as select a.*, b._edf_, b.intercept, b.lagrv as lagrvcoef, b.vix as vixcoef, b.lagrv5 as lagrv5coef, b.lagrv22 as lagrv22coef
from bvpred(where=(date>'1jan1992'd)) a inner join eomdates c 
on a.date=c.date
left join predcoef b
on intck('month',a.date,b.monthend)=0;
quit;

/*rvhat is the prediction of the next months rv at monthend;*/
proc sql;
create table bvpred2
as select a.*, b.rv as nextmrv, b._freq_ as nextn
from bvpred2 a left join spxrvmonth b 
on intck('month',a.monthend,b.monthend)=1;
quit;

data bvpred2; set bvpred2; 
if lagrv=. then lagrv=lagrv5/5;
rvhat=intercept+vix*vixcoef+lagrv*lagrvcoef+lagrv5*lagrv5coef+lagrv22*lagrv22coef;
rvsurp=nextmrv-rvhat/22*nextn;
run;



proc sort data=bvpred2; by date; run;

data storage.rvpredupdate; set bvpred2; run;

data storage.rvpred;
set bvpred2(keep=date rvhat rvsurp monthend);
lagrv=0.5*lag(rvhat);
lagrv2=0.5**2*lag2(rvhat);
lagrv3=0.5**3*lag3(rvhat);
lagrv4=0.5**4*lag4(rvhat);
lagrv5=0.5**5*lag5(rvhat);
rvexp=0.5*sum(rvhat,lagrv, lagrv2,lagrv3,lagrv4,lagrv5);
drvhat=rvhat-lag(rvhat);
drvhat2=lag(rvhat)-lag2(rvhat);
drvhat3=lag2(rvhat)-lag3(rvhat);
drvhat4=lag3(rvhat)-lag4(rvhat);
drvhat5=lag4(rvhat)-lag5(rvhat);
lagrvsurp=lag(rvsurp);
lagrvsurp2=lag2(rvsurp);
lagrvsurp3=lag3(rvsurp);
lagrvsurp4=lag4(rvsurp);
lagrvsurp5=lag5(rvsurp);
keep rvexp rvhat rvsurp monthend drvhat drvhat2 drvhat3 drvhat4 drvhat5
lagrvsurp lagrvsurp2 lagrvsurp3 lagrvsurp4 lagrvsurp5;
format monthend yymmdd10.;
run;

PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;

ods exclude none;
ods results;