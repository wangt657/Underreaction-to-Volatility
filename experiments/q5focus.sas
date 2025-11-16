data q5; set storage.q5; mktret=r_mkt-r_f; run;

proc reg data=q5 noprint outest=intercepts;
    model R_ME = mktret;
    output out=residuals_ME r=res_ME; 

    model R_IA = mktret;
    output out=residuals_IA r=res_IA; 

    model R_ROE = mktret;
    output out=residuals_ROE r=res_ROE; 
    
    model R_EG = mktret;
    output out=residuals_EG r=res_EG;
run;

data intercepts_clean;
    set intercepts(keep=_depvar_ intercept);
run;
proc transpose data=intercepts_clean out=intercepts_clean2(drop=_name_ _label_);
id _depvar_;
run;

data mkthedgedanoms;
    merge 
          residuals_ME(keep=monthend res_ME)
          residuals_IA(keep=monthend res_IA)
          residuals_ROE(keep=monthend res_ROE)
          residuals_EG(keep=monthend res_EG);
    by monthend;

run;

data mkthedgedanoms;
set mkthedgedanoms;
if _n_=1 then set intercepts_clean2;
ME=r_me+res_me;
IA=r_ia+res_ia;
ROE=r_roe+res_roe;
EG=r_eg+res_eg;
keep monthend me ia roe eg;
run;

proc means data=storage.q5; var r_me r_ia r_roe r_eg; run; 
proc means data=mkthedgedanoms; var me ia roe eg; run; 

proc sql;
create table vixportfullm1
as select a.*, b.r_mkt-b.r_f as mktrf, b.r_me, b.r_ia, b.r_roe, b.r_eg 
from storage.vixportfullm1 a left join storage.q5 b 
on a.retdate=b.monthend
order by a.port;
quit;

proc model data=vixportfullm1(where=(retdate<'1jan2001'd));
   by port;
   instruments  mktrf  r_roe;
   exret=b0+b1*mktrf+b4*r_roe;
   fit exret/ gmm kernel=qs vardef=n;
   ods output ParameterEstimates=estimates  ResidSummary=fitout;
run; 

