%macro vixbeta_allstock(beginyear, endyear);

ods exclude all;
ods noresults;

%local START END sfilter msfvars msevars beginyear0;
options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;


%let sfilter = (exchcd in (1 2 3) );
%let START=01JAN&beginyear;  
%let END  =31DEC&endyear;
%let msfvars = permno date ret;
%let msevars = exchcd shrcd;
%crspmerge(s=d,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

proc sql;
create table _crsp2
as select a.*, intnx('month',a.date,0,'E') as rankdate, b.mktrf, a.ret-b.rf as exret
from crsp_d(where=(not missing(ret) and ret>=-1)) a left join ff.factors_daily b
on a.date=b.date;
quit;


data vix;
set storage.vixfactorday1;
if dvix>0 then dvixpos=dvix; else dvixpos=0;
if dvix>0 then posind=1; else posind=0;
monthend=intnx('month',date,0,'E');
run;


proc sort data=vix; by monthend; run;
proc means data=vix noprint; by monthend; output out=vixcount sum(posind)=pnum; run;

proc sql;
create table _crsp2
as select a.*, b.dvix, b.dvixpos
from _crsp2 a left join vix b
on a.date=b.futdate;
quit;

data _crsp2;
set _crsp2;
exret=exret*100;
mktrf=mktrf*100;

run;


proc sort data=_crsp2; by permno rankdate; run;
proc reg data=_crsp2(where=(not missing (exret) and not missing(mktrf) and not missing(dvix))) 
noprint edf outest=storage.vixbetaallstk;
      model exret=mktrf dvix;
	  by permno rankdate;
run;
proc reg data=_crsp2(where=(not missing (exret) and not missing(mktrf) )) 
noprint edf outest=mktbeta;
      model exret=mktrf;
	  by permno rankdate;
run;



data storage.vixbetaallstk;
set storage.vixbetaallstk; 
where (_edf_>14 or (_edf_>=12 and rankdate='30sep2001'd));
vixbeta=dvix;
mktbeta=mktrf;
keep rankdate permno vixbeta mktbeta ;
run;
proc sql;
create table storage.vixbetaallstk
as select a.* , b.mktrf as capmbeta
from storage.vixbetaallstk a left join mktbeta b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;

%let beginyear0=%eval(&beginyear-1); 
%let START=01JAN&beginyear0;  
%let END  =31DEC&endyear;
%let sfilter = (exchcd in (1 2 3));
%let msfvars = permno date prc shrout;
%let msevars = exchcd shrcd;

%crspmerge(s=m,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

proc sql;
create table storage.vixbetaallstk
as select distinct a.*, abs(b.prc*b.shrout) as meone, abs(b.prc) as filterprc, b.exchcd, b.shrcd
from storage.vixbetaallstk a left join (select *, intnx('month',date,0,'E') as monthend from crsp_m) b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;


ods exclude none;
ods results;

PROC DATASETS LIB=work NOlist MEMTYPE=view kill;RUN; QUIT;
PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;

%mend;

libname storage '/scratch/ou/wangtong';
%vixbeta_allstock(1986, 2022);






data storage.vixbetaallstk;
set storage.vixbetaallstk;
shrcd2=mod(shrcd,10);
shrcd1=int(shrcd/10);
run;

%global workpath;
%let workpath=/home/ou/wangt657/Underreaction to volatility;

proc import dbms=csv datafile="&workpath/Data/FF_2005.csv" 
out=storage.ff_2005 replace;run;

data storage.ff_2005; set storage.ff_2005; monthend=intnx('month',mdy(mod(yyyymm,100),1,int(yyyymm/100)),0,'E'); 
format monthend yymmdd10.; run;

%include "&workpath/experiments/portreturn_test.sas";

%portrettable(vixbeta, vixbetaallstk, storage.vixout, ng=5, keepportret=1, portretname=vixportm, 
begindate='1Jan1986'd,enddate='30Nov2000'd, nw=13, datafilter=shrcd1 in (1 2 3) and shrcd2 in (0 1 2),  
betalist=vixbeta  mktbeta ,longterm=6, charnw=1);

proc sort data=storage.vixportm1; by port; run;
proc means data=storage.vixportm1; by port; var ret; run;
