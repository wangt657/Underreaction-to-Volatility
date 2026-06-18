libname storage '/scratch/ou/wangtong';

data tmp; set storage.crsdata_allstk; keep permno date sto2a sto2b sto2c me mprc me_p20; run;

data tmp; set tmp; monthend=intnx('month',date,0,'E'); sto=sum(sto2a, sto2b, sto2c); run;

proc sql;
create table tmp
as select a.*, b.mktrf, b.dvix
from tmp a left join storage.vixfactorday1 b 
on a.date=b.futdate;
quit;

proc sort data=tmp; by permno monthend; run;

data tmp; set tmp; if dvix>0 then dvixpos=dvix; else dvixpos=0; run;

proc reg data=tmp(where=(not missing(sto) and not missing(dvix))) edf noprint outest=tmp2; 
by permno monthend;
model sto=mktrf dvix dvixpos;
run;

proc sql;
create table tmpme as select distinct *
from tmp(keep=permno monthend me me_p20 mprc);
quit;

proc sql;
create table tmp2
as select a.*, b.me, b.me_p20, b.mprc
from tmp2 a left join tmpme b 
on a.permno=b.permno
and a.monthend=b.monthend
order by a.monthend;
quit;


%include '/home/ou/wangt657/Daynightreturn/Macros/winsor.sas';
%winsor(tmp2, dvixwin, monthend, dvix dvixpos
, winsor, 0.5 99.5);


proc means data=dvixwin(where=(_edf_>15 and me>me_p20 )) noprint; by monthend;  var dvixpos dvix; output out=dvixts mean=dvixpos dvix; run;

proc sgplot data=dvixts; 
series x=monthend y=dvixpos;
run;

proc sql;
create table dvixts
as select a.*, b.mktrf
from dvixts a left join ff.factors_monthly b on 
intck('month',a.monthend,b.date)=0;
quit;
proc reg data=dvixts; 
model dvixpos=mktrf;
run;
