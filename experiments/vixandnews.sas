proc import dbms=csv datafile="/home/ou/wangt657/data/Daily_Topic_Attention_Theta.csv" 
out=newsattention replace;run;


data tmp; 
set newsattention;
fear=recession+financial_crisis;
keep date fear recession financial_crisis bear_bull_market major_concerns economic_growth;
run;

proc sql;
create table vix
as select distinct date, vxo, vix
from cboe.cboe;
quit;

proc sql;
create table vix 
as select a.*, b.fear, b.recession, b.financial_crisis, bear_bull_market, major_concerns, economic_growth
from vix a left join tmp b 
on a.date=b.date;
quit;


proc corr data=vix; var fear vxo recession financial_crisis  bear_bull_market major_concerns economic_growth; run;


proc sort data=vix; by date; run;
data vix; set vix; 
dvix=vxo-lag(vxo);
drec=recession-lag(recession);
run;


proc corr data=vix(where=(dvix>0)); var dvix drec; run;