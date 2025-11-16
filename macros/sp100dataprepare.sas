%macro sp100dataprepare;
proc import dbms=csv datafile="/home/ou/wangt657/data/Raw/sp100_history.csv" 
out=storage.oexhistory replace;run;

proc sql;
create table tmp
as select distinct date, vxo
from cboe.cboe
where date<'1jan2023'd;
quit;

proc sql;
create table tmp
as select a.*, b.close as spindx
from tmp a left join storage.oexhistory b
on a.date=b.date;
quit;

proc sql;
create table tmp
as select a.*, (1+b.rf)**252-1 as rf
from tmp a left join ff.factors_daily b 
on a.date=b.date;
quit;

proc sql;
create table tmp 
as select a.*, b.expdate
from tmp a left join storage.expfridays b 
on intck('month',a.date,b.expdate)=1;
quit;


data dailydiv; set crsp.dsi; where date>'1jan1986'd; keep date vwretd vwretx; run;

proc sql;
create table tmp
as select distinct a.*, exp(sum(log(1+b.vwretd)))-exp(sum(log(1+b.vwretx))) as div
from tmp a left join dailydiv b 
on a.date<b.date<=a.expdate
group by a.date;
quit;

data tmp(drop=div);set tmp; startq=(1+div)**(365/(expdate-date))-1; run;


data dsi; set crsp.dsi; where date>'1jan1986'd; lagdate=lag(date); keep date lagdate; run;

proc sql;
create table tmp 
as select a.*, b.date as futdate
from tmp a left join dsi b 
on a.date=b.lagdate;
quit;

proc sql;
create table tmp 
as select a.*, b.spindx as futspindx, b.vxo as futvxo
from tmp a left join tmp b
on a.futdate=b.date;
quit;


proc sql;
create table tmp
as select distinct a.*, exp(sum(log(1+b.vwretd)))-exp(sum(log(1+b.vwretx))) as div
from tmp a left join dailydiv b 
on a.futdate<b.date<=a.expdate
group by a.date;
quit;

data tmp;set tmp; endq=(1+div)**(365/(expdate-futdate))-1; run;

data storage.eoxinput;
set tmp;
endiv=(.53125+.84268*futvxo)/100;
startiv=(.53125+.84268*vxo)/100;
strike=spindx;
startT=(expdate-date)/365;
endT=(expdate-futdate)/365;
keep date strike rf spindx futspindx startT endT startiv endiv startq endq;
run;

proc export data=storage.eoxinput(where=(not missing(startiv))) outfile="&workpath/tables/update2024/Dissection/eoxinput.csv" dbms=csv replace; run;
%mend;

  
