%macro vixfactor(beginyear, endyear, switchdate=22sep2003, outname=day1);
%local START END;

%let START=01JAN&beginyear;  
%let END  =31DEC&endyear;

proc sql;
create table storage.vixfactor&outname
as select a.date, a.mktrf, a.rf, (a.mktrf+a.rf)**2 as mktsqr, b.vix, b.vxo
from ff.factors_daily(where=("&START"d<=date<="&END"d)) a left join (select distinct date, vix, vxo from cboe.cboe) b 
on a.date=b.date
order by a.date;
quit;

data storage.vixfactor&outname(rename=(lagdate=date)); set storage.vixfactor&outname; 
lagdate=lag(date); dvix=vix-lag(vix); dvxo=vxo-lag(vxo); 
if date<"&switchdate"d and dvxo^=. then dvix=dvxo;
if date>="&switchdate"d and dvix=. then dvix=dvxo;
lagvix=lag(vix); lagvxo=lag(vxo); 
if date<"&switchdate"d and lagvxo^=. then lagvix=lagvxo; 
if date<"&switchdate"d and vxo^=. then vix=vxo;
futdate=date; drop date; run;


/*there are five missing dvix, leaving 9321 valid daily obs, 9300 since feb1986*/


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
*(where=(date^=mdate));

data cboem2; set cboem2; lagvix=lag(vix); run;

proc sql;
create table cboem 
as select a.*, b.vix ,b.vix-a.lagvix as dvix
from cboem a left join cboem2 b 
on a.date=b.monthend;
quit;
/*
proc sql;
create table cboefull
as select a.date as regdate, b.lagvix, b.vix
from cboem a left join cboem b
on b.date<a.date
order by a.date;
quit;

proc reg data=cboefull(where=(regdate>'1mar1986'd)) outest=cboepred noprint;
by regdate;
model vix=lagvix;
run;

proc sql;
create table storage.vixshocks
as select a.date, a.vix-b.intercept-a.lagvix*b.lagvix as dvix
from cboem a left join cboepred b 
on a.date=b.regdate;
quit;*/

proc reg data=cboem outest=cboepred noprint;
model dvix=lagvix;
OUTPUT OUT=storage.vixres R=vixres;
run;


/*
proc sql;
create table cboe
as  select distinct date, vix, vxo from cboe.cboe;
quit;

data cboe; set cboe; monthend=intnx('month',date,0,'E');
if date<'22sep2003'd then vix=vxo; 
run;

proc sort data=cboe; by monthend descending date; run;
proc sort data=cboe out=cboem nodupkey; by monthend; run;

data cboem; set cboem;  lagvix=lag(vix); lagvix2=lag2(vix); date=monthend; keep date vix lagvix lagvix2; run;

proc reg data=cboem  noprint;
model vix=lagvix;
OUTPUT OUT=storage.vixres R=vixres ;
run;
*/


/****************************************************************************/

data tmp;
set crspa.dsp500;
monthend=intnx('month',caldt, 0,'E');
retsqr=log(1+sprtrn)*log(1+sprtrn)*10000;
keep caldt retsqr monthend;
run;

proc sort data=tmp; by caldt monthend; run;
proc means data=tmp noprint; by monthend; output out=tmp2 sum(retsqr)=rv; run;

data tmp2; set tmp2; rv=rv*252/_freq_; run;

proc sql;
create table cboe
as  select distinct date, vix, vxo from cboe.cboe;
quit;

data cboe; set cboe; monthend=intnx('month',date,0,'E');
if date<'22sep2003'd then vix=vxo; 
vixsqr=vix**2;
run;

proc sort data=cboe; by monthend descending date; run;
proc sort data=cboe out=cboem nodupkey; by monthend; run;

proc sql;
create table cboem
as select a.*, b.rv, (b.rv)/(a.vixsqr)-1 as swapret
from cboem a left join tmp2 b 
on intck('month',a.monthend,b.monthend)=1;
quit;
proc sql;
create table cboem
as select a.*, b.vix-a.vix as dvixm
from cboem a left join cboem b 
on intck('month',a.monthend,b.monthend)=1;
quit;
proc sql;
create table storage.swapreturn
as select a.*, b.vsr 
from cboem a left join storage.vswap b 
on intck('month',a.monthend,b.monthend)=1;
quit;


PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;
PROC DATASETS LIB=work NOlist MEMTYPE=view kill;RUN; QUIT;


%mend;