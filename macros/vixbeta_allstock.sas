%macro vixbeta_allstock(beginyear, endyear,name=allstk,factorname=day1);

ods exclude all;
ods noresults;

%local START END sfilter msfvars msevars beginyear0;
options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;


%let sfilter = (exchcd in (1 2 3) );
%let START=01JAN&beginyear;  
%let END  =31DEC&endyear;
%let msfvars = permno date ret bid ask;
%let msevars = exchcd shrcd;
%crspmerge(s=d,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

proc sql;
create table _crsp2(drop=ret)
as select a.*, intnx('month',a.date,0,'E') as rankdate, b.mktrf, a.ret-b.rf as exret
from crsp_d(where=(not missing(ret) and ret>=-1)) a left join ff.factors_daily b
on a.date=b.date;
quit;

proc sql;
create table bas
as select permno,rankdate,2*(ask-bid)/(ask+bid) as bas
from _crsp2
group by permno,rankdate
having date=max(date);
quit;

data vix;
set storage.vixfactor&factorname;
if dvix<0 then dvixneg=dvix; else dvixneg=0;
if dvix<0 then negind=1; else negind=0;
monthend=intnx('month',date,0,'E');
run;


proc sort data=vix; by monthend; run;
proc means data=vix noprint; by monthend; output out=vixcount sum(negind)=nnum; run;

proc sql;
create table _crsp2
as select a.*, b.dvix, b.dvixneg
from _crsp2(drop=bid ask) a left join vix b
on a.date=b.futdate;
quit;

data _crsp2;
set _crsp2;
exret=exret*100;
mktrf=mktrf*100;
run;


proc sort data=_crsp2; by permno rankdate; run;
proc reg data=_crsp2(where=(not missing (exret) and not missing(mktrf) and not missing(dvix))) 
noprint edf outest=storage.vixbeta&name;
      model exret=mktrf dvix;
	  by permno rankdate;
run;

proc reg data=_crsp2(where=(not missing (exret) and not missing(mktrf) and not missing(dvix))) 
noprint edf outest=asymvixbetaallstk;
      model exret=mktrf dvix dvixneg;
	  by permno rankdate;
run;
proc reg data=_crsp2(where=(not missing (exret) and not missing(mktrf) )) 
noprint edf outest=mktbeta;
      model exret=mktrf;
	  by permno rankdate;
run;

data asymvixbetaallstk; set asymvixbetaallstk; 
vixbetaneg=dvix+dvixneg;
vixbetapos=dvix;
run;

proc sql;
create table  storage.vixbeta&name
as select a.*, b.vixbetaneg, b.vixbetapos
from  storage.vixbeta&name a left join asymvixbetaallstk b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;


data storage.vixbeta&name;
set storage.vixbeta&name; 
where (_edf_>14 or (_edf_>=12 and rankdate='30sep2001'd));
vixbeta=dvix;
mktbeta=mktrf;
keep rankdate permno vixbeta mktbeta vixbetaneg vixbetapos;
run;


%let beginyear0=%eval(&beginyear-1); 
%let START=01JAN&beginyear0;  
%let END  =31DEC&endyear;
%let sfilter = (exchcd in (1 2 3));
%let msfvars = permno date prc shrout;
%let msevars = exchcd shrcd;

%crspmerge(s=m,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

proc sql;
create table storage.vixbeta&name
as select distinct a.*, abs(b.prc*b.shrout) as meone, abs(b.prc) as filterprc, b.exchcd, b.shrcd
from storage.vixbeta&name a left join (select *, intnx('month',date,0,'E') as monthend from crsp_m) b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;


data storage.vixbeta&name;
set storage.vixbeta&name;
shrcd2=mod(shrcd,10);
shrcd1=int(shrcd/10);
if 6<=month(rankdate) then compyear=year(rankdate); else compyear=year(rankdate)-1; 
run;

proc sql;
create table storage.vixbeta&name
as select distinct a.*, b.beme, b.me as compme, log(b.me/1000) as logme
from storage.vixbeta&name a left join storage.ffmebm b 
on a.permno=b.permno
and a.compyear=year(b.date);
quit;


proc sql;
create table storage.vixbeta&name
as select a.*, b.me20, b.beme20
from storage.vixbeta&name a left join storage.mebebreak b 
on a.compyear=year(b.date);
quit;

proc sql;
create table storage.vixbeta&name
as select a.* , b.mktrf as capmbeta
from storage.vixbeta&name a left join mktbeta b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;

proc sql;
create table storage.vixbeta&name
as select distinct a.*, b.bas
from storage.vixbeta&name a left join bas(where=(0<bas<=.3)) b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;



ods exclude none;
ods results;

PROC DATASETS LIB=work NOlist MEMTYPE=view kill;RUN; QUIT;
PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;

%mend;



