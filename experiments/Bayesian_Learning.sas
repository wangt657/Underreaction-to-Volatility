       libname storage '/scratch/ou/wangtong';
       libname mydata '/home/ou/wangt657/data';

       %global workpath g_beginyear g_endyear;
       %let workpath=/home/ou/wangt657/Underreaction to volatility;
          
       %let g_beginyear=1986;
       %let g_endyear=2023;
       
       %include "&workpath/macros/readdata.sas";
       %include "&workpath/macros/vixfactor.sas";
       
       %include "&workpath/macros/welchbeta.sas";
       %include "&workpath/macros/vixbeta_allstock.sas";
       %include "&workpath/macros/fvixbeta.sas";
       %include "&workpath/macros/fundamentals_annual.sas";
       
       %include "&workpath/experiments/portrettable_test.sas";
       %include "&workpath/experiments/portreturn_test.sas";
       
       %include "&workpath/macros/portrettable_factorzoo.sas";
       %include "&workpath/macros/portreturn_factorzoo.sas";
       
       %include "&workpath/macros/portrettable_factorzoo_nyse.sas";
       %include "&workpath/macros/portreturn_factorzoo_nyse.sas";
       
       %include "&workpath/experiments/portchar_test.sas";
       %include "&workpath/macros/ffmebe.sas";
       %include "&workpath/macros/postform_portbeta_v2.sas";
       %include "&workpath/macros/fvix.sas";
       %include "&workpath/macros/stockreturns.sas";
       %include "&workpath/experiments/stockreturns_test.sas";
       
       %include "&workpath/macros/asymmetricvixbeta_ts_v2.sas";
       
       %include "&workpath/macros/readfactors.sas";
       %include "/home/ou/wangt657/mymacros/regression.sas";
 
       %include "&workpath/macros/oibregressions.sas";
       %include "&workpath/macros/event_windows.sas";
       %include '/home/ou/wangt657/mymacros/suefinal.sas';
       %include "&workpath/macros/realoptionports.sas";
       %include "&workpath/macros/portfolio_indepsorts.sas";
       %include "&workpath/macros/priceofriskdata.sas";
       %include "&workpath/macros/vixportsubperiod_v2.sas";
      
       %include "&workpath/macros/expfridays.sas";
       %include "&workpath/macros/spxstraddlereturn.sas";
       %include "&workpath/macros/dvixmonthly.sas";
       %include "&workpath/macros/anomalybyvix.sas";
       %include "&workpath/macros/ff5_nyse.sas";
       %include "&workpath/macros/hxz_nyse.sas";
       %include "&workpath/experiments/Vixbeta_Decompose.sas";
       %include "&workpath/experiments/LTV_beta.sas";
       
      %let repfilter= shrcd in (10 11) and  compme>me20 and filterprc>1; 
      %let repdsffilter= shrcd in (10 11);      
      %let g_suffix=robust;
  
        
      %postform_portbeta(Day,vixholdbeta,keepport=1,betadata=vixbetaallstk, portname=vixportd,START=1jan&g_beginyear,
      END=31dec&g_endyear, filters=&repfilter, dsffilters=&repdsffilter); 
  
%portrettable(vixbeta, vixbetaallstk, storage.vixout, ng=5, keepportret=1, portretname=vixportm, 
   begindate="1jan1986"d,enddate="30Nov2023"d, nw=13, datafilter=shrcd in (10 11) and  compme>me20 and filterprc>1,  
   betalist=beme logme, longterm=6, charnw=13,charvw=0, charwtvar=meone, shortversion=0, 
   vintage=2022,fvbsuffix=full,nwkernel=qs,msfretname=msfret,formfvixbeta=0,doublesort=0,nds=5,dsvar=vixbetaneg);
    

data cboe; set cboe.cboe; monthend=intnx('month',date,0,'E'); run;
proc sort data=cboe nodupkey; by date; run;
proc sort data=cboe; by monthend descending date; run;
proc sort data=cboe nodupkey out=cboem; by monthend; run; 
data cboem; set cboem; 
dvix=vix-lag(vix); lagvix=lag(vix); 
dvxo=vxo-lag(vxo); lagvxo=lag(vxo);
if missing(dvix) then dvix=dvxo;
if missing(lagvix) then lagvix=lagvxo;
run;

proc reg data=cboem;
model dvix=lagvix;
output out=tmp residual=r;
run; 

proc sql;
create table tmp
as select a.*, b.mktrf
from tmp a left join ff.factors_monthly b 
on intck('month',a.monthend,b.date)=0;
quit;

proc sql;
create table vixport
as select a.retdate, a.exret, b.mktrf, b.r, b.dvix
from storage.vixportm1(where=(port="port5_1")) a left join tmp b 
on intck('month',a.retdate,b.monthend)=0;
quit;


proc model data=vixport;*(where=(retdate<'1jan2001'd));
   instruments mktrf r;
   exret=b0+b1*mktrf+b2*r;
   fit exret/ gmm kernel=qs vardef=n;
   ods output ParameterEstimates=estimates  ResidSummary=fitout;
run;

proc model data=storage.vixportd(where=(port="port5_1" and date<'1jan2001'd));*(where=(retdate<'1jan2001'd));
   instruments mktrf dvix;
   ret=b0+b1*mktrf+b2*dvix;
   fit ret/ gmm kernel=qs vardef=n;
   ods output ParameterEstimates=estimates  ResidSummary=fitout;
run;


/************** Daily ******************/


proc sql;
create table vixportd
as select a.*, (b.stradret-a.rf)*100 as stradret
from storage.vixportd(where=(port="port5_1")) a left join STORAGE.DAILYSTRADDLE b 
on a.futdate=b.date;
quit;

proc sql;
create table vixportd
as select a.*,  b.hml, b.smb, b.umd, b.rmw, b.cma, b.mktrf as mkt2
from vixportd a left join ff.fivefactors_daily b 
on a.futdate=b.date;
quit;


proc reg data=vixportd(where=(date>'1jan1996'd and stradret^=.)) outest=stockpara noprint;
model ret=mktrf;
output out=retres residual=retres;
run;
proc reg data=vixportd(where=(date>'1jan1996'd and stradret^=.)) outest=spxpara noprint;
model stradret=mktrf;
output out=stradretres residual=stradretres;
run;
proc reg data=vixportd(where=(date>'1jan1996'd and stradret^=.)) noprint;
model dvix=mktrf;
output out=dvixres residual=dvixres;
run;

data allres;
merge retres(keep=futdate retres) stradretres(keep=futdate stradretres) dvixres(keep=futdate dvixres);
by futdate;
run;

data allres; 
set allres;
if _n_=1 then set stockpara(keep=intercept);
retres=retres+intercept;
drop intercept;
run;
data allres; 
set allres;
if _n_=1 then set spxpara(keep=intercept);
stradretres=stradretres+intercept;
drop intercept;
run;

proc sql;
create table allres
as select a.*,b.rf, (a.stradretres)*.0212 as stradresscaled
from allres a left join vixportd b 
on a.futdate=b.futdate;
quit;

/*
proc model data=allres;
   instruments dvixres;
   retres=b0+b1*dvixres;
   fit retres/ gmm kernel=qs vardef=n;
   ods output ParameterEstimates=estimates  ResidSummary=fitout;
run;

proc model data=allres;
   instruments dvixres;
   stradretscaled=b0+b1*dvixres;
   fit stradretscaled/ gmm kernel=qs vardef=n;
   ods output ParameterEstimates=estimates  ResidSummary=fitout;
run;
 */
 
proc export data=allres(keep=futdate retres stradresscaled dvixres) 
outfile="&workpath/Python/Output/Bayesian_data_1factor.csv" dbms=csv replace; run;



proc reg data=vixportd(where=(date>'1jan1996'd and stradret^=.)) outest=stockpara noprint;
model ret=mktrf hml smb umd;
output out=retres residual=retres;
run;
proc reg data=vixportd(where=(date>'1jan1996'd and stradret^=.)) outest=spxpara noprint;
model stradret=mktrf hml smb umd;
output out=stradretres residual=stradretres;
run;
proc reg data=vixportd(where=(date>'1jan1996'd and stradret^=.)) noprint;
model dvix=mktrf hml smb umd;
output out=dvixres residual=dvixres;
run;

data allres;
merge retres(keep=futdate retres ret mktrf hml smb umd) stradretres(keep=futdate stradretres stradret)
 dvixres(keep=futdate dvixres dvix);
by futdate;
run;

data allres; 
set allres;
if _n_=1 then set stockpara(keep=intercept);
retres=retres+intercept;
drop intercept;
run;
data allres; 
set allres;
if _n_=1 then set spxpara(keep=intercept);
stradretres=stradretres+intercept;
drop intercept;
run;

proc sql;
create table allres
as select a.*,b.rf, (a.stradretres)*.0212 as stradresscaled, a.stradret*0.0212 as stradretscaled
from allres a left join vixportd b 
on a.futdate=b.futdate;
quit;


proc export data=allres(keep=futdate retres stradretscaled stradresscaled dvixres dvix ret mktrf smb hml umd) 
outfile="&workpath/Python/Output/Bayesian_data_multifactor.csv" dbms=csv replace; run;










