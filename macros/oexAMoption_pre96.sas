%macro oexamoption_pre96;
proc import dbms=csv datafile="&workpath/tables/update2024/Dissection/option_pricing_results.csv" 
out=oexoptions replace;run;

data tmp; set oexoptions; d=(rf-startq+startiv**2/2)*sqrt(startt)/startiv;
calldelta=exp(-startq*startT)*cdf('NORMAL',d); 
putdelta=exp(-startq*startT)*(cdf('NORMAL',d)-1);
stradret=(-putdelta*call_price2+calldelta*put_price2)/(-putdelta*call_price1+calldelta*put_price1)-1;
run;

data dsi; set crsp.dsi; where date>'1jan1986'd; lagdate=lag(date); keep date lagdate; run;

proc sql;
create table storage.oexoptions
as select a.stradret, b.date
from tmp a left join dsi b 
on a.date=b.lagdate;
quit;
%mend;