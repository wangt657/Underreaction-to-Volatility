%macro oexoption_pre96;
*not used anymore; 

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

data tmp; set tmp;
if rf=0 then rf=.0001;
callprc=blkshclprc(spindx, (expdate-date)/365, spindx , rf, (.53125+.84268*vxo)/100);
putprc=blkshptprc(spindx, (expdate-date)/365, spindx , rf, (.53125+.84268*vxo)/100);
run;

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

data storage.eoxoptionsyn; set tmp;
futcallprc=	blkshclprc(spindx, (expdate-futdate)/365, futspindx , rf, (.53125+.84268*futvxo)/100);
futputprc=blkshptprc(spindx, (expdate-futdate)/365, futspindx , rf, (.53125+.84268*futvxo)/100);
stradret=(futcallprc+futputprc)/(callprc+putprc)-1;
date=futdate;
keep date stradret;
run;

proc sort data=storage.eoxoptionsyn; by date; run;

%mend;