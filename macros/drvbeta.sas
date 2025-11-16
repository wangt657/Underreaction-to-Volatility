%macro drvbeta(beginyear, endyear);

ods exclude all;
ods noresults;

data dates;
set crsp.dsi;
where '31dec2020'd>=date>='1jan1986'd;
ind=_n_;
monthend=intnx('month',date,0,'E');
keep ind date monthend;
run;

proc sql;
create table eomdates
as select *
from dates 
group by monthend
having date=max(date);
quit;

proc sort data=storage.spxrv; by monthend; run;
proc means data=storage.spxrv noprint; by monthend; var rv; output out=spxrvmonth sum=rv; run; 

proc sql;
create table dates
as select a.*, b.date as futdate1m 
from dates a left join dates b 
on a.ind+22=b.ind;
quit;

proc sql;
create table dates
as select a.*, b.date as lagdate5 
from dates a left join dates b 
on a.ind-5=b.ind;
quit;

proc sql;
create table dates
as select a.*, b.date as lagdate22 
from dates a left join dates b 
on a.ind-22=b.ind;
quit;


proc sql;
create table dates
as select distinct a.*, sum(b.rv) as futrv1m, count(b.date) as nfut
from dates a left join storage.spxrv b 
on a.date<b.date<=a.futdate1m
group by a.date;
quit;

proc sql;
create table dates
as select distinct a.*, sum(b.rv) as lagrv5
from dates a left join storage.spxrv b 
on a.lagdate5<b.date<=a.date
group by a.date;
quit;

proc sql;
create table dates
as select distinct a.*, sum(b.rv) as lagrv22, count(b.date) as nlag
from dates a left join storage.spxrv b 
on a.lagdate22<b.date<=a.date
group by a.date;
quit;

proc sql;
create table bvpred
as select a.*,b.rv as lagrv
from dates a left join storage.spxrv b 
on a.date=b.date;
quit;

proc sort data=cboe.cboe out=tmp nodupkey; by date; run;
data tmp; set tmp; if date<'22sep2003'd and vxo^=. then vix=vxo; run;

proc sql;
create table bvpred
as select a.*,(b.vix/100)**2 as vix
from bvpred a left join tmp b 
on a.date=b.date;
quit;

proc reg data=bvpred(where=(nlag>18 and nfut>18));
model futrv1m=lagrv lagrv5 lagrv22;
output out=predrv predicted=rvhat;
run;

data predrv; set predrv;
drvhat=rvhat-lag(rvhat);
run;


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

proc sql;
create table vix
as select a.*, b.drvhat
from storage.vixfactorday1 a left join predrv b 
on a.futdate=b.date;
quit;

proc sql;
create table _crsp2
as select a.*, b.dvix, b.drvhat
from _crsp2 a left join vix b
on a.date=b.futdate;
quit;


proc sort data=_crsp2; by permno rankdate; run;
proc reg data=_crsp2(where=(not missing (exret) and not missing(mktrf) and not missing(drvhat))) noprint edf outest=storage.drvbeta;
      model exret=mktrf drvhat;
	  by permno rankdate;
run;

proc reg data=_crsp2(where=(not missing (exret) and not missing(mktrf) and not missing(drvhat) and not missing(dvix))) noprint edf outest=drvbeta2;
      model exret=mktrf dvix drvhat;
	  by permno rankdate;
run;


proc sql;
create table storage.drvbeta
as select a.*, b.dvix as dvix3f, b.drvhat as drvhat3f
from storage.drvbeta(where=(_edf_>=14)) a left join drvbeta2 b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;


%let beginyear0=%eval(&beginyear-1); 
%let START=01JAN&beginyear0;  
%let END  =31DEC&endyear;
%let sfilter = (exchcd in (1 2 3) and shrcd in (10,11));
%let msfvars = permno date prc shrout;
%let msevars = exchcd shrcd;

%crspmerge(s=m,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

proc sql;
create table storage.drvbeta
as select distinct a.*, abs(b.prc*b.shrout) as meone, abs(b.prc) as filterprc, b.exchcd
from storage.drvbeta a left join (select *, intnx('month',date,0,'E') as monthend from crsp_m) b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;


ods exclude none;
ods results;

PROC DATASETS LIB=work NOlist MEMTYPE=view kill;RUN; QUIT;
PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;


%mend;

