%macro get_rate_yld(addff=0,term=30);

proc sql;
create table tmprate
as select date, rate/100 as rate
from optionm.ZEROCD
group by date
having abs(days-&term)=min(abs(days-&term));
quit;
proc sort data=tmprate nodupkey; by date; run;

data tmprate;
merge tmprate optionm.IDXDVD(where=(secid=108105) keep=date secid rate rename=(rate=divyld));
by date; 
lagrate=lag(rate);
divyld=divyld/100;
run;

data rates; set tmprate; if rate=. then rate=lagrate; run;

data storage.rates;
set rates;
drop secid lagrate;
run;

%if &addff=1 %then %do;
data _null_;
set rates end=eof;
if eof then call symput('lastday',date);
run;
data tmp;
set ff.factors_daily;
where date>&lastday;
rate=rf*250;
keep date rate;
run;
data storage.rates;
set storage.rates
tmp;
run;
%end;

%mend;

