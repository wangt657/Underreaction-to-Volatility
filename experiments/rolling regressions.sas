data tmp; 
set vixportpred;
where rankdate>'1feb1988'd;
format rankdate yymmdd10.;
run;

proc sql;
create table tmp
as select a.*, b.mktrf as lagmktrf
from tmp a left join ff.factors_monthly(where=(dateff>'1jan1985'd)) b 
on intck('month',b.dateff,a.rankdate)=0;
quit;

proc sort data=tmp; by port rankdate; run;

proc model data=tmp;  
  by port;  
  instruments dvixsimple ;
   exret=b0+b1*dvixsimple;   
   fit exret/ gmm kernel=(bart,2,0);
   ods output ParameterEstimates=estimatesstrad1 ResidSummary=fit1;
run; 

proc model data=tmp;  
  by port;  
  instruments dvixsimcon ;
   exret=b0+b1*dvixsimcon;   
   fit exret/ gmm kernel=(bart,2,0);
   ods output ParameterEstimates=estimatesstrad1 ResidSummary=fit1;
run;

proc sort data=tmp; by port; run;
proc corr data=tmp out=allcorr; by port; var dvixsimple exret; run;
data allcorr; set allcorr ; where _name_="exret"; keep port dvixsimple; run;

 