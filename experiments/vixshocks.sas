libname storage '/scratch/ou/wangtong';
proc sql;
create table cboe
as  select distinct date, vix, vxo from cboe.cboe;
quit;

data cboe; set cboe; monthend=intnx('month',date,0,'E');
if date<'22sep2003'd then vix=vxo; 
run;

proc sort data=cboe; by monthend descending date; run;
proc sort data=cboe out=cboem nodupkey; by monthend; run;

data cboem; set cboem;  lagvix=lag(vix); date=monthend; keep date  lagvix; run;

proc sql;
create table cboe
as select *, max(date) as mdate
from cboe 
group by monthend;
quit;

proc sort data=cboe; by monthend descending date; run;
proc sort data=cboe(where=(date^=mdate)) out=cboem2 nodupkey; by monthend; run;

proc sql;
create table cboem 
as select a.*, b.vix 
from cboem a left join cboem2 b 
on a.date=b.monthend;
quit;

proc sql;
create table cboefull
as select a.date as regdate, b.date, b.lagvix, b.vix
from cboem a left join cboem b 
on b.date<a.date
order by a.date;
quit;

proc reg data=cboefull outest=cboepred noprint;
by regdate;
model vix=lagvix;
run;

proc sql;
create table storage.vixshocks
as select a.date, a.vix-b.intercept-a.lagvix*b.lagvix as dvix
from cboem a left join cboepred b 
on a.date=b.regdate;
quit;

