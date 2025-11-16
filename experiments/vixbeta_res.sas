%macro vixbeta_res(beginyear, endyear);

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
create table vixfactor
as select *, intnx('month',futdate,0,'E') as rankdate
from storage.vixfactorday1;
quit;

proc sql;
create table vixfactor2
as select a.rankdate, b.futdate, b.dvix, b.mktrf
from (select distinct rankdate from vixfactor) a left join vixfactor b 
on intck('month',b.futdate,a.rankdate) in (0 1 2 3 4 5)
order by a.rankdate;
quit;

proc reg data=vixfactor2 noprint;
by rankdate;
model dvix=mktrf;
output out=vixres
r=dvixres;
run;

data vixres; set vixres; where intck('month',futdate,rankdate)=0; run;

proc sql;
create table _crsp2
as select a.*, intnx('month',a.date,0,'E') as rankdate,  (b.mktrf+b.rf)**2 as mktsqr, a.ret-b.rf as exret,

intnx('month',a.date,-1,'E') as lagrankdate

from crsp_d(where=(not missing(ret) and ret>=-1)) a left join ff.factors_daily b
on a.date=b.date;
quit;

*b.dvixres;

proc sql;
create table _crsp2
as select a.*,  b.dvixres, b.dvix, b.mktrf
from _crsp2 a left join vixres b
on a.date=b.futdate;
quit;

proc sql;
create table _crsp2
as select a.*, a.exret-a.mktrf*b.mktbeta as retres
from _crsp2 a left join storage.simplebeta b 
on a.permno=b.permno
and a.lagrankdate=b.rankdate;
quit;

proc sort data=_crsp2; by permno rankdate; run;


/*proc reg data=_crsp2(where=(not missing (exret) and not missing(dvix))) noprint;
      model exret=mktrf;
	  by permno rankdate;
	  output out=crsp3
	  r=retres;
run;*/

proc reg data=_crsp2(where=(not missing (retres) and not missing(dvix))) noprint edf outest=storage.vixbeta_res;
      model retres=dvixres;
	  by permno rankdate;
run;


data storage.vixbeta_res;
set storage.vixbeta_res; 
where _edf_>=14;
vixbeta_res=dvixres;
keep rankdate permno vixbeta_res;
run;


%let beginyear0=%eval(&beginyear-1); 
%let START=01JAN&beginyear0;  
%let END  =31DEC&endyear;
%let sfilter = (exchcd in (1 2 3) and shrcd in (10,11));
%let msfvars = permno date prc shrout;
%let msevars = exchcd shrcd;

%crspmerge(s=m,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

proc sql;
create table storage.vixbeta_res
as select distinct a.*, abs(b.prc*b.shrout) as meone, abs(b.prc) as filterprc, b.exchcd
from storage.vixbeta_res a left join (select *, intnx('month',date,0,'E') as monthend from crsp_m) b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;


ods exclude none;
ods results;

PROC DATASETS LIB=work NOlist MEMTYPE=view kill;RUN; QUIT;
PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;


%mend;
