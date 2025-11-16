%macro forecastbv;

ods exclude all;
ods noresults;

proc import dbms=csv datafile="&workpath/Data/SPX_BV.csv" 
out=storage.spxbv replace;run;
data storage.spxbv; set storage.spxbv; date=mdy(month,day,year); 
format date yymmdd10.; keep date spx_bv; run;

data storage.spxbv(drop=lagbv);
set storage.spxbv;
retain lagbv;
if spx_bv=. then spx_bv=lagbv;
lagbv=spx_bv;
run; 

data dates;
set crsp.dsi;
where '31dec2020'd>=date>='1jan1996'd;
ind=_n_;
run;

proc sql;
create table dates
as select a.*, b.date as futdate1m 
from dates a left join dates b 
on a.ind+21=b.ind;
quit;

proc sql;
create table dates
as select a.*, b.date as futdate2m 
from dates a left join dates b 
on a.ind+42=b.ind;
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
as select a.*, b.date as lagdate30 
from dates a left join dates b 
on a.ind-30=b.ind;
quit;

proc sql;
create table dates
as select distinct a.*, sum(b.spx_bv) as futbv1m, count(b.date) as n1
from dates a left join storage.spxbv b 
on a.date<b.date<=a.futdate1m
group by a.date;
quit;

proc sql;
create table dates
as select distinct a.*, sum(b.spx_bv) as futbv2m, count(b.date) as n2
from dates a left join storage.spxbv b 
on a.date<b.date<=a.futdate2m
group by a.date;
quit;

proc sql;
create table dates
as select distinct a.*, sum(b.spx_bv) as lagbv5
from dates a left join storage.spxbv b 
on a.lagdate5<b.date<=a.date
group by a.date;
quit;

proc sql;
create table dates
as select distinct a.*, sum(b.spx_bv) as lagbv22
from dates a left join storage.spxbv b 
on a.lagdate22<b.date<=a.date
group by a.date;
quit;


proc sql;
create table bvpred
as select a.*,b.spx_bv as bv
from dates a left join storage.spxbv b 
on a.date=b.date;
quit;

proc sort data=cboe.cboe out=tmp nodupkey; by date; run;

proc sql;
create table bvpred
as select a.*,(b.vix/100)**2 as vix
from bvpred a left join tmp b 
on a.date=b.date;
quit;

proc sql;
create table bvpred
as select distinct a.*, (mean(b.vix)/100)**2 as lagvix
from bvpred a left join tmp b 
on a.lagdate5<=b.date<a.date
group by a.date;
quit;


data bvpred; 
set bvpred; 
futbv1m=futbv1m*12;
futbv2m=futbv2m*6;
bv=bv*252;
lagbv5=lagbv5/5*252;
lagbv22=lagbv22/22*252;
run;

proc reg data=bvpred(where=(n1>=18));
model futbv1m=bv lagbv5 lagbv22;
output out=bvpred1m 
p=bv1mhat;
run;

proc reg data=bvpred(where=(n2>=40));
model futbv2m=bv lagbv5 lagbv22;
output out=bvpred2m 
p=bv2mhat;
run;

proc model data=bvpred(where=(n1>=18));
   instruments bv lagbv5 lagbv22;
   futbv1m=b0+b1*bv+b2*lagbv5+b3*lagbv22;
   fit futbv1m/ gmm kernel=(bart,22,0) vardef=n;
   ods output ParameterEstimates=estimates1  ResidSummary=fitout1;
run;

proc model data=bvpred(where=(n2>=40));
   instruments bv lagbv5 lagbv22;;
   futbv2m=b0+b1*bv+b2*lagbv5+b3*lagbv22;
   fit futbv2m/ gmm kernel=(bart,22,0) vardef=n;
   ods output ParameterEstimates=estimates2  ResidSummary=fitout2;
run;

data tmp ;
length coef $ 15; 
merge estimates1(keep=parameter estimate tvalue) 
estimates2(keep=estimate tvalue rename=(estimate=estimate2m tvalue=tvalue2m));
if parameter="b0" then coef="Intercept";
if parameter="b1" then coef="Lag 1-day BV";
if parameter="b2" then coef="Lag 5-day BV";
if parameter="b3" then coef="Lag 22-day BV";
drop parameter;
run;
data rsq; merge fitout1(keep=adjrsq rename=(adjrsq=estimate)) fitout2(keep=adjrsq rename=(adjrsq=estimate2m)); 
data tmp; set tmp rsq(in=a); if a then coef="Adj. RSQ"; run;

proc export data=tmp outfile="&workpath/tables/TABLE_REV_1.xlsx" dbms=xlsx replace; run;


data storage.bvpred;
merge bvpred1m(keep=date bv1mhat) bvpred2m(keep=date bv2mhat);
by date;
run;

PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;


ods exclude none;
ods results;

%mend;





