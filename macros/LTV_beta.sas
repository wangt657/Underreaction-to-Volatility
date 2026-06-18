%macro ltv_beta(beginyear, endyear);
/******** make_data_for_LTV.sas prepares data for the python code to calculate LTV ******/
ods exclude all;
ods noresults;

%local START END sfilter msfvars msevars beginyear0;
options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;


%let sfilter = (exchcd in (1 2 3) );
%let START=01JAN1996;  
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


PROC IMPORT OUT=LTV
    DATAFILE="&workpath/Python/Output/LTV_out.csv" 
    DBMS=CSV 
    REPLACE;
    GETNAMES=YES; 
RUN;

PROC IMPORT OUT=LTV_cboe
    DATAFILE="&workpath/Python/Output/ltv_date_close.csv" 
    DBMS=CSV 
    REPLACE;
    GETNAMES=YES; 
RUN;

data storage.ltv; set ltv(where=(date<'1jan2006'd)) ltv_cboe(rename=(close=ltv)); run;


proc sort data=storage.ltv; by date; run;
data ltv;
set storage.ltv;
dltv=ltv-lag(ltv);
if dltv<0 then dltvneg=dltv; else dltvneg=0;
run;

proc sql;
create table _crsp2
as select a.*, dltv, dltvneg
from _crsp2(drop=bid ask) a left join ltv b
on a.date=b.date;
quit;

data _crsp2;
set _crsp2;
exret=exret*100;
mktrf=mktrf*100;
run;


proc sort data=_crsp2; by permno rankdate; run;
proc reg data=_crsp2(where=(not missing (exret) and not missing(mktrf) and not missing(dltv) )) 
noprint edf outest=ltvbeta;
      model exret=mktrf dltv;
	  by permno rankdate;
run;

proc reg data=_crsp2(where=(not missing (exret) and not missing(mktrf) and not missing(dltv) )) 
noprint outest=ltvbeta_asym;
      model exret=mktrf dltv dltvneg;
	  by permno rankdate;
run;

data ltvbeta_asym; set ltvbeta_asym; 
ltvbetaneg=dltv+dltvneg;
ltvbetapos=dltv;
run;


data storage.ltvbeta;
merge ltvbeta(keep=permno rankdate _edf_ dltv mktrf)
ltvbeta_asym(keep=permno rankdate ltvbetapos ltvbetaneg);
by permno rankdate;
run;


data storage.ltvbeta;
set storage.ltvbeta;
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
create table storage.ltvbeta
as select distinct a.*, abs(b.prc*b.shrout) as meone, abs(b.prc) as filterprc, b.exchcd, b.shrcd
from storage.ltvbeta a left join (select *, intnx('month',date,0,'E') as monthend from crsp_m) b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;


data storage.ltvbetas;
set storage.ltvbeta;
shrcd2=mod(shrcd,10);
shrcd1=int(shrcd/10);
if 6<=month(rankdate) then compyear=year(rankdate); else compyear=year(rankdate)-1; 
run;

proc sql;
create table storage.ltvbetas
as select distinct a.*, b.beme, b.me as compme, log(b.me/1000) as logme
from storage.ltvbetas a left join storage.ffmebm b 
on a.permno=b.permno
and a.compyear=year(b.date);
quit;


proc sql;
create table storage.ltvbetas
as select a.*, b.me20, b.beme20
from storage.ltvbetas a left join storage.mebebreak b 
on a.compyear=year(b.date);
quit;




ods exclude none;
ods results;

PROC DATASETS LIB=work NOlist MEMTYPE=view kill;RUN; QUIT;
PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;

%mend;



