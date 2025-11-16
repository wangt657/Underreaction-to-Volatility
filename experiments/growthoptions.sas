
data tmp; 
set storage.vixbeta; 
keep permno rankdate year;
if month(rankdate)<=6 then year=year(rankdate)-2; else year=year(rankdate)-1;
run;

proc sql;
create table tmp
as select a.*, b.rd, b.at, b.beme, b.gp,  b.inv, b.acc
from tmp a left join storage.annualfundamentals b 
on a.permno=b.permno
and a.year=b.fyear;
quit;

proc sql;
create table storage.vixbetagrowth
as select a.*, b.rd, b.at, b.beme, b.gp,  b.inv, b.acc
from storage.vixbeta a left join tmp b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;

proc sql;
create table storage.vixbetagrowth
as select a.*, b.ivol
from storage.vixbetagrowth a left join storage.ivol b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;


proc sort data=storage.vixbetagrowth; by rankdate; run;

proc rank data=storage.vixbetagrowth groups=3 out=storage.vixbetagrowth;
by rankdate;
var ivol;
ranks ivolr;
run;

proc rank data=storage.vixbetagrowth groups=3 out=storage.vixbetagrowth;
by rankdate;
var beme;
ranks bmr;
run;

proc rank data=storage.vixbetagrowth groups=3 out=storage.vixbetagrowth;
by rankdate;
var meone;
ranks mer;
run;


%portrettable(vixbeta3f, vixbetagrowth, storage.vixoutivol, ng=5, keepportret=1, portretname=ivolvixportm, 
begindate='1Jan1986'd,enddate='31Dec2022'd, datafilter=filterprc>5 and mer>0 ,  
betalist=vixbeta  mktbeta,longterm=6, charnw=1);


