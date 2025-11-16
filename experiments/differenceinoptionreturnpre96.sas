proc import dbms=csv datafile="/home/ou/wangt657/data/Raw/sp100_history.csv" 
out=storage.oexhistory replace;run;

data tmp; set storage.oexhistory; oexretsqr=((close/lag(close)-1)**2)*10000; monthend=intnx('month',date,0,'E'); run;

proc means data=tmp noprint; by monthend; var oexretsqr; output out=tmp2 sum=oexretsqr; run;


proc sql;
create table tmp
as select distinct date, vxo, intnx('month',date,1,'E') as monthend
from cboe.cboe
where date<'1jan2023'd;
quit;

proc sql;
create table tmp 
as select distinct monthend, vxo
from tmp 
group by monthend
having date=max(date);
quit;

proc sql;
create table tmp
as select a.*, a.vxo**2 as vxovar,  b.oexretsqr*12 as oexretsqr
from tmp a left join tmp2 b 
on a.monthend=b.monthend;
quit;

data tmp; set tmp; ratio=oexretsqr/vxovar; run;
proc means data=tmp(where=(monthend<'1jan1996'd)); var ratio; run;

proc means data=tmp(where=(monthend>'1jan1996'd)); var ratio; run;

proc means data=storage.oexoptions(where=(date>'1nov1995'd)); var stradret; run;