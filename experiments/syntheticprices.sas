%macro syntheticprices(beginyear, endyear, maxt=90);

libname storage '/scratch/ou/wangtong';

%include '/home/ou/wangt657/OptionMetrics/oclink.sas';
%OCLINK (OPTIONMID=OPTIONM.SECNMD,CRSPID=CRSP.MSENAMES,OUTSET=storage.OCLINK);

%do year=&beginyear %to &endyear;


data calldata putdata;
set optionm.opprcd&year;
where  ss_flag="0" and exdate-date<=&maxt and cp_flag in ("C" "P") and best_bid>.05;
monthend=intnx('month',date,0,'E');
strike_price=strike_price/1000;
if cp_flag="C" then output calldata;
else output putdata;
drop suffix symbol forward_price contract_size 
symbol_flag theta vega gamma root ss_flag optionid last_date delta cp_flag cfadj;
run;


proc sql;
create table synthetic
as select a.secid, a.date, a.exdate, a.exdate-a.date as term, a.strike_price, (a.best_bid+a.best_offer)/2 as callprc,
(b.best_bid+b.best_offer)/2 as putprc,
a.monthend
from calldata(keep=secid date exdate strike_price best_bid best_offer monthend) a inner join 
putdata(keep=secid date exdate strike_price best_bid best_offer monthend) b 
on a.secid=b.secid
and a.date=b.date
and a.exdate=b.exdate
and a.strike_price=b.strike_price
order by a.secid, a.date;
quit;

data stock;
set optionm.SECPRD&year;
keep date secid close;
run;

proc sort data=stock; by secid date; run;

data synthetic;
merge synthetic stock;
by secid date; 
money=abs(strike_price-close);
run;

proc sort data=synthetic; by secid date exdate money; run;
proc sort data=synthetic nodupkey; by secid date exdate; run;


proc sql;
create table synrates
as select a.date, a.term, b.rate/100 as rate 
from (select distinct date, term from synthetic) a 
left join optionm.zerocd b
on a.date=b.date
group by a.date, a.term
having abs(a.term-b.days)=min(abs(a.term-b.days));
quit;

proc sort data=synrates nodupkey; by date term; run;

proc sql;
create table synthetic
as select a.*, b.rate
from synthetic a left join synrates b 
on a.date=b.date
and a.term=b.term;
quit;

data synthetic;
set synthetic;
synprc=callprc-putprc+strike_price*exp(-rate*term/365);
run;

proc sql;
create table syntheticname
as select distinct a.secid, monthend, b.permno, b.score 
from (select distinct secid, monthend from synthetic) a left join storage.oclink b
on a.secid=b.secid
and b.startdate<=a.monthend<=b.enddate;
quit;

proc sql;
create table syntheticname2
as select distinct a.*,  b.permno as permno2, b.score as score2, a.monthend-b.startdate as nlap, 
min(a.monthend-b.startdate) as mnlap
from syntheticname(where=(permno=.)) a left join storage.oclink b
on a.secid=b.secid
and b.startdate<=a.monthend
group by a.secid,a.monthend;
quit;

data syntheticname2;
set syntheticname2;
where permno2^=. and nlap=mnlap;
permno=permno2;
score=score2;
drop permno2 score2 nlap mnlap;
run;

data syntheticname;
set syntheticname(where=(permno^=.))
syntheticname2;
format monthend yymmdd10.;
run;

proc sql;
create table syntheticstore&year(drop=rate term where=(not missing(permno)))
as select a.*, b.permno, b.score
from synthetic a left join syntheticname b 
on a.secid=b.secid
and a.monthend=b.monthend;
quit;

%end;

data storage.syntheticdaily;
set syntheticstore&beginyear.-syntheticstore&endyear;
run;



options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;

%let sfilter = (exchcd in (1 2 3) and shrcd in (10,11));

%crspmerge(s=d,start=1jan&beginyear,end=31Dec&endyear,sfvars=permno date bid ask,
sevars=exchcd shrcd, filters=&sfilter);

proc sql;
create table  storage.syntheticdaily
as select a.*, (b.ask+b.bid)/2 as quote, (b.ask+b.bid)/2/a.synprc as srratio
from storage.syntheticdaily a left join crsp_d b
on a.permno=b.permno
and a.date=b.date;
quit;

%mend;



%syntheticprices(1996, 2021, maxt=90);






















