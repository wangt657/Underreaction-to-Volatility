data cboe; set cboe.cboe; if missing(vix) then vix=vxo; keep date vix; run;
proc sort data=cboe nodupkey; by date; run;
data cboe; set cboe; dvix=vix-lag(vix); run;

proc sql;
create table cboe
as select a.*, b.mktrf
from cboe a left join ff.factors_daily b 
on a.date=b.date;
quit;

proc reg data=cboe;
model dvix=mktrf;
output out=dvixres residual=dvixres; 
run;

proc export data= dvixres
			 outfile="~/Underreaction to volatility/Data/Generated/dvixres.csv" 
			 dbms=csv replace; run;