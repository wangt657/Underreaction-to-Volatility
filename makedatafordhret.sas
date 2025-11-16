%macro makedatafordhret(maxterm,opttype,minterm=1);

data dates;
set crsp.dsi;
where date>'1jan1996'd;
monthend=intnx('month',date,0,'E');
run;

proc sql;
create table eomdate
as select date
from dates
group by monthend
having date=max(date);
quit;


%if &opttype=call %then %do;
 
proc sql;
create table call0
as select a.*, intnx('month',a.date,0,'E') as monthend
from storage.calldata(where=(&minterm<=intck('month',date,expdate)<=&maxterm)) a, eomdate b
where a.date=b.date;
quit;

proc sql;
CREATE TABLE dates AS
SELECT distinct date,expdate FROM call0;
quit;

proc sql;
create table tmprate
as select a.date,a.expdate,b.rate/100 as rate
from dates a left join optionm.ZEROCD b
on a.date=b.date
group by a.date,a.expdate
having abs(a.expdate-a.date-b.days)=min(abs(a.expdate-a.date-b.days));
quit;

proc sort data=tmprate nodupkey; by date expdate; run;

proc sql;
create table tmprate 
as select a.*, b.rf 
from tmprate a left join ff.factors_daily(where=(date>'1jan1996'd)) b 
on a.date=b.date;
quit;

data tmprate; set tmprate; if rate=. then rate=rf; run;


proc sql;
create table call0
as select a.*, b.rate
from call0 a left join tmprate b
on a.date=b.date
and a.expdate=b.expdate;
quit;

proc sql;
create table call0
as select a.*, b.volatility as histvol 
from call0 a left join histvol b
on a.secid=b.secid
and a.date=b.date;
quit;


data storage.calls;
set call0; 
where open_interest^=. and open_interest>0
and best_bid^=. and best_bid>.05;
calldelta2=cdf('normal',(log(forward_price/strike)+(rate+.5*histvol**2)*(expdate-date)/365)/histvol/sqrt((expdate-date)/365));
if delta=. then delta=calldelta2;
run;

%end;

%else %do;

proc sql;
create table put0
as select a.*, intnx('month',a.date,0,'E') as monthend
from storage.putdata(where=(&minterm<=intck('month',date,expdate)<=&maxterm)) a, eomdate b
where a.date=b.date;
quit;

proc sql;
CREATE TABLE dates AS
SELECT distinct date,expdate FROM put0;
quit;

proc sql;
create table tmprate
as select a.date,a.expdate,b.rate/100 as rate
from dates a left join optionm.ZEROCD b
on a.date=b.date
group by a.date,a.expdate
having abs(a.expdate-a.date-b.days)=min(abs(a.expdate-a.date-b.days));
quit;

proc sort data=tmprate nodupkey; by date expdate; run;

proc sql;
create table tmprate 
as select a.*, b.rf 
from tmprate a left join ff.factors_daily(where=(date>'1jan1996'd)) b 
on a.date=b.date;
quit;

data tmprate; set tmprate; if rate=. then rate=rf; run;

proc sql;
create table put0
as select a.*, b.rate
from put0 a left join tmprate b
on a.date=b.date
and a.expdate=b.expdate;
quit;

proc sql;
create table put0
as select a.*, b.volatility as histvol 
from put0 a left join histvol b
on a.secid=b.secid
and a.date=b.date;
quit;

data storage.puts;
set put0; 
where open_interest^=. and open_interest>0
and best_bid^=. and best_bid>.05;
calldelta2=cdf('normal',(log(forward_price/strike)+(rate+.5*histvol**2)*(expdate-date)/365)/histvol/sqrt((expdate-date)/365));
if delta=. then delta=calldelta2-1;
run;
%end;


proc sql;
drop table call0, put0 , tmprate;
quit;

%mend;




