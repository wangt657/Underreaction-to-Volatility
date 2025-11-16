%macro vixbeta_garch(beginyear, endyear);


ods exclude all;
ods noresults;

options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;

%let beginyear0=%eval(&beginyear-1);
%let START=01JAN&beginyear;  
%let START0=01JAN&beginyear0;
%let END  =31DEC&endyear;
%let sfilter = (exchcd in (1 2 3) and shrcd in (10,11));
%let msfvars = permno date ret;
%let msevars = exchcd shrcd;

%crspmerge(s=d,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);
/*
proc sql;
create table garchdata
as select intnx('month',a.date,0,'E') as monthend, b.mktrf+b.rf as mktret, b.date
from ff.factors_monthly(where=(date>"&START"d)) a left join ff.factors_daily(where=(date>"&START0"d)) b 
on 0<=intck('month',b.date,a.date)<=11
order by a.date,b.date;
quit;

 proc autoreg data = garchdata ;
      by monthend;
      model mktret = / garch = ( q=1,p=1 ) noprint ;
      output out = pred  cev=vhat;
 run ;
 
 data pred(where=(intck('month',date,monthend)=0));
 set pred; 
 drv=mktret**2-lag(vhat);
 run;
 
 proc sql;
 create table pred
 as select a.date, a.drv, b.mktrf, b.rf
 from pred a left join ff.factors_daily(where=(date>"&START"d)) b 
 on a.date=b.date;
 quit;
 
 data pred(where=(intck('month',date,monthend)=0));
 set pred; 
 drv=mktret**2-lag(vhat);
 run;
 
 proc sql;
 create table pred
 as select a.date, a.drv, b.mktrf, b.rf
 from pred a left join ff.factors_daily(where=(date>"&START"d)) b 
 on a.date=b.date;
 quit;
 */


proc sql;
create table garchdata
as select a.date as form_date, b.mktrf+b.rf as mktret, b.date
from ff.factors_daily(where=(date>"&START"d)) a left join ff.factors_daily(where=(date>"&START0"d)) b 
on 0<a.date-b.date<=365
order by a.date,b.date;
quit;

ods exclude all;
ods noresults;

 proc autoreg data = garchdata ;
      by form_date;
      model mktret = / garch = ( q=1,p=1 ) noprint ;
      output out = pred  cev=vhat;
 run ;
 
 
ods exclude none;
ods results;

proc sort data=pred; by form_date descending date; run;
proc sort data=pred nodupkey; by form_date; run;

proc sql;
create table pred
as select a.form_date as date, b.mktrf, b.rf, (b.mktrf+b.rf)**2-a.vhat as drv
from pred a left join ff.factors_daily b 
on a.form_date=b.date;
quit;
 


proc sql;
create table _crsp2
as select a.*, intnx('month',a.date,0,'E') as rankdate, b.drv, b.mktrf, a.ret-b.rf as exret
from crsp_d(where=(not missing(ret) and ret>=-1)) a left join pred b
on a.date=b.date;
quit;


proc sort data=_crsp2; by permno rankdate; run;
proc reg data=_crsp2(where=(exret^=. and drv^=.)) noprint edf tableout outest=storage.vixbetagarch0;
      model exret=mktrf drv;
	  by permno rankdate;
run;

proc reg data=_crsp2(where=(exret^=. and drv^=.)) noprint edf tableout outest=capmbeta;
      model exret=mktrf;
	  by permno rankdate;
run;


data vixbetagarch; set storage.vixbetagarch0; retain lagedf; if _edf_=. then _edf_=lagedf; lagedf=_edf_; run;


%let msfvars = permno date prc shrout;

%crspmerge(s=m,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

proc sql;
create table storage.vixbetagarch
as select distinct a.*, abs(b.prc*b.shrout) as meone, abs(b.prc) as filterprc, b.exchcd
from vixbetagarch(where=(_type_="T" and _edf_>=14)) a left join (select *, intnx('month',date,0,'E') as monthend from crsp_m) b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;

proc sql;
create table storage.vixbetagarch
as select distinct a.*, b.ivol
from storage.vixbetagarch a left join storage.ivol b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;


PROC DATASETS LIB=work NOlist MEMTYPE=view kill;RUN; QUIT;
PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;


%mend;
 
 
 