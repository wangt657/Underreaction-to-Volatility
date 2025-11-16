%macro rollingwindow_ts_v3(portdata, windown=24, nw=36, dvixversion=1,scalebyvar=0, mktportdata=storage.mktportm1);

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
as select a.rankdate, a.retdate, a.port, a.exret, a.mktrf
from &portdata(where=(rankdate>"1jan1988"d)) a ;
quit;

proc sql;
create table mktregdatam
as select intnx('month',dateff,0,'E') format yymmdd10. as monthend, b.rankdate, b.port, b.exret, b.mktrf
from ff.factors_monthly(where=(dateff>"1jan1988"d) keep=dateff) a left join 
&mktportdata b 
on b.rankdate<a.dateff
order by a.dateff, b.port;
quit;

proc reg data=mktregdatam noprint edf outest=rollingbetam;
by monthend port;
model exret=mktrf;
run;

proc sql;
create table mktportpred
as select a.rankdate, a.retdate, a.port, b._edf_, a.exret-a.mktrf*b.mktrf as exret, b.mktrf as portbeta
from &mktportdata(where=(rankdate>"1jan1988"d)) a left join rollingbetam b 
on a.rankdate=b.monthend
and a.port=b.port;
quit;


proc sql;
create table vixportpred
as select a.*, b.rvsurp as rvsurp 
from vixportpred a left join storage.rvpred b 
on intck('month',b.monthend,a.rankdate)=1;
quit;

proc sql;
create table vixportpred
as select a.*, b.evrp
from vixportpred a left join storage.vrp b 
on b.monthend=a.rankdate;
quit;

proc sql;
create table vixeom
as select a.*, b.mktrf
from storage.vixeom a left join ff.factors_monthly(where=(dateff>'1jan1985'd)) b 
on intck('month',a.monthend,b.dateff)=1;
quit;

proc reg data=vixeom;
model dvixrt=mktrf;
output out=vixeomres r=dvixres;
quit;

%if &dvixversion=1 %then %do;
proc sql;
create table vixportpred
as select a.*, b.dvix as dvix 
from vixportpred a left join storage.vixeom b 
on intck('month',b.monthend,a.rankdate)=1;
quit;
%end;
%else %if &dvixversion=2 %then %do;
proc sql;
create table vixportpred
as select a.*, b.dvixres as dvix 
from vixportpred a left join vixeomres b 
on intck('month',b.monthend,a.rankdate)=1;
quit;
%end;
%else %do;
proc sql;
create table vixportpred
as select a.*, b.dvixsimple as dvix , b.dvixsimplert as dvixrt
from vixportpred a left join storage.vixeom b 
on intck('month',b.monthend,a.rankdate)=1;
quit;
%end;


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
proc corr data=vixportpred out=allcorr; by port; var dvix exret; run;
data allcorr; set allcorr ; where _name_="exret"; keep port dvix; run;

proc means data=vixportpred noprint; by port signdvix; var exret; output out=vixportbysign mean=exret; run;
proc sort data=vixportbysign; by signdvix port; run;

data rollunder;
set ff.factors_monthly;
where '1jan2021'd>date>'1jan1990'd;
monthend=intnx('month',date,0,'E');
format monthend yymmdd10.;
keep monthend;
run;

proc sql;
create table vixportpred
as select a.*, b.exret as hiret, c.exret as loret
from vixportpred(where=(port="port5_1")) a left join vixportpred(where=(port="port5")) b 
on a.rankdate=b.rankdate
left join vixportpred(where=(port="port1")) c 
on a.rankdate=c.rankdate;
quit;

proc sql;
create table mktportpred
as select a.*, b.exret as hiret, b.portbeta as hibeta, c.exret as loret, c.portbeta as lobeta
from mktportpred(where=(port="port5_1")) a left join mktportpred(where=(port="port5")) b 
on a.rankdate=b.rankdate
left join mktportpred(where=(port="port1")) c 
on a.rankdate=c.rankdate;
quit;

proc sql;
create table vixportpred
as select a.*, b.exret as hmlmbetret, b.portbeta as hmlmbeta, b.hiret as himbetret, b.loret as lombetret
from vixportpred a left join mktportpred b 
on a.rankdate=b.rankdate;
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

proc sql;
create table rollunder
as select a.*, b.rankdate, b.exret, b.rvsurp, b.dvix, b.evrp, b.strad1m, b.vsret, b.hiret, b.loret, b.mktrf,
 b.hivixbeta, b.lovixbeta, b.hmlvixbeta, b.hmlmbetret, b.himbetret, b.lombetret, b.hmlmbeta, b.ra
from rollunder a left join vixportpred b 
on 0<intck('month',b.rankdate,a.monthend)<=&windown
order by a.monthend;
quit;

proc corr data=rollunder noprint out=rvunder; by monthend; var exret rvsurp; run;
proc corr data=rollunder noprint out=vixunder; by monthend; var exret dvix; run;
proc corr data=rollunder noprint out=vixhiunder; by monthend; var hiret dvix; run;
proc corr data=rollunder noprint out=vixlounder; by monthend; var loret dvix; run;
proc corr data=rollunder(where=(strad1m^=. and dvix^=.)) noprint out=stradunder; by monthend; var strad1m dvix; run;
proc corr data=rollunder(where=(vsret^=. and dvix^=.)) noprint out=vsunder; by monthend; var vsret dvix; run;
proc means data=rollunder noprint; by monthend; var evrp exret strad1m vsret loret hiret hivixbeta lovixbeta hmlvixbeta hmlmbetret hmlmbeta ra; output out=rollvrp 
mean=evrp exret strad1m vsret loret hiret hivixbeta lovixbeta hmlvixbeta hmlmbetret hmlmbeta ra; run;

proc reg data=rollunder noprint outest=hmlreg;
by monthend;
model exret=mktrf;
run;
proc reg data=rollunder noprint outest=hireg;
by monthend;
model hiret=mktrf;
run;
proc reg data=rollunder noprint outest=loreg;
by monthend;
model loret=mktrf;
run;

proc sql;
create table rollunder2
as select a.monthend, a.rvsurp, b.rvsurp as n
from rvunder(where=(_type_="CORR" and _name_="exret")) a 
left join rvunder(where=(_type_="N")) b 
on a.monthend=b.monthend;
quit;

proc sql;
create table rollunder2
as select a.*, b.dvix
from rollunder2 a 
left join vixunder(where=(_type_="CORR" and _name_="exret")) b 
on a.monthend=b.monthend;
quit;

proc sql;
create table rollunder2
as select a.*, b.dvix as vixn
from rollunder2 a 
left join vixunder(where=(_type_="N")) b 
on a.monthend=b.monthend;
quit;

proc sql;
create table rollunder2
as select a.*, b.strad1m as strad1mcorr
from rollunder2 a 
left join stradunder(where=(_type_="CORR" and _name_="dvix")) b 
on a.monthend=b.monthend;
quit;

proc sql;
create table rollunder2
as select a.*, b.vsret as vsretcorr
from rollunder2 a 
left join vsunder(where=(_type_="CORR" and _name_="dvix")) b 
on a.monthend=b.monthend;
quit;

proc sql;
create table rollunder2
as select a.*, b.loret as locorr
from rollunder2 a 
left join vixlounder(where=(_type_="CORR" and _name_="dvix")) b 
on a.monthend=b.monthend;
quit;

proc sql;
create table rollunder2
as select a.*, b.hiret as hicorr
from rollunder2 a 
left join vixhiunder(where=(_type_="CORR" and _name_="dvix")) b 
on a.monthend=b.monthend;
quit;

proc sql;
create table rollunder2
as select a.*, b.exret*a.dvix as dvixcov
from rollunder2 a 
left join vixunder(where=(_type_="STD")) b 
on a.monthend=b.monthend;
quit;

proc sql;
create table rollunder2
as select a.*, b.loret*a.locorr as locov
from rollunder2 a 
left join vixlounder(where=(_type_="STD")) b 
on a.monthend=b.monthend;
quit;

proc sql;
create table rollunder2
as select a.*, b.hiret*a.hicorr as hicov, b.dvix as dvixsdwin
from rollunder2 a 
left join vixhiunder(where=(_type_="STD")) b 
on a.monthend=b.monthend;
quit;


proc sql;
create table rollunder2 
as select a.*,  b.ra, b.evrp, b.strad1m, b.vsret, b.hivixbeta, b.lovixbeta, b.hmlvixbeta, b.hmlmbetret, b.hmlmbeta
from rollunder2 a left join rollvrp b 
on a.monthend=b.monthend;
quit;
proc sql;
create table rollunder2
as select a.*,b.intercept as exret, b.mktrf as hmlbeta
from rollunder2 a left join hmlreg b 
on a.monthend=b.monthend;
quit;
proc sql;
create table rollunder2
as select a.*,b.intercept as hiret, b.mktrf as hibeta
from rollunder2 a left join hireg b 
on a.monthend=b.monthend;
quit;
proc sql;
create table rollunder2
as select a.*,b.intercept as loret, b.mktrf as lobeta
from rollunder2 a left join loreg b 
on a.monthend=b.monthend;
quit;

%if &scalebyvar=1 %then %do;
data rollunder2;
set rollunder2;
hiret=hiret/hibeta/dvixsdwin/ra;
loret=loret/lobeta/dvixsdwin/ra;
hicov=hicov/hibeta/dvixsdwin/ra;
locov=locov/lobeta/dvixsdwin/ra;
hivixbeta=hivixbeta/hibeta/dvixsdwin/ra;
lovixbeta=lovixbeta/lobeta/dvixsdwin/ra;
exret=hiret-loret;
hmlvixbeta=hivixbeta-lovixbeta;
dvixcov=hicov-locov;
run;
%end;
%else %do;
data rollunder2;
set rollunder2;
hiret=hiret/hibeta;
loret=loret/lobeta;
hicov=hicov/hibeta;
locov=locov/lobeta;
hivixbeta=hivixbeta/hibeta;
lovixbeta=lovixbeta/lobeta;
exret=hiret-loret;
hmlvixbeta=hivixbeta-lovixbeta;
dvixcov=hicov-locov;
run;
%end;

data rollunder2; set rollunder2; monthendmid=intnx('month',monthend,-&windown./2,'E'); run;
proc sort data=rollunder2; by monthend; run;

ods graphics / noborder;
ODS PDF FILE ="&workpath/Figures/rolling.pdf";
proc sgplot data=rollunder2(where=(monthend>'1jan1990'd)) NOWALL; 
series x=monthendmid y=exret/ LEGENDLABEL = 'Return' lineattrs=(thickness=2   pattern=shortdash);
series x=monthendmid y=dvixcov/ LEGENDLABEL = 'Underreaction'  lineattrs=(thickness=2    );
xaxis display=(nolabel) values=('1jan1987'd to '31dec2020'd by year) valuesformat=year4.;
yaxis display=(nolabel);
run;
ODS PDF CLOSE; 

proc corr data=rollunder2(where=(monthend>'1jan1990'd)) out=roll_corr; var dvix exret; run;


proc means data=rollunder2(where=(monthend>'1jan1990'd)); var dvixcov hicov locov hivixbeta lovixbeta hmlvixbeta;
 output out=zstat mean=dvixcovm hicovm locovm hivixbetam lovixbetam hmlvixbetam 
 std=dvixcovsd hicovsd locovsd hivixbetasd lovixbetasd hmlvixbetasd; run;
 
data rollunder2;
set rollunder2;
if _n_=1 then set zstat(keep=dvixcovm hicovm locovm hivixbetam lovixbetam hmlvixbetam 
 dvixcovsd hicovsd locovsd hivixbetasd lovixbetasd hmlvixbetasd);
run; 

data rollunder2; set rollunder2; 

dvixcovz=(dvixcov-dvixcovm)/dvixcovsd;
hicovz=(hicov-hicovm)/hicovsd;
locovz=(locov-locovm)/locovsd;

hmlvixbetaz=(hmlvixbeta-hmlvixbetam)/hmlvixbetasd;
hivixbetaz=(hivixbeta-hivixbetam)/hivixbetasd;
lovixbetaz=(lovixbeta-lovixbetam)/lovixbetasd;

run;


proc model data=rollunder2(where=(monthend>'1jan1990'd));    
  instruments dvixcovz ;
   exret=b0+b1*dvixcovz;   
   fit exret / gmm kernel=(bart,&nw,0);
   ods output ParameterEstimates=estimates1 ResidSummary=fit1;
run; 
data estimates1; set estimates1 fit1(in=a keep=adjrsq rename=(adjrsq=estimate)); if a then parameter="rsq"; run;
proc means data=rollunder2(where=(monthend>'1jan1990'd)) noprint; var dvixcov; output out=tmp std=dvixstd; run;
data estimates1; set estimates1 tmp(in=a keep=dvixstd rename=(dvixstd=estimate)); if a then parameter="sd"; run;


proc model data=rollunder2(where=(monthend>'1jan1990'd));    
  instruments hicovz ;
   hiret=b0+b1*hicovz;   
   fit hiret / gmm kernel=(bart,&nw,0);
   ods output ParameterEstimates=estimates2 ResidSummary=fit2;
run; 
data estimates2; set estimates2 fit2(in=a keep=adjrsq rename=(adjrsq=estimate)); if a then parameter="rsq"; run;
proc means data=rollunder2(where=(monthend>'1jan1990'd)) noprint; var hicov; output out=tmp std=dvixstd; run;
data estimates2; set estimates2 tmp(in=a keep=dvixstd rename=(dvixstd=estimate)); if a then parameter="sd"; run;


proc model data=rollunder2(where=(monthend>'1jan1990'd));    
  instruments locovz ;
   loret=b0+b1*locovz;   
   fit loret / gmm kernel=(bart,&nw,0);
   ods output ParameterEstimates=estimates3 ResidSummary=fit3;
run; 
data estimates3; set estimates3 fit3(in=a keep=adjrsq rename=(adjrsq=estimate)); if a then parameter="rsq"; run;
proc means data=rollunder2(where=(monthend>'1jan1990'd)) noprint; var locov; output out=tmp std=dvixstd; run;
data estimates3; set estimates3 tmp(in=a keep=dvixstd rename=(dvixstd=estimate)); if a then parameter="sd"; run;


proc model data=rollunder2(where=(monthend>'1jan1990'd));    
  instruments hmlvixbetaz ;
   exret=b0+b1*hmlvixbetaz;   
   fit exret / gmm kernel=(bart,&nw,0);
   ods output ParameterEstimates=estimates4 ResidSummary=fit4;
run; 
data estimates4; set estimates4 fit4(in=a keep=adjrsq rename=(adjrsq=estimate)); if a then parameter="rsq"; run;
proc means data=rollunder2(where=(monthend>'1jan1990'd)) noprint; var hmlvixbeta; output out=tmp std=dvixstd; run;
data estimates4; set estimates4 tmp(in=a keep=dvixstd rename=(dvixstd=estimate)); if a then parameter="sd"; run;


proc model data=rollunder2(where=(monthend>'1jan1990'd));    
  instruments hivixbetaz ;
   hiret=b0+b1*hivixbetaz;   
   fit hiret / gmm kernel=(bart,&nw,0);
   ods output ParameterEstimates=estimates5 ResidSummary=fit5;
run; 
data estimates5; set estimates5 fit5(in=a keep=adjrsq rename=(adjrsq=estimate)); if a then parameter="rsq"; run;
proc means data=rollunder2(where=(monthend>'1jan1990'd)) noprint; var hivixbeta; output out=tmp std=dvixstd; run;
data estimates5; set estimates5 tmp(in=a keep=dvixstd rename=(dvixstd=estimate)); if a then parameter="sd"; run;

proc model data=rollunder2(where=(monthend>'1jan1990'd));    
  instruments lovixbetaz ;
   loret=b0+b1*lovixbetaz;   
   fit loret / gmm kernel=(bart,&nw,0);
   ods output ParameterEstimates=estimates6 ResidSummary=fit6;
run; 
data estimates6; set estimates6 fit6(in=a keep=adjrsq rename=(adjrsq=estimate)); if a then parameter="rsq"; run;
proc means data=rollunder2(where=(monthend>'1jan1990'd)) noprint; var lovixbeta; output out=tmp std=dvixstd; run;
data estimates6; set estimates6 tmp(in=a keep=dvixstd rename=(dvixstd=estimate)); if a then parameter="sd"; run;

proc model data=rollunder2(where=(monthend>'1jan1990'd));    
  instruments hicovz ;
   hmlmbetret=b0+b1*hicovz;   
   fit hmlmbetret / gmm kernel=(bart,&nw,0);
   ods output ParameterEstimates=estimates7 ResidSummary=fit7;
run; 
data estimates7; set estimates7 fit7(in=a keep=adjrsq rename=(adjrsq=estimate)); if a then parameter="rsq"; run;
proc means data=rollunder2(where=(monthend>'1jan1990'd)) noprint; var hicov; output out=tmp std=dvixstd; run;
data estimates7; set estimates7 tmp(in=a keep=dvixstd rename=(dvixstd=estimate)); if a then parameter="sd"; run;

data estimates;
set estimates1 estimates2 estimates3 estimates4 estimates5 estimates6 estimates7;
run;


proc model data=rollunder2(where=(monthend>'1jan1990'd));    
  instruments dvixcovz ;
   vsret=b0+b1*dvixcovz;   
   fit vsret/ gmm kernel=(bart,&nw,0);
   ods output ParameterEstimates=estimatesstrad1 ResidSummary=fitstrd1;
run; 

data estimatesstrad1; set estimatesstrad1 fitstrd1(in=a keep=adjrsq rename=(adjrsq=estimate)); if a then parameter="rsq"; run;
proc means data=rollunder2(where=(monthend>'1jan1990'd)) noprint; var dvixcov; output out=tmp std=dvixstd; run;
data estimatesstrad1; set estimatesstrad1 tmp(in=a keep=dvixstd rename=(dvixstd=estimate)); if a then parameter="sd"; run;


proc model data=rollunder2(where=(monthend>'1jan1990'd));    
  instruments hmlvixbetaz;
   vsret=b0+b1*hmlvixbetaz;   
   fit vsret / gmm kernel=(bart,&nw,0);
   ods output ParameterEstimates=estimatesstrad2 ResidSummary=fitstrd2;
run; 

data estimatesstrad2; set estimatesstrad2 fitstrd2(in=a keep=adjrsq rename=(adjrsq=estimate)); if a then parameter="rsq"; run;
proc means data=rollunder2(where=(monthend>'1jan1990'd)) noprint; var hmlvixbeta; output out=tmp std=dvixstd; run;
data estimatesstrad2; set estimatesstrad2 tmp(in=a keep=dvixstd rename=(dvixstd=estimate)); if a then parameter="sd"; run;


data estimatesstrad;
set estimatesstrad1 estimatesstrad2;
run;

data storage.roll&windown;
merge estimates(keep=parameter estimate tvalue) estimatesstrad(keep=estimate tvalue rename=(estimate=vsest tvalue=vst));
run;

******* Exclude crises *******;

proc model data=rollunder2(where=('1jan2008'd>monthend>'1jan1990'd or '1jan2020'd>monthend>'1jan2011'd));    
  instruments dvixcovz ;
   exret=b0+b1*dvixcovz;   
   fit exret / gmm kernel=(bart,&nw,0);
   ods output ParameterEstimates=estimates1 ResidSummary=fit1;
run; 

data estimates1; set estimates1 fit1(in=a keep=adjrsq rename=(adjrsq=estimate)); if a then parameter="rsq"; run;
proc means data=rollunder2(where=(monthend>'1jan1990'd)) noprint; var dvixcov; output out=tmp std=dvixstd; run;
data estimates1; set estimates1 tmp(in=a keep=dvixstd rename=(dvixstd=estimate)); if a then parameter="sd"; run;


proc model data=rollunder2(where=('1jan2008'd>monthend>'1jan1990'd or '1jan2020'd>monthend>'1jan2011'd));    
  instruments hicovz ;
   hiret=b0+b1*hicovz;   
   fit hiret / gmm kernel=(bart,&nw,0);
   ods output ParameterEstimates=estimates2 ResidSummary=fit2;
run; 
data estimates2; set estimates2 fit2(in=a keep=adjrsq rename=(adjrsq=estimate)); if a then parameter="rsq"; run;
proc means data=rollunder2(where=(monthend>'1jan1990'd)) noprint; var hicov; output out=tmp std=dvixstd; run;
data estimates2; set estimates2 tmp(in=a keep=dvixstd rename=(dvixstd=estimate)); if a then parameter="sd"; run;


proc model data=rollunder2(where=('1jan2008'd>monthend>'1jan1990'd or '1jan2020'd>monthend>'1jan2011'd));    
  instruments locovz ;
   loret=b0+b1*locovz;   
   fit loret / gmm kernel=(bart,&nw,0);
   ods output ParameterEstimates=estimates3 ResidSummary=fit3;
run; 
data estimates3; set estimates3 fit3(in=a keep=adjrsq rename=(adjrsq=estimate)); if a then parameter="rsq"; run;
proc means data=rollunder2(where=(monthend>'1jan1990'd)) noprint; var locov; output out=tmp std=dvixstd; run;
data estimates3; set estimates3 tmp(in=a keep=dvixstd rename=(dvixstd=estimate)); if a then parameter="sd"; run;

proc model data=rollunder2(where=('1jan2008'd>monthend>'1jan1990'd or '1jan2020'd>monthend>'1jan2011'd));    
  instruments hmlvixbetaz ;
   exret=b0+b1*hmlvixbetaz;   
   fit exret / gmm kernel=(bart,&nw,0);
   ods output ParameterEstimates=estimates4 ResidSummary=fit4;
run; 
data estimates4; set estimates4 fit4(in=a keep=adjrsq rename=(adjrsq=estimate)); if a then parameter="rsq"; run;
proc means data=rollunder2(where=(monthend>'1jan1990'd)) noprint; var hmlvixbeta; output out=tmp std=dvixstd; run;
data estimates4; set estimates4 tmp(in=a keep=dvixstd rename=(dvixstd=estimate)); if a then parameter="sd"; run;

proc model data=rollunder2(where=('1jan2008'd>monthend>'1jan1990'd or '1jan2020'd>monthend>'1jan2011'd));    
  instruments hivixbetaz ;
   hiret=b0+b1*hivixbetaz;   
   fit hiret / gmm kernel=(bart,&nw,0);
   ods output ParameterEstimates=estimates5 ResidSummary=fit5;
run; 
data estimates5; set estimates5 fit5(in=a keep=adjrsq rename=(adjrsq=estimate)); if a then parameter="rsq"; run;
proc means data=rollunder2(where=(monthend>'1jan1990'd)) noprint; var hivixbeta; output out=tmp std=dvixstd; run;
data estimates5; set estimates5 tmp(in=a keep=dvixstd rename=(dvixstd=estimate)); if a then parameter="sd"; run;

proc model data=rollunder2(where=('1jan2008'd>monthend>'1jan1990'd or '1jan2020'd>monthend>'1jan2011'd));    
  instruments lovixbetaz ;
   loret=b0+b1*lovixbetaz;   
   fit loret / gmm kernel=(bart,&nw,0);
   ods output ParameterEstimates=estimates6 ResidSummary=fit6;
run; 
data estimates6; set estimates6 fit6(in=a keep=adjrsq rename=(adjrsq=estimate)); if a then parameter="rsq"; run;
proc means data=rollunder2(where=(monthend>'1jan1990'd)) noprint; var lovixbeta; output out=tmp std=dvixstd; run;
data estimates6; set estimates6 tmp(in=a keep=dvixstd rename=(dvixstd=estimate)); if a then parameter="sd"; run;


data estimates;
set estimates1 estimates2 estimates3 estimates4 estimates5 estimates6 ;
run;



proc model data=rollunder2(where=('1jan2008'd>monthend>'1jan1990'd or '1jan2020'd>monthend>'1jan2011'd));    
  instruments dvixcovz ;
   vsret=b0+b1*dvixcovz;   
   fit vsret/ gmm kernel=(bart,&nw,0);
   ods output ParameterEstimates=estimatesstrad1 ResidSummary=fitstrd1;
run; 
data estimatesstrad1; set estimatesstrad1 fitstrd1(in=a keep=adjrsq rename=(adjrsq=estimate)); if a then parameter="rsq"; run;
proc means data=rollunder2(where=(monthend>'1jan1990'd)) noprint; var dvixcov; output out=tmp std=dvixstd; run;
data estimatesstrad1; set estimatesstrad1 tmp(in=a keep=dvixstd rename=(dvixstd=estimate)); if a then parameter="sd"; run;


proc model data=rollunder2(where=('1jan2008'd>monthend>'1jan1990'd or '1jan2020'd>monthend>'1jan2011'd));    
  instruments hmlvixbetaz;
   vsret=b0+b1*hmlvixbetaz;   
   fit vsret / gmm kernel=(bart,&nw,0);
   ods output ParameterEstimates=estimatesstrad2 ResidSummary=fitstrd2;
run; 
data estimatesstrad2; set estimatesstrad2 fitstrd2(in=a keep=adjrsq rename=(adjrsq=estimate)); if a then parameter="rsq"; run;
proc means data=rollunder2(where=(monthend>'1jan1990'd)) noprint; var hmlvixbeta; output out=tmp std=dvixstd; run;
data estimatesstrad2; set estimatesstrad2 tmp(in=a keep=dvixstd rename=(dvixstd=estimate)); if a then parameter="sd"; run;


data estimatesstrad;
set estimatesstrad1 estimatesstrad2;
run;

data storage.roll&windown.no08;
merge estimates(keep=parameter estimate tvalue) estimatesstrad(keep=estimate tvalue rename=(estimate=vsest tvalue=vst));
run;


%mend;


