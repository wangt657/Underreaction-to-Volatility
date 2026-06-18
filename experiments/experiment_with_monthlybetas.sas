%let usevix=0;
ods exclude all;
ods noresults;

data dates;
set crsp.dsi;
where '31dec2023'd>=date>='1jan1986'd;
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

/*
data bvpred; 
set bvpred; 
futrv1m=futrv1m*12;
lagrv=lagrv*252;
lagrv5=lagrv5/5*252;
lagrv22=lagrv22*12;
run;
*/

proc sql;
create table regdata
as select intnx('month',a.date,1,'E') format yymmdd10. as monthend, b.date, 
b.vix,  b.futrv1m, lagrv, lagrv5, lagrv22, nfut, nlag
from eomdates(where=(date>='1dec1987'd)) a left join bvpred b 
on b.date<=a.date;
quit;

proc sort data=regdata; by monthend; run;

%if &usevix=1 %then %do;
proc reg data=regdata(where=(nlag=22 and nfut=22)) edf noprint outest=predcoef;
by monthend;
model futrv1m=vix lagrv lagrv5 lagrv22;
run;

proc sql;
create table bvpred2
as select a.*, b._edf_, b.intercept, b.vix as vixcoef, b.lagrv as lagrvcoef,
 b.lagrv5 as lagrv5coef, b.lagrv22 as lagrv22coef
from bvpred(where=(date>'1jan1988'd)) a inner join eomdates c 
on a.date=c.date
left join predcoef b
on intck('month',a.date,b.monthend)=0;
quit;

/*rvhat is the prediction of the next months rv at monthend;*/
proc sql;
create table bvpred2
as select a.*, b.rv as nextmrv, b._freq_ as nextn
from bvpred2 a left join spxrvmonth b 
on intck('month',a.monthend,b.monthend)=1;
quit;

data bvpred2; set bvpred2; 
rvhat=intercept+vix*vixcoef+lagrv*lagrvcoef+lagrv5*lagrv5coef+lagrv22*lagrv22coef;
rvsurp=nextmrv-rvhat/22*nextn;
run;
%end;

%else %do;
proc reg data=regdata(where=(nlag>=19 and nfut>=19)) edf noprint outest=predcoef;
by monthend;
model futrv1m= lagrv lagrv5 lagrv22;
run;

proc sql;
create table bvpred2
as select a.*, b._edf_, b.intercept, b.lagrv as lagrvcoef, b.lagrv5 as lagrv5coef, b.lagrv22 as lagrv22coef
from bvpred(where=(date>'1jan1988'd)) a inner join eomdates c 
on a.date=c.date
left join predcoef b
on intck('month',a.date,b.monthend)=0;
quit;

/*rvhat is the prediction of the next months rv at monthend;*/
proc sql;
create table bvpred2
as select a.*, b.rv as nextmrv, b._freq_ as nextn
from bvpred2 a left join spxrvmonth b 
on intck('month',a.monthend,b.monthend)=1;
quit;

data bvpred2; set bvpred2; 
if lagrv=. then lagrv=lagrv5/5;
rvhat=intercept+lagrv*lagrvcoef+lagrv5*lagrv5coef+lagrv22*lagrv22coef;
rvsurp=nextmrv-rvhat/22*nextn;
run;

%end;

proc sort data=bvpred2; by date; run;

data storage.rvpred;
set bvpred2(keep=date rvhat rvsurp monthend);
lagrv=0.5*lag(rvhat);
lagrv2=0.5**2*lag2(rvhat);
lagrv3=0.5**3*lag3(rvhat);
lagrv4=0.5**4*lag4(rvhat);
lagrv5=0.5**5*lag5(rvhat);
rvexp=0.5*sum(rvhat,lagrv, lagrv2,lagrv3,lagrv4,lagrv5);
drvhat=rvhat-lag(rvhat);
drvhat2=lag(rvhat)-lag2(rvhat);
drvhat3=lag2(rvhat)-lag3(rvhat);
drvhat4=lag3(rvhat)-lag4(rvhat);
drvhat5=lag4(rvhat)-lag5(rvhat);
lagrvsurp=lag(rvsurp);
lagrvsurp2=lag2(rvsurp);
lagrvsurp3=lag3(rvsurp);
lagrvsurp4=lag4(rvsurp);
lagrvsurp5=lag5(rvsurp);
keep rvexp rvhat rvsurp monthend drvhat drvhat2 drvhat3 drvhat4 drvhat5
lagrvsurp lagrvsurp2 lagrvsurp3 lagrvsurp4 lagrvsurp5;
format monthend yymmdd10.;
run;

PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;
PROC DATASETS LIB=work NOlist MEMTYPE=view kill;RUN; QUIT;

ods exclude none;
ods results;


%let startyear=1986;


data dates;
set crsp.dsi;
where date>'1jan1986'd;
ind=_n_;
keep ind date;
run;

proc sql;
create table vix
as select distinct a.date, a.vix, a.vxo, b.ind
from cboe.cboe a left join dates b 
on a.date=b.date;
quit;

data vix(where=(vix^=. and ind^=.)); set vix; if date<'22sep2003'd then vix=vxo; vix=vix**2; run;

proc sql;
create table vix 
as select a.*, b.vix as futvix, b.date as futdate
from vix(where=(ind^=.)) a left join vix b
on a.ind+22=b.ind;
quit;
proc sql;
create table vix 
as select a.*, b.vix as lagvix5
from vix a left join vix b
on a.ind-5=b.ind;
quit;
proc sql;
create table vix(where=(lagvix22^=.)) 
as select a.*,  intnx('month',a.date,0,'E') as monthend, b.vix as lagvix22
from vix a left join vix b
on a.ind-22=b.ind;
quit;

proc sort data=vix; by monthend descending date; run;
proc sort data=vix nodupkey out=vixeom; by monthend; run;

data vix; set vix(where=(lagvix22^=. and futvix^=.)) ; run;

proc sql;
create table vixeom(where=(futvix^=.))
as select a.*, b.vix as nextvix
from vixeom a left join vixeom b 
on intck('month',a.monthend,b.monthend)=1;
quit;

proc sql;
create table vixregdatam
as select intnx('month',a.date,0,'E') format yymmdd10. as monthend, 
b.date, b.vix as lagvix, b.lagvix5, b.lagvix22, b.futvix
from ff.factors_monthly(where=(date>='1jan1988'd) keep=date) a left join vix b 
on b.futdate<=a.date
order by a.date;
quit;

proc reg data=vixregdatam noprint edf outest=rollingvixm;
by monthend;
model futvix=lagvix lagvix5 lagvix22;
run;

proc sql;
create table vixeom
as select a.monthend format yymmdd10., b._edf_, a.nextvix, a.nextvix-a.vix as dvixsimple, 
sqrt(a.nextvix)-sqrt(a.vix) as dvixsimplert,
b.intercept+b.lagvix*a.vix+b.lagvix5*a.lagvix5+b.lagvix22*a.lagvix22 as vixhat
from vixeom(where=(monthend>"1jan&startyear"d)) a left join rollingvixm b 
on a.monthend=b.monthend;
quit;

data storage.vixeom; set vixeom;
dvix=nextvix-vixhat;
dvixrt=sqrt(nextvix)-sqrt(vixhat);
run;


PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;
PROC DATASETS LIB=work NOlist MEMTYPE=view kill;RUN; QUIT;


libname storage '/scratch/ou/wangtong';
%global workpath;
%let workpath=/home/ou/wangt657/Underreaction to volatility;


%include "&workpath/macros/portrettable.sas";
%include "&workpath/macros/portreturn.sas";
%include "&workpath/macros/portchar.sas";
%include "&workpath/macros/postform_portbeta.sas";
%include "&workpath/macros/vixportsubperiod.sas";
%include "&workpath/macros/vixbetadnport.sas";
%include "&workpath/macros/asymvixbetas.sas";
%include "&workpath/macros/regression.sas";
%include "&workpath/macros/portfolio_indepsorts.sas";
%include "&workpath/macros/test_hypothesis_CRS.sas";
%include "&workpath/macros/alternative_portfolios.sas";
%include "&workpath/macros/crs_regressions.sas";
%include "&workpath/macros/crsreg.sas";
%include "&workpath/macros/winsor.sas";
%include "&workpath/macros/disagree_factor.sas";

%include "&workpath/macros/share issuance and option volume TABLES.sas";


%portrettable(rvbeta36, VIXBETAMONTH, storage.rv36out, ng=5, keepportret=1, portretname=rv36portm, 
begindate='1Jan1989'd,enddate='31Dec2023'd, datafilter=filterprc>5 and meone>me_20 and not missing(rvbeta36),  
betalist=rvbeta36 ,longterm=6);

proc import dbms=csv datafile="&workpath/Data/Generated/rv_forecasts_baseline.csv" 
out=sprv replace;run;

proc sort data=sprv; by month_end; run;
data sprv;set sprv; 
lag_rvft=lag(rv_forecast);
rvsurp=100*(sqrt(rv_forecast*12)-sqrt(lag_rvft*12));
run;

proc sql;
create table tmp
as select a.*, b.rvsurp
from storage.rv36portm1 a left join sprv b 
on a.retdate=b.month_end;
quit;
data tmp; set tmp; format rankdate yymmdd10.; run;

proc model data=tmp(where=(port="port5_1" and rankdate>'1jan2001'd));   
  instruments mktrf  rvsurp ;
   ret=b0+b1*mktrf+b2*rvsurp;   
   fit ret / gmm kernel=(bart,4,0);
   ods output ParameterEstimates=estimates ResidSummary=fit1;
run; 


proc model data=tmp(where=(port="port5_1" and rankdate>'1jan1991'd));   
  instruments mktrf  rvsurp ;
   hml=b0+b1*mktrf+b2*rvsurp;   
   fit hml/ gmm kernel=(bart,4,0);
   ods output ParameterEstimates=estimates ResidSummary=fit1;
run; 

proc means data=tmp(where=(port="port5_1" and rankdate>'1jan1991'd));  var hml; run;



proc import dbms=csv datafile="&workpath/Data/Generated/bv_forecasts_baseline.csv" 
out=sprv replace;run;

proc sort data=sprv; by month_end; run;
data sprv;set sprv; 
lag_bvft=lag(bv_forecast);
rvsurp=100*(sqrt(bv_forecast*12)-sqrt(lag_bvft*12));
run;

proc sql;
create table tmp
as select a.*, b.rvsurp
from storage.rv36portm1 a left join sprv b 
on a.retdate=b.month_end;
quit;


proc model data=tmp(where=(port="port5_1" and rankdate>'1jan1995'd));   
  instruments mktrf rvsurp ;
   ret=b0+b1*mktrf+b2*rvsurp;   
   fit ret / gmm kernel=(bart,4,0);
   ods output ParameterEstimates=estimates ResidSummary=fit1;
run; 





proc import dbms=csv datafile="&workpath/Data/Generated/vix_forecasts_ar1.csv" 
out=sprv replace;run;

proc sql;
create table tmp
as select a.*, b.vix_shock as rvsurp
from storage.rv36portm1 a left join sprv b 
on a.retdate=b.forecast_month;
quit;

proc model data=tmp(where=(port="port5_1" and rankdate<'1jan2001'd));   
  instruments mktrf rvsurp;
   ret=b0+b1*mktrf+b2*rvsurp;  
   fit ret / gmm kernel=(bart,4,0);
   ods output ParameterEstimates=estimates ResidSummary=fit1;
run; 

proc model data=tmp(where=(port="port5_1" and rankdate>'1jan1992'd));   
  instruments mktrf ;
   hml=b0+b1*mktrf;  
   fit hml/ gmm kernel=(bart,4,0);
   ods output ParameterEstimates=estimates ResidSummary=fit1;
run; 


proc import dbms=csv datafile="&workpath/Data/Generated/vix_forecasts_multi.csv" 
out=sprv replace;run;

proc sql;
create table tmp
as select a.*, b.vix_shock as rvsurp
from storage.rv36portm1 a left join sprv b 
on a.retdate=b.forecast_month;
quit;

proc model data=tmp(where=(port="port5_1" and rankdate>'1jan1992'd));   
  instruments mktrf  rvsurp smb umd;
   ret=b0+b1*mktrf+b2*rvsurp+b3*smb+b4*umd;   
   fit ret / gmm kernel=(bart,4,0);
   ods output ParameterEstimates=estimates ResidSummary=fit1;
run; 



data vix; set cboe.cboe; if missing(vix) then vix=vxo; monthend=intnx('month',date,0,'E'); 
keep date monthend vix; run;

proc sort data=vix; by monthend descending date; run;
proc sort data=vix nodupkey; by monthend ;run;
data vix; set vix; lagvix=lag(vix); run;

proc reg data=vix noprint; 
model vix=lagvix;
output out=vixsurp residual=rvsurp;
run;

proc sql;
create table tmp
as select a.*, b.rvsurp
from storage.rv36portm1 a left join vixsurp b 
on a.retdate=b.monthend;
quit;
data tmp; set tmp; format rankdate yymmdd10.; run;

proc model data=tmp(where=(port="port5_1" and '1jan1991'd<rankdate<'1jan2001'd));   
  instruments mktrf  rvsurp smb umd;
   ret=b0+b1*mktrf+b2*rvsurp+b3*smb+b4*umd;   
   fit ret / gmm kernel=(bart,4,0);
   ods output ParameterEstimates=estimates ResidSummary=fit1;
run; 

