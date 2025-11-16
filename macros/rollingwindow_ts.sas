%macro rollingwindow_ts(portdata, windown=24, nw=36, dvixversion=1);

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
set 
storage.earlyvix(where=('1jan1986'd<monthend<'1jan1990'd) keep=monthend vix)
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
as select a.*, b.rvsurp as rvsurp 
from &portdata a left join storage.rvpred b 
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
as select a.*, b.dvixrt as dvix 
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
as select a.*, b.dvixsimple as dvix 
from vixportpred a left join storage.vixeom b 
on intck('month',b.monthend,a.rankdate)=1;
quit;
%end;

proc sql;
create table vixportpred
as select a.*, b.dvixrt as dvixcontemp 
from vixportpred a left join storage.vixeom b 
on intck('month',b.monthend,a.rankdate)=0;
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

proc sort data=vixportpred; by port; run;
proc corr data=vixportpred out=allcorr; by port; var dvix exret; run;
data allcorr; set allcorr ; where _name_="exret"; keep port dvix; run;

proc corr data=vixportpred out=allcorrcont; by port; var dvixcontemp exret; run;
data allcorrcont; set allcorrcont ; where _name_="exret"; keep port dvixcontemp; run;



data rollunder;
set ff.factors_monthly;
where '1jan2021'd>date>'1jan1986'd;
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
create table rollunder
as select a.*, b.rankdate, b.exret, b.rvsurp, b.dvix, b.evrp, b.strad1m, b.vsret, b.hiret, b.loret
from rollunder a left join vixportpred(where=(port="port5_1")) b 
on 0<intck('month',b.rankdate,a.monthend)<=&windown
order by a.monthend;
quit;


proc corr data=rollunder noprint out=rvunder; by monthend; var exret rvsurp; run;
proc corr data=rollunder noprint out=vixunder; by monthend; var exret dvix; run;
proc corr data=rollunder noprint out=vixhiunder; by monthend; var hiret dvix; run;
proc corr data=rollunder noprint out=vixlounder; by monthend; var loret dvix; run;
proc corr data=rollunder(where=(strad1m^=. and dvix^=.)) noprint out=stradunder; by monthend; var strad1m dvix; run;
proc corr data=rollunder(where=(vsret^=. and dvix^=.)) noprint out=vsunder; by monthend; var vsret dvix; run;
proc means data=rollunder noprint; by monthend; var evrp exret strad1m vsret loret hiret; output out=rollvrp 
mean=evrp exret strad1m vsret loret hiret; run;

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
as select a.*, b.exret, b.evrp, b.strad1m, b.vsret, b.loret, b.hiret
from rollunder2 a left join rollvrp b 
on a.monthend=b.monthend;
quit;

data rollunder2; set rollunder2; monthendmid=intnx('month',monthend,-&windown./2,'E'); run;
proc sort data=rollunder2; by monthend; run;

ods graphics / noborder;
ODS PDF FILE ="&workpath/Figures/rolling.pdf";
proc sgplot data=rollunder2(where=(monthend>'1jan1990'd)) NOWALL; 
series x=monthendmid y=exret/ LEGENDLABEL = 'Return' lineattrs=(thickness=2   pattern=shortdash);
series x=monthendmid y=dvix/ LEGENDLABEL = 'Underreaction'  lineattrs=(thickness=2    );
xaxis display=(nolabel) values=('1jan1989'd to '31dec2020'd by year) valuesformat=year4.;
yaxis display=(nolabel);
run;
ODS PDF CLOSE; 

proc corr data=rollunder2(where=(monthend>'1jan1990'd)) out=roll_corr; var dvix exret; run;


proc model data=rollunder2(where=(monthend>'1jan1990'd));    
  instruments dvix ;
   exret=b0+b1*dvix;   
   fit exret / gmm kernel=(bart,&nw,0);
   ods output ParameterEstimates=estimates1 ResidSummary=fit1;
run; 

proc model data=rollunder2(where=(monthend>'1jan1992'd));    
  instruments dvix evrp;
   exret=b0+b1*dvix+b2*evrp;   
   fit exret / gmm kernel=(bart,&nw,0);
   ods output ParameterEstimates=estimates2 ResidSummary=fit12;
run; 

proc model data=rollunder2(where=(monthend>'1jan1990'd));    
  instruments hicorr ;
   hiret=b0+b1*hicorr;   
   fit hiret / gmm kernel=(bart,&nw,0);
   ods output ParameterEstimates=estimates3 ResidSummary=fit1;
run; 

proc model data=rollunder2(where=(monthend>'1jan1992'd));    
  instruments hicorr evrp;
   hiret=b0+b1*hicorr+b2*evrp;   
   fit hiret / gmm kernel=(bart,&nw,0);
   ods output ParameterEstimates=estimates4 ResidSummary=fit12;
run; 

proc model data=rollunder2(where=(monthend>'1jan1990'd));    
  instruments locorr ;
   loret=b0+b1*locorr;   
   fit loret / gmm kernel=(bart,&nw,0);
   ods output ParameterEstimates=estimates5 ResidSummary=fit1;
run; 

proc model data=rollunder2(where=(monthend>'1jan1992'd));    
  instruments locorr evrp;
   loret=b0+b1*locorr+b2*evrp;   
   fit loret / gmm kernel=(bart,&nw,0);
   ods output ParameterEstimates=estimates6 ResidSummary=fit12;
run; 

data estimates;
set estimates1 estimates2 estimates3 estimates4 estimates5 estimates6;
run;

*straddle;
/*
proc corr data=rollunder2(where=(monthend>'1jan1998'd)) out=roll_corr_strad; var exret strad1mcorr dvix strad1m vsretcorr; run;

proc corr data=vixportpred(where=(rankdate>'1jan1996'd and port="port5_1")) out=allcorr_strad; var dvix strad1m; run;
*/
proc model data=rollunder2(where=(monthend>'1jan1990'd));    
  instruments dvix ;
   vsret=b0+b1*dvix;   
   fit vsret/ gmm kernel=(bart,&nw,0);
   ods output ParameterEstimates=estimatesstrad1 ResidSummary=fit1;
run; 

proc model data=rollunder2(where=(monthend>'1jan1992'd));    
  instruments dvix evrp;
   vsret=b0+b1*dvix+b2*evrp;   
   fit vsret / gmm kernel=(bart,&nw,0);
   ods output ParameterEstimates=estimatesstrad2 ResidSummary=fit12;
run; 

data estimatesstrad;
set estimatesstrad1 estimatesstrad2;
run;

data storage.roll&windown;
merge estimates(keep=parameter estimate tvalue) estimatesstrad(keep=estimate tvalue rename=(estimate=vsest tvalue=vst));
run;

/*
proc sgplot data=rollunder2(where=(monthend>'1jan1990'd)); 
series x=monthend y=exret;
series x=monthend y=rvsurp;
run;

proc corr data=rollunder2(where=(monthend>'1jan1990'd)); var rvsurp exret; run;

proc model data=rollunder2(where=(monthend>'1jan1990'd));    
  instruments rvsurp;
   exret=b0+b1*rvsurp;   
   fit exret / gmm kernel=(bart,36,0);
   ods output ParameterEstimates=estimates1 ResidSummary=fit1;
run; */


proc model data=rollunder2(where=('1jan2008'd>monthend>'1jan1990'd or monthend>'1jan2011'd));    
  instruments dvix ;
   exret=b0+b1*dvix;   
   fit exret / gmm kernel=(bart,&nw,0);
   ods output ParameterEstimates=estimates1 ResidSummary=fit1;
run; 

proc model data=rollunder2(where=('1jan2008'd>monthend>'1jan1992'd or monthend>'1jan2011'd));    
  instruments dvix evrp;
   exret=b0+b1*dvix+b2*evrp;   
   fit exret / gmm kernel=(bart,&nw,0);
   ods output ParameterEstimates=estimates2 ResidSummary=fit12;
run; 

proc model data=rollunder2(where=('1jan2008'd>monthend>'1jan1990'd or monthend>'1jan2011'd));    
  instruments hicorr ;
   hiret=b0+b1*hicorr;   
   fit hiret / gmm kernel=(bart,&nw,0);
   ods output ParameterEstimates=estimates3 ResidSummary=fit1;
run; 

proc model data=rollunder2(where=('1jan2008'd>monthend>'1jan1992'd or monthend>'1jan2011'd));    
  instruments hicorr evrp;
   hiret=b0+b1*hicorr+b2*evrp;   
   fit hiret / gmm kernel=(bart,&nw,0);
   ods output ParameterEstimates=estimates4 ResidSummary=fit12;
run; 

proc model data=rollunder2(where=('1jan2008'd>monthend>'1jan1990'd or monthend>'1jan2011'd));    
  instruments locorr ;
   loret=b0+b1*locorr;   
   fit loret / gmm kernel=(bart,&nw,0);
   ods output ParameterEstimates=estimates5 ResidSummary=fit1;
run; 

proc model data=rollunder2(where=('1jan2008'd>monthend>'1jan1992'd or monthend>'1jan2011'd));    
  instruments locorr evrp;
   loret=b0+b1*locorr+b2*evrp;   
   fit loret / gmm kernel=(bart,&nw,0);
   ods output ParameterEstimates=estimates6 ResidSummary=fit12;
run; 

data estimates;
set estimates1 estimates2 estimates3 estimates4 estimates5 estimates6;
run;



proc model data=rollunder2(where=('1jan2008'd>monthend>'1jan1990'd or monthend>'1jan2011'd));    
  instruments dvix ;
   vsret=b0+b1*dvix;   
   fit vsret/ gmm kernel=(bart,&nw,0);
   ods output ParameterEstimates=estimatesstrad1 ResidSummary=fit1;
run; 

proc model data=rollunder2(where=('1jan2008'd>monthend>'1jan1992'd or monthend>'1jan2011'd));    
  instruments dvix evrp;
   vsret=b0+b1*dvix+b2*evrp;   
   fit vsret / gmm kernel=(bart,&nw,0);
   ods output ParameterEstimates=estimatesstrad2 ResidSummary=fit12;
run; 

data estimatesstrad;
set estimatesstrad1 estimatesstrad2;
run;

data storage.roll&windown.no08;
merge estimates(keep=parameter estimate tvalue) estimatesstrad(keep=estimate tvalue rename=(estimate=vsest tvalue=vst));
run;


%mend;




