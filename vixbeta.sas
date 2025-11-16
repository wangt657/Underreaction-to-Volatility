%macro vixbeta(beginyear, endyear);
%let beginyear=1986;
%let endyear=2020;
options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;

%let START=01JAN&beginyear;  
%let END  =31DEC&endyear;
%let sfilter = (exchcd in (1 2 3) and shrcd in (10,11));
%let msfvars = permno date ret;
%let msevars = exchcd shrcd;

%crspmerge(s=d,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

proc sql;
create table _crsp2
as select a.*, intnx('month',a.date,0,'E') as rankdate, b.mktrf, a.ret-b.rf as exret
from crsp_d(where=(not missing(ret) and ret>=-1)) a left join ff.factors_daily b
on a.date=b.date;
quit;

proc sort data=cboe.cboe nodupkey out=vix; by date; run;
data vix; set vix; dvxo=vxo-lag(vxo); run;

proc sql;
create table storage.vixfactorday1
as select a.date, a.mktrf as mktret, b.vix, b.vxo
from ff.factors_daily(where=("&START"d<=date<="&END"d)) a left join (select distinct date, vix, vxo from cboe.cboe) b 
on a.date=b.date
order by a.date;
quit;

data storage.vixfactorday1(rename=(lagdate=date)); set storage.vixfactorday1; 
lagdate=lag(date); dvix=vix-lag(vix); dvxo=vxo-lag(vxo); if date<'22sep2003'd and dvxo^=. then dvix=dvxo;
futdate=date; drop date; run;


data vix2;
set storage.vixfactorday1;
if dvix>0 then dvixpos=dvix; else dvixpos=0;
run;

proc sql;
create table vixcompare
as select a.*, b.dvix
from vix a left join vix2 b 
on a.date=b.futdate;
quit;
proc corr data=vixcompare; var dvix dvxo; run;
 
proc sql;
create table _crsp2
as select a.*, b.dvix as dvxo
from _crsp2 a left join vix2 b
on a.date=b.futdate;
quit;

proc sort data=_crsp2; by permno rankdate; run;
proc reg data=_crsp2 noprint edf outest=storage.vixbetaold;
      model ret=mktrf dvxo;
	  by permno rankdate;
run;


proc reg data=_crsp2 noprint edf outest=mktbeta;
      model ret=mktrf;
	  by permno rankdate;
run;

proc sql;
create table storage.vixbetaold
as select a.*, b.mktrf as mktbetasingle
from storage.vixbetaold a left join mktbeta b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;

data storage.vixbetaold;
set storage.vixbetaold; 
vixbeta=dvxo;
mktbeta=mktrf;
keep rankdate permno _edf_ mktbetasingle vixbeta mktbeta;
run;



PROC DATASETS LIB=work NOlist MEMTYPE=view kill;RUN; QUIT;
PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;


%mend;
