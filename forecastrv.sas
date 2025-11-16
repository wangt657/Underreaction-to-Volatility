%macro forecastrv(workpath);

ods exclude all;
ods noresults;

proc import dbms=csv datafile="&workpath/Data/SPX_RV.csv" 
out=storage.spxrv replace;run;

data storage.spxrv; 
set storage.spxrv; 
date=mdy(month,day,year);
rv=rv5; 
format date yymmdd10.; 
keep date rv; 
run;

data storage.spxrv(drop=lagrv);
set storage.spxrv;
retain lagrv;
if rv=. then rv=lagrv;
lagrv=rv;
run; 

data dates;
set crsp.dsi;
where '31dec2020'd>=date>='1jan1986'd;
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
create table storage.spxrv
as select a.*
from storage.spxrv a, dates b 
where a.date=b.date;
quit;

data rvearly;
set ff.factors_daily;
where '1jan1986'd<=date<'1jan1996'd;
keep date rv;
rv=(mktrf+rf)**2;
run;

data storage.spxrv;
set rvearly storage.spxrv;
run;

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
data tmp; set tmp; if vix=. then vix=vxo; run;

proc sql;
create table bvpred
as select a.*,(b.vix/100)**2 as vix
from bvpred a left join tmp b 
on a.date=b.date;
quit;

proc sql;
create table bvpred
as select distinct a.*, mean((b.vix/100))**2 as futvix
from bvpred a left join tmp b 
on a.date<b.date<=a.futdate1m
group by a.date;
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
as select intnx('month',a.date,1,'E') as monthend, b.date, b.vix, b.futvix, b.futrv1m, lagrv, lagrv5, lagrv22, nfut, nlag
from eomdates(where=(date>'1jan1988'd)) a left join bvpred b 
on b.date<=a.date;
quit;

proc sort data=regdata; by monthend; run;

proc reg data=regdata(where=(nlag=22 and nfut=22)) edf noprint outest=predcoef;
by monthend;
model futrv1m=vix lagrv lagrv5 lagrv22;
run;

proc sql;
create table bvpred2
as select a.*, b._edf_, b.intercept, b.vix as vixcoef, b.lagrv as lagrvcoef, b.lagrv5 as lagrv5coef, b.lagrv22 as lagrv22coef
from bvpred a inner join eomdates c 
on a.date=c.date
left join predcoef b
on intck('month',a.date,b.monthend)=0;
quit;

*rvhat is the prediction of the next month's rv at monthend;
data bvpred2; set bvpred2; 
rvhat=intercept+vix*vixcoef+lagrv*lagrvcoef+lagrv5*lagrv5coef+lagrv22*lagrv22coef;
run;

proc sort data=bvpred2; by date; run;

data storage.rvpred;
set bvpred2(keep=date rvhat);
lagrv=0.5*lag(rvhat);
lagrv2=0.5**2*lag2(rvhat);
lagrv3=0.5**3*lag3(rvhat);
lagrv4=0.5**4*lag4(rvhat);
lagrv5=0.5**5*lag5(rvhat);
rvexp=0.5*sum(rvhat,lagrv, lagrv2,lagrv3,lagrv4,lagrv5);
keep rvexp rvhat  monthend;
run;

proc sql;
create table vix
as select distinct date, vix, vxo
from cboe.cboe;
quit;

data vix(where=(vix^=.)); set vix; if date<'22sep2003'd then vix=vxo; run;

proc sort data=vix; by monthend descending date; run;
proc sort data=vix nodupkey out=vixeom; by monthend; run;

data vixeom;
set vixeom;
lagvix=0.5*lag(vix);
lagvix2=0.5**2*lag2(vix);
lagvix3=0.5**3*lag3(vix);
lagvix4=0.5**4*lag4(vix);
lagvix5=0.5**5*lag5(vix);
vixexp=0.5*sum(vix**2, lagvix**2, lagvix2**2,lagvix3**2,lagvix4**2,lagvix5**2);
keep vix vixexp monthend;
run;

proc sql;
create table storage.rvpred
as select a.*, (b.vix/100)**2 as vixsqr, b.vixexp/10000 as vixsqrexp
from storage.rvpred a left join vixeom b;
quit;

/*
proc reg data=regdata(where=(nlag=22 and nfut=22)) edf noprint outest=predcoef;
by monthend;
model futvix=vix lagrv lagrv5 lagrv22;
run;

proc sql;
create table bvpred3
as select a.*, b._edf_, b.intercept, b.vix as vixcoef, b.lagrv as lagrvcoef, b.lagrv5 as lagrv5coef, b.lagrv22 as lagrv22coef
from bvpred a inner join eomdates c 
on a.date=c.date
left join predcoef b
on intck('month',a.date,b.monthend)=0;
quit;

data bvpred3; set bvpred3; 
vixhat=intercept+vix*vixcoef+lagrv*lagrvcoef+lagrv5*lagrv5coef+lagrv22*lagrv22coef;
run;

proc sort data=bvpred3; by date; run;

data bvpred;
merge bvpred2(keep=date rvhat) bvpred3(keep=date vixhat); 
by date; 
run;

data storage.rvpred;
set bvpred;
lagrv=0.5*lag(rvhat);
lagrv2=0.5**2*lag2(rvhat);
lagrv3=0.5**3*lag3(rvhat);
lagrv4=0.5**4*lag4(rvhat);
lagrv5=0.5**5*lag5(rvhat);
rvexp=0.5*sum(rvhat,lagrv, lagrv2,lagrv3,lagrv4,lagrv5);

lagvix=0.5*lag(vixhat);
lagvix2=0.5**2*lag2(vixhat);
lagvix3=0.5**3*lag3(vixhat);
lagvix4=0.5**4*lag4(vixhat);
lagvix5=0.5**5*lag5(vixhat);
vixexp=0.5*sum(vixhat,lagvix, lagvix2,lagvix3,lagvix4,lagvix5);
monthend=intnx('month',date,0,'E');
keep rvexp rvhat vixhat vixexp monthend _edf_;
run;

*/






PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;


ods exclude none;
ods results;
%mend;





