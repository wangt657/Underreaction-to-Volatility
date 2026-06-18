%macro vixbeta_decompose(beginyear, endyear, inputdata=vixcomponents, suffix=);

ods exclude all;
ods noresults;

%local START END sfilter msfvars msevars beginyear0;
options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;


%let sfilter = (exchcd in (1 2 3) );
%let START=01JAN2000;  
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


data vix;
set storage.&inputdata;
if dbv<0 then dbvneg=dbv; else dbvneg=0;
if djump<0 then djumpneg=djump; else djumpneg=0;
if dprem<0 then dpremneg=dprem; else dpremneg=0;
if djump2<0 then djump2neg=djump2; else djump2neg=0;
run;

proc sql;
create table _crsp2
as select a.*, dbv*10000 as dbv, dbvneg*10000 as dbvneg, djump*10000 as djump, djump2*10000 as djump2, 
djumpneg*10000 as djumpneg, djump2neg*10000 as djump2neg,
 dprem, dpremneg
from _crsp2(drop=bid ask) a left join vix b
on a.date=b.date;
quit;

data _crsp2;
set _crsp2;
exret=exret*100;
mktrf=mktrf*100;
run;


proc sort data=_crsp2; by permno rankdate; run;
proc reg data=_crsp2(where=(not missing (exret) and not missing(mktrf) and not missing(dbv) and not missing(dprem))) 
noprint edf outest=bvbeta;
      model exret=mktrf dbv;
	  by permno rankdate;
run;

proc reg data=_crsp2(where=(not missing (exret) and not missing(mktrf) and not missing(dbv) and not missing(dprem))) 
noprint outest=bvbeta_asym;
      model exret=mktrf dbv dbvneg;
	  by permno rankdate;
run;

proc reg data=_crsp2(where=(not missing (exret) and not missing(mktrf) and not missing(dbv) and not missing(dprem))) 
noprint outest=jumpbeta;
      model exret=mktrf djump;
	  by permno rankdate;
run;

proc reg data=_crsp2(where=(not missing (exret) and not missing(mktrf) and not missing(dbv) and not missing(dprem))) 
noprint outest=jumpbeta_asym;
      model exret=mktrf djump djumpneg;
	  by permno rankdate;
run;
proc reg data=_crsp2(where=(not missing (exret) and not missing(mktrf) and not missing(dbv) and not missing(dprem))) 
noprint outest=jump2beta_asym;
      model exret=mktrf djump2 djump2neg;
	  by permno rankdate;
run;

proc reg data=_crsp2(where=(not missing (exret) and not missing(mktrf) and not missing(dbv) and not missing(dprem))) 
noprint outest=prembeta;
      model exret=mktrf dprem;
	  by permno rankdate;
run;

proc reg data=_crsp2(where=(not missing (exret) and not missing(mktrf) and not missing(dbv) and not missing(dprem))) 
noprint outest=prembeta_asym;
      model exret=mktrf dprem dpremneg;
	  by permno rankdate;
run;


data prembeta_asym; set prembeta_asym; 
prembetaneg=dprem+dpremneg;
prembetapos=dprem;
run;

data jumpbeta_asym; set jumpbeta_asym; 
jumpbetaneg=djump+djumpneg;
jumpbetapos=djump;
run;
data jump2beta_asym; set jump2beta_asym; 
jump2betaneg=djump2+djump2neg;
jump2betapos=djump2;
run;

data bvbeta_asym; set bvbeta_asym; 
bvbetaneg=dbv+dbvneg;
bvbetapos=dbv;
run;

data storage.vixbeta_components&suffix;
merge bvbeta(keep=permno rankdate _edf_ dbv mktrf)
bvbeta_asym(keep=permno rankdate bvbetapos bvbetaneg)
jumpbeta(keep=permno rankdate djump)
jumpbeta_asym(keep=permno rankdate jumpbetapos jumpbetaneg)
jump2beta_asym(keep=permno rankdate jump2betapos jump2betaneg)
prembeta(keep=permno rankdate dprem)
prembeta_asym(keep=permno rankdate prembetapos prembetaneg);
by permno rankdate;
run;


data storage.vixbeta_components&suffix;
set storage.vixbeta_components&suffix;
where (_edf_>13 or (_edf_>=11 and rankdate='30sep2001'd));
run;


%let beginyear0=%eval(&beginyear-1); 
%let START=01JAN&beginyear0;  
%let END  =31DEC&endyear;
%let sfilter = (exchcd in (1 2 3));
%let msfvars = permno date prc shrout;
%let msevars = exchcd shrcd;

%crspmerge(s=m,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

proc sql;
create table storage.vixbeta_components&suffix
as select distinct a.*, abs(b.prc*b.shrout) as meone, abs(b.prc) as filterprc, b.exchcd, b.shrcd
from storage.vixbeta_components&suffix a left join (select *, intnx('month',date,0,'E') as monthend from crsp_m) b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;


data storage.vixbeta_components&suffix;
set storage.vixbeta_components&suffix;
shrcd2=mod(shrcd,10);
shrcd1=int(shrcd/10);
if 6<=month(rankdate) then compyear=year(rankdate); else compyear=year(rankdate)-1; 
run;

proc sql;
create table storage.vixbeta_components&suffix
as select distinct a.*, b.beme, b.me as compme, log(b.me/1000) as logme
from storage.vixbeta_components&suffix a left join storage.ffmebm b 
on a.permno=b.permno
and a.compyear=year(b.date);
quit;


proc sql;
create table storage.vixbeta_components&suffix
as select a.*, b.me20, b.beme20
from storage.vixbeta_components&suffix a left join storage.mebebreak b 
on a.compyear=year(b.date);
quit;




ods exclude none;
ods results;

PROC DATASETS LIB=work NOlist MEMTYPE=view kill;RUN; QUIT;
PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;

%mend;



