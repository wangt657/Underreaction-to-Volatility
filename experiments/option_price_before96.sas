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
callprc=blkshclprc(spindx, (expdate-date)/365, spindx , rf, (vxo)/100);
putprc=blkshptprc(spindx, (expdate-date)/365, spindx , rf, (vxo)/100);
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

data eoxoptionsyn; set tmp;
futcallprc=	blkshclprc(spindx, (expdate-futdate)/365, futspindx , rf, (futvxo)/100);
futputprc=blkshptprc(spindx, (expdate-futdate)/365, futspindx , rf, (futvxo)/100);
stradret=(futcallprc+futputprc)/(callprc+putprc)-1;
run;

proc sort data=eoxoptionsyn; by date; run;

proc means data=eoxoptionsyn(where=('1jan1986'd<date<'1jan1996'd)); var stradret; run;
proc means data=eoxoptionsyn(where=('1jan1986'd<date<'1jan1991'd)); var stradret; run;
proc means data=eoxoptionsyn(where=('1jan1991'd<date<'1jan1996'd)); var stradret; run;


************ Alternatively, use actual strike prices ************************;
proc sql;
create table tmp
as select distinct date, vxo
from cboe.cboe
where date<'1jan2023'd;
quit;

proc sql;
create table strikes2
as select a.date, a.expdate, a.strike, a.spindex, a.call_delta, a.put_delta, b.vxo/100 as vxo
from strikes1 a left join tmp b 
on a.date=b.date;
quit;

proc sql;
create table strikes2
as select a.*, (1+b.rf)**252-1 as rf
from strikes2 a left join ff.factors_daily b 
on a.date=b.date;
quit; 



data strikes2; set strikes2;
if rf=0 then rf=.0001;
callprc=blkshclprc(strike, (expdate-date)/365, spindex , rf, vxo);
putprc=blkshptprc(strike, (expdate-date)/365, spindex , rf, vxo);
run;

data dsi; set crsp.dsi; where date>'1jan1986'd; lagdate=lag(date); keep date lagdate; run;

proc sql;
create table strikes2
as select a.*, b.date as futdate
from strikes2 a left join dsi b 
on a.date=b.lagdate;
quit;

proc sql;
create table strikes2
as select a.*, b.spindex as futspindx, b.vxo as futvxo
from strikes2 a left join strikes2 b
on a.futdate=b.date;
quit;

data strikes3; set strikes2;
futcallprc=	blkshclprc(strike, (expdate-futdate)/365, futspindx , rf, futvxo);
futputprc =blkshptprc(strike, (expdate-futdate)/365, futspindx , rf, futvxo);
stradret=(-put_delta*futcallprc+call_delta*futputprc)/(-put_delta*callprc+call_delta*putprc)-1;
run;

proc sql;
create table compare
as select a.*, b.stradret as stradret0
from strikes3 a left join storage.oexdailystraddle b 
on a.futdate=b.date;
quit;

proc corr data=compare(where=(not missing(stradret) and not missing(stradret0))); var stradret stradret0; run;

proc sql;
create table tmp2
as select a.*, b.dvix, b.mktrf
from compare a left join storage.vixfactorday1 b 
on a.futdate=b.futdate;
quit;

proc reg data=tmp2(where=(date>'1jan2001'd)); 
model stradret0=dvix mktrf;
run;