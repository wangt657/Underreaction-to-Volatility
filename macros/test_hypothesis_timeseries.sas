%macro test_hypothesis_timeseries(portdata, windown=24, nw=36, scalebyvar=0, myfilter=exchcd^=3);

%portrettable(vixbeta, vixbeta, storage.vixout, ng=5, keepportret=1, portretname=vixportm, 
begindate='1Jan1986'd,enddate='31Dec2022'd, datafilter=filterprc>5 and &myfilter,  
betalist=vixbeta,longterm=6, charnw=1);

data sp500;
set crspa.dsp500(where=(caldt>='1jan1985'd));
retsqr=log(spindx/lag(spindx))**2;
run;

proc sql;
create table vsr
as select distinct a.dateff, sum(b.retsqr)/30*365 as rv, sum(b.retsqr) as rvm
from ff.factors_monthly(keep=dateff where=(dateff>'1jan1986'd)) a left join sp500 b 
on a.dateff<b.caldt<=a.dateff+30
group by a.dateff;
quit;

proc sql;
create table vixcboe
as select distinct vix, date, intnx('month',date,0,'E') as monthend 
from cboe.cboe 
where not missing(vix);
quit;

proc sort data=vixcboe; by monthend descending date; run;
proc sort data=vixcboe(keep=vix monthend) nodupkey; by monthend; run;

data vixcboe;
set storage.earlyvix(where=('1jan1986'd<monthend<'1jan1990'd) keep=monthend vix)
vixcboe;
run;

proc sql;
create table vsr
as select a.*, intnx('month',dateff,0,'E') as monthend, a.rv/((b.vix/100)**2)-1 as vsret, 
(b.vix/100)**2 as vixsqr, (b.vix/100)**2/365*30 as vixm
from vsr a inner join vixcboe b
on intck('month',a.dateff,b.monthend)=0;
quit;


proc sql;
create table vixportpred
as select rankdate, retdate, port, exret, mktrf
from &portdata(where=(rankdate>"1jan1988"d)) ;
quit;

proc sql;
create table vixportpred
as select a.*, b.dvixsimple as dvix
from vixportpred a left join storage.vixeom b 
on intck('month',b.monthend,a.rankdate)=1;
quit;

proc sql;
create table vixportpred
as select a.*, b.strad1m
from vixportpred a left join storage.monthlystraddle b 
on a.retdate=b.monthend;
quit;

proc sql;
create table vixportpred
as select a.*, b.vsret
from vixportpred a left join vsr b 
on a.retdate=b.monthend;
quit;

data vixportpred; set vixportpred; if dvix>0 then signdvix=1; else signdvix=0; run;

proc sort data=vixportpred; by port signdvix; run;

proc reg data=vixportpred;
by port ;
model exret=mktrf/noint;
output out=vixportres r=portretres;
quit;
proc means data=vixportres noprint; by port signdvix; var portretres; output out=alphabysign mean=alpha; run;
proc sort data=alphabysign; by signdvix port; run;


proc sql;
create table vixportpred
as select a.*, b.exret as hiret, c.exret as loret
from vixportpred(where=(port="port5_1")) a left join vixportpred(where=(port="port5")) b 
on a.rankdate=b.rankdate
left join vixportpred(where=(port="port1")) c 
on a.rankdate=c.rankdate;
quit;


data vixfactorday1;
set storage.vixfactorday1;
monthend=intnx('month',futdate,0,'E');
run;

proc means data=vixfactorday1 noprint; by monthend; var dvix; output out=vixsd std=dvixsd; run;

proc sql;
create table charstore
as select a.rankdate, a.port1*b.dvixsd as port1, a.port5*b.dvixsd as port5, 
a.port5_1*b.dvixsd as port5_1
from storage.charstore a left join vixsd b 
on a.rankdate=b.monthend;
quit;

proc sql;
create table charstore
as select a.rankdate, a.port1*(1+b.rf) as port1, a.port5*(1+b.rf) as port5,
a.port5_1*(1+b.rf) as port5_1
from charstore a left join ff.factors_monthly(where=(date>='1jan1986'd)) b 
on intck('month',a.rankdate,b.date)=0;
quit;

proc sql;
create table vixportpred
as select a.*, b.port5 as hivixbeta, b.port1 as lovixbeta, b.port5_1 as hmlvixbeta
from vixportpred a left join charstore b 
on a.rankdate=b.rankdate;
quit;

proc sql;
create table  vixportpred
as select a.*, b.ra
from vixportpred a left join storage.ra_bex b 
on a.rankdate=b.monthend;
quit;

data rolldata;
set ff.factors_monthly;
where '1jan2023'd>date>'1jan1990'd;
monthend=intnx('month',date,0,'E');
format monthend yymmdd10.;
keep monthend;
run;

proc sql;
create table rolldata
as select a.*, b.rankdate, b.exret,  b.dvix, b.strad1m, b.vsret, b.hiret, b.loret, b.mktrf,
 b.hivixbeta, b.lovixbeta, b.hmlvixbeta, b.ra
from rolldata a left join vixportpred b 
on 0<intck('month',b.rankdate,a.monthend)<=&windown
order by a.monthend;
quit;


proc corr data=rolldata noprint out=vixunder; by monthend; var exret dvix; run;

proc means data=rolldata noprint; by monthend; 
var  exret strad1m vsret loret hiret hivixbeta lovixbeta hmlvixbeta ra; output out=rollmean 
mean=exret strad1m vsret loret hiret hivixbeta lovixbeta hmlvixbeta ra; run;

proc reg data=rolldata noprint outest=hmlreg;
by monthend;
model exret=mktrf;
run;
proc reg data=rolldata noprint outest=hireg;
by monthend;
model hiret=mktrf;
run;
proc reg data=rolldata noprint outest=loreg;
by monthend;
model loret=mktrf;
run;


proc sql;
create table rolldata2 
as select a.monthend, a.dvix as dvixsdwin,  b.ra,  b.strad1m, b.vsret, b.hivixbeta, b.lovixbeta, b.hmlvixbeta 
from vixunder(where=(_type_="STD"))  a left join rollmean b 
on a.monthend=b.monthend;
quit;
proc sql;
create table rolldata2 
as select a.*,b.intercept as exret, b.mktrf as hmlbeta
from rolldata2  a left join hmlreg b 
on a.monthend=b.monthend;
quit;
proc sql;
create table rolldata2 
as select a.*,b.intercept as hiret, b.mktrf as hibeta
from rolldata2  a left join hireg b 
on a.monthend=b.monthend;
quit;
proc sql;
create table rolldata2 
as select a.*,b.intercept as loret, b.mktrf as lobeta
from rolldata2  a left join loreg b 
on a.monthend=b.monthend;
quit;

%if &scalebyvar=1 %then %do;
data rolldata2 ;
set rolldata2 ;
hiret=hiret/hibeta/dvixsdwin/ra;
loret=loret/lobeta/dvixsdwin/ra;

hivixbeta=hivixbeta/hibeta/dvixsdwin/ra;
lovixbeta=lovixbeta/lobeta/dvixsdwin/ra;

exret=hiret-loret;
hmlvixbeta=hivixbeta-lovixbeta;

run;
%end;
%else %do;
data rolldata2;
set rolldata2;
hiret=hiret/hibeta;
loret=loret/lobeta;

hivixbeta=hivixbeta/hibeta;
lovixbeta=lovixbeta/lobeta;

exret=hiret-loret;
hmlvixbeta=hivixbeta-lovixbeta;
run;
%end;

proc sort data=rolldata2; by monthend; run;

proc means data=rolldata2(where=(monthend>'1jan1990'd)); 
 var hivixbeta lovixbeta hmlvixbeta;
 output out=zstat mean= hivixbetam lovixbetam hmlvixbetam 
 std= hivixbetasd lovixbetasd hmlvixbetasd; run;
 
 
data rolldata2;
set rolldata2;
if _n_=1 then set zstat(keep=hivixbetam lovixbetam hmlvixbetam 
                            hivixbetasd lovixbetasd hmlvixbetasd);
run; 

data rolldata2; set rolldata2; 
hmlvixbetaz=(hmlvixbeta-hmlvixbetam)/hmlvixbetasd;
hivixbetaz=(hivixbeta-hivixbetam)/hivixbetasd;
lovixbetaz=(lovixbeta-lovixbetam)/lovixbetasd;
run;



proc model data=rolldata2(where=(monthend>'1jan1990'd));    
  instruments hmlvixbetaz ;
   exret=b0+b1*hmlvixbetaz;   
   fit exret / gmm kernel=(bart,&nw,0);
   ods output ParameterEstimates=estimates1 ResidSummary=fit1;
run; 
data estimates1; set estimates1 fit1(in=a keep=adjrsq rename=(adjrsq=estimate)); if a then parameter="rsq"; run;
proc means data=rolldata2(where=(monthend>'1jan1990'd)) noprint; var hmlvixbeta; output out=tmp std=dvixstd; run;
data estimates1; set estimates1 tmp(in=a keep=dvixstd rename=(dvixstd=estimate)); if a then parameter="sd"; run;


proc model data=rolldata2(where=(monthend>'1jan1990'd));    
  instruments hivixbetaz ;
   hiret=b0+b1*hivixbetaz;   
   fit hiret / gmm kernel=(bart,&nw,0);
   ods output ParameterEstimates=estimates2 ResidSummary=fit2;
run; 
data estimates2; set estimates2 fit2(in=a keep=adjrsq rename=(adjrsq=estimate)); if a then parameter="rsq"; run;
proc means data=rolldata2(where=(monthend>'1jan1990'd)) noprint; var hivixbeta; output out=tmp std=dvixstd; run;
data estimates2; set estimates2 tmp(in=a keep=dvixstd rename=(dvixstd=estimate)); if a then parameter="sd"; run;

proc model data=rolldata2(where=(monthend>'1jan1990'd));    
  instruments lovixbetaz ;
   loret=b0+b1*lovixbetaz;   
   fit loret / gmm kernel=(bart,&nw,0);
   ods output ParameterEstimates=estimates3 ResidSummary=fit3;
run; 
data estimates3; set estimates3 fit3(in=a keep=adjrsq rename=(adjrsq=estimate)); if a then parameter="rsq"; run;
proc means data=rolldata2(where=(monthend>'1jan1990'd)) noprint; var lovixbeta; output out=tmp std=dvixstd; run;
data estimates3; set estimates3 tmp(in=a keep=dvixstd rename=(dvixstd=estimate)); if a then parameter="sd"; run;

data estimates;
set estimates1 estimates2 estimates3;
run;


proc model data=rolldata2(where=(monthend>'1jan1990'd));    
  instruments hmlvixbetaz;
   vsret=b0+b1*hmlvixbetaz;   
   fit vsret / gmm kernel=(bart,&nw,0);
   ods output ParameterEstimates=estimatesstrad ResidSummary=fitstrd;
run; 

data estimatesstrad; set estimatesstrad fitstrd(in=a keep=adjrsq rename=(adjrsq=estimate)); if a then parameter="rsq"; run;
proc means data=rolldata2(where=(monthend>'1jan1990'd)) noprint; var hmlvixbeta; output out=tmp std=dvixstd; run;
data estimatesstrad; set estimatesstrad tmp(in=a keep=dvixstd rename=(dvixstd=estimate)); if a then parameter="sd"; run;

data storage.roll&windown;
merge estimates(keep=parameter estimate tvalue) estimatesstrad(keep=estimate tvalue rename=(estimate=vsest tvalue=vst));
run;


******* Exclude crises *******;

proc model data=rolldata2(where=('1jan2008'd>monthend>'1jan1990'd or '1jan2020'd>monthend>'1jan2011'd));    
  instruments hmlvixbetaz ;
   exret=b0+b1*hmlvixbetaz;   
   fit exret / gmm kernel=(bart,&nw,0);
   ods output ParameterEstimates=estimates1 ResidSummary=fit1;
run; 
data estimates1; set estimates1 fit1(in=a keep=adjrsq rename=(adjrsq=estimate)); if a then parameter="rsq"; run;
proc means data=rolldata2(where=('1jan2008'd>monthend>'1jan1990'd or '1jan2020'd>monthend>'1jan2011'd)) noprint; var hmlvixbeta; output out=tmp std=dvixstd; run;
data estimates1; set estimates1 tmp(in=a keep=dvixstd rename=(dvixstd=estimate)); if a then parameter="sd"; run;


proc model data=rolldata2(where=('1jan2008'd>monthend>'1jan1990'd or '1jan2020'd>monthend>'1jan2011'd));    
  instruments hivixbetaz ;
   hiret=b0+b1*hivixbetaz;   
   fit hiret / gmm kernel=(bart,&nw,0);
   ods output ParameterEstimates=estimates2 ResidSummary=fit2;
run; 
data estimates2; set estimates2 fit2(in=a keep=adjrsq rename=(adjrsq=estimate)); if a then parameter="rsq"; run;
proc means data=rolldata2(where=('1jan2008'd>monthend>'1jan1990'd or '1jan2020'd>monthend>'1jan2011'd)) noprint; var hivixbeta; output out=tmp std=dvixstd; run;
data estimates2; set estimates2 tmp(in=a keep=dvixstd rename=(dvixstd=estimate)); if a then parameter="sd"; run;

proc model data=rolldata2(where=('1jan2008'd>monthend>'1jan1990'd or '1jan2020'd>monthend>'1jan2011'd));    
  instruments lovixbetaz ;
   loret=b0+b1*lovixbetaz;   
   fit loret / gmm kernel=(bart,&nw,0);
   ods output ParameterEstimates=estimates3 ResidSummary=fit3;
run; 
data estimates3; set estimates3 fit3(in=a keep=adjrsq rename=(adjrsq=estimate)); if a then parameter="rsq"; run;
proc means data=rolldata2(where=('1jan2008'd>monthend>'1jan1990'd or '1jan2020'd>monthend>'1jan2011'd)) noprint; var lovixbeta; output out=tmp std=dvixstd; run;
data estimates3; set estimates3 tmp(in=a keep=dvixstd rename=(dvixstd=estimate)); if a then parameter="sd"; run;

data estimates;
set estimates1 estimates2 estimates3;
run;


proc model data=rolldata2(where=('1jan2008'd>monthend>'1jan1990'd or '1jan2020'd>monthend>'1jan2011'd));    
  instruments hmlvixbetaz;
   vsret=b0+b1*hmlvixbetaz;   
   fit vsret / gmm kernel=(bart,&nw,0);
   ods output ParameterEstimates=estimatesstrad ResidSummary=fitstrd;
run; 

data estimatesstrad; set estimatesstrad fitstrd(in=a keep=adjrsq rename=(adjrsq=estimate)); if a then parameter="rsq"; run;
proc means data=rolldata2(where=('1jan2008'd>monthend>'1jan1990'd or '1jan2020'd>monthend>'1jan2011'd)) noprint; var hmlvixbeta; output out=tmp std=dvixstd; run;
data estimatesstrad; set estimatesstrad tmp(in=a keep=dvixstd rename=(dvixstd=estimate)); if a then parameter="sd"; run;


data storage.roll&windown.no08;
merge estimates(keep=parameter estimate tvalue) estimatesstrad(keep=estimate tvalue rename=(estimate=vsest tvalue=vst));
run;


%mend;


