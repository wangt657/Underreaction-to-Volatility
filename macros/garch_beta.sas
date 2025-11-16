%macro garch_beta(beginyear, endyear);

proc import dbms=csv datafile="&workpath/Data/ht2022.csv" 
out=ht replace;run;
data sp;
set crspa.dsp500;
where '1jan2023'd>caldt>'1jan1986'd;
run;
data sp;
merge sp ht(firstobs=2);
vol=sqrt(var);
dvix=(vol-lag(vol))*100;
keep caldt sprtrn vol dvix;
run;

ods exclude all;
ods noresults;

options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;

%let START=01JAN&beginyear;  
%let END  =31DEC&endyear;
%let sfilter = (exchcd in (1 2 3) and shrcd in (10,11));
%let msfvars = permno date ret;
%let msevars = exchcd shrcd;

%crspmerge(s=d,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

proc sql;
create table _crsp2
as select a.*, intnx('month',a.date,0,'E') as rankdate, b.mktrf, (b.mktrf+b.rf)**2 as mktsqr, a.ret-b.rf as exret
from crsp_d(where=(not missing(ret) and ret>=-1)) a left join ff.factors_daily b
on a.date=b.date;
quit;


proc sql;
create table _crsp2
as select a.*, b.dvix
from _crsp2 a left join sp b
on a.date=b.caldt;
quit;

data _crsp2;
set _crsp2;
exret=exret*100;
mktrf=mktrf*100;
mktsqr=mktsqr*10000;
run;

proc sort data=_crsp2; by permno rankdate; run;
proc reg data=_crsp2(where=(not missing (exret) and not missing(mktrf) and not missing(dvix))) noprint edf outest=storage.garchbeta;
      model exret=mktrf dvix;
	  by permno rankdate;
run;


proc reg data=_crsp2(where=(not missing (exret) and not missing(mktrf) and not missing(dvix) and not missing(mktsqr))) 
noprint edf outest=garchbeta3f;
      model exret=mktrf mktsqr dvix;
	  by permno rankdate;
run;


proc sql;
create table storage.garchbeta
as select a.*, b.mktsqr as coskew, b.dvix as garchbeta3f, b.mktrf as mktbeta3f
from storage.garchbeta a left join garchbeta3f b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;


data storage.garchbeta;
set storage.garchbeta; 
where _edf_>=14;
garchbeta=dvix;
mktbeta=mktrf;
keep rankdate permno garchbeta mktbeta coskew garchbeta3f mktbeta3f;
run;


%let beginyear0=%eval(&beginyear-1); 
%let START=01JAN&beginyear0;  
%let END  =31DEC&endyear;
%let sfilter = (exchcd in (1 2 3) and shrcd in (10,11));
%let msfvars = permno date prc shrout;
%let msevars = exchcd shrcd;

%crspmerge(s=m,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

proc sql;
create table storage.garchbeta
as select distinct a.*, abs(b.prc*b.shrout) as meone, abs(b.prc) as filterprc, b.exchcd
from storage.garchbeta a left join (select *, intnx('month',date,0,'E') as monthend from crsp_m) b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;

ods exclude none;
ods results;

PROC DATASETS LIB=work NOlist MEMTYPE=view kill;RUN; QUIT;
PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;

%mend;