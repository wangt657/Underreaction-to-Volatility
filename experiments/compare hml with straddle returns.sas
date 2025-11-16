libname storage '/scratch/ou/wangtong';

proc sql;
create table tmp
as select a.date, a.stradret, b.dvix
from storage.dailystraddle a left join storage.vixfactorday1 b
on a.date=b.futdate;
quit;

proc reg data=tmp; 
model stradret=dvix;
run;

proc sql;
create table tmp
as select a.*, b.rf, (.01*stradret+.99*rf) as dlstrad
from tmp a left join ff.factors_daily b
on a.date=b.date;
quit;


proc reg data=tmp; 
model dlstrad=dvix;
run;

proc means data=tmp; var dlstrad; run;
