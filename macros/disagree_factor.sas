%macro disagree_factor;

data tmp;
set ff.factors_daily;
where date>'1jan1985'd;
keep monthend mktrf;
monthend=intnx('month',date,0,'E');
run;

proc means data=tmp noprint; by monthend; var mktrf; output out=volmonth std=vol; run;
data volmonth; set volmonth; dvol=vol-lag(vol);run;

data vix;
set cboe.cboe;
monthend=intnx('month',date,0,'E');
run;

proc sort data=vix nodupkey; by monthend descending date; run;
proc sort data=vix nodupkey; by monthend; run;

data vix; set vix; dvxo=vxo-lag(vxo); lagvxo=lag(vxo);run;

proc sql;
create table vix 
as select a.*, b.avg_disp_diff 
from vix a left join storage.disagree_macro b 
on intck('month',a.monthend,b.date)=0;
quit;

proc sql;
create table vix 
as select a.*, b.avg_disp as lagdisp
from vix a left join storage.disagree_macro b 
on intck('month',a.monthend,b.date)=-1;
quit;

proc sql;
create table vix 
as select a.*, b.disagdiff 
from vix a left join storage.disagts b 
on intck('month',a.monthend,b.monthend)=0;
quit;

proc sql;
create table vix 
as select a.*, b.stdev as lagdisag 
from vix a left join storage.disagts b 
on intck('month',a.monthend,b.monthend)=-1;
quit;


proc sql;
create table vix 
as select a.*, b.mktrf
from vix a left join ff.factors_monthly(where=(date>'1jan1985'd)) b 
on intck('month',a.monthend,b.dateff)=0;
quit;

proc sql;
create table vix 
as select a.*, b.dvol
from vix a left join volmonth b 
on intck('month',a.monthend,b.monthend)=0;
quit;

proc means data=vix; var avg_disp_diff dvxo mktrf dvol lagvxo lagdisp disagdiff lagdisag;
 output out=zstat mean=avg_disp_diffm dvxom mktrfm dvolm lagvxom lagdispm disagdiffm lagdisagm 
 std=avg_disp_diffsd dvxosd mktrfsd dvolsd lagvxosd lagdispsd disagdiffsd lagdisagsd; run;
 
data vix;
set vix;
if _n_=1 then set zstat(keep=avg_disp_diffm dvxom mktrfm dvolm lagvxom lagdispm disagdiffm lagdisagm
 avg_disp_diffsd dvxosd mktrfsd dvolsd lagvxosd lagdispsd disagdiffsd lagdisagsd);
run; 

data vix; set vix; 
avg_disp_diffz=(avg_disp_diff-avg_disp_diffm)/avg_disp_diffsd;
dvxoz=(dvxo-dvxom)/dvxosd;
mktrfz=(mktrf-mktrfm)/mktrfsd;
dvolz=(dvol-dvolm)/dvolsd;
lagvxoz=(lagvxo-lagvxom)/lagvxosd;
lagdispz=(lagdisp-lagdispm)/lagdispsd;
disagdiffz=(disagdiff-disagdiffm)/disagdiffsd;
lagdisagz=(lagdisag-lagdisagm)/lagdisagsd;
run;


proc sort data=vix; by monthend; run;

proc model data=vix(where=(monthend>'1jan1986'd));    
  instruments dvxoz ;
   avg_disp_diffz =b0+b1*dvxoz;   
   fit avg_disp_diffz  / gmm kernel=qs;
   ods output ParameterEstimates=estimates1 ResidSummary=fit1;
run; 

data estimates1; set estimates1 fit1(in=a keep=adjrsq rename=(adjrsq=estimate)); if a then parameter="rsq"; run;


proc model data=vix(where=(monthend>'1jan1986'd));    
  instruments dvxoz mktrfz dvolz lagvxoz lagdispz;
   avg_disp_diffz =b0+b1*dvxoz+b2*mktrfz+b3*dvolz+b4*lagvxoz+b5*lagdispz;   
   fit avg_disp_diffz  / gmm kernel=qs;
   ods output ParameterEstimates=estimates2 ResidSummary=fit2;
run; 

data estimates2; set estimates2 fit2(in=a keep=adjrsq rename=(adjrsq=estimate)); if a then parameter="rsq"; run;


proc model data=vix(where=(monthend>'1jan1986'd));    
  instruments dvxoz ;
   disagdiffz =b0+b1*dvxoz;   
   fit  disagdiffz  / gmm kernel=qs;
   ods output ParameterEstimates=estimates3 ResidSummary=fit3;
run; 

data estimates3; set estimates3 fit3(in=a keep=adjrsq rename=(adjrsq=estimate)); if a then parameter="rsq"; run;


proc model data=vix(where=(monthend>'1jan1986'd));    
  instruments dvxoz mktrfz dvolz lagvxoz lagdisagz;
    disagdiffz =b0+b1*dvxoz+b2*mktrfz+b3*dvolz+b4*lagvxoz+b5*lagdisagz;   
   fit  disagdiffz  / gmm kernel=qs;
   ods output ParameterEstimates=estimates4 ResidSummary=fit4;
run; 

data estimates4; set estimates4 fit4(in=a keep=adjrsq rename=(adjrsq=estimate)); if a then parameter="rsq"; run;

data storage.disagreg;
set estimates1
estimates2
estimates3
estimates4;
run;



%mend;




