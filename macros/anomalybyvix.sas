%macro anomalybyvix;

proc sql;
create table vixcboe
as select distinct vix, date, intnx('month',date,0,'E') as monthend 
from cboe.cboe 
where not missing(vix);
quit;

proc sort data=vixcboe; by monthend descending date; run;
proc sort data=vixcboe(keep=vix monthend date) nodupkey; by monthend; run;

data vixcboe;
set 
storage.earlyvix(where=('1jan1986'd<monthend<'1jan1990'd) keep=monthend vix)
vixcboe(drop=date);
run;

proc sort data=vixcboe; by monthend; run;

data vixcboe;
set vixcboe;
dvixraw=vix-lag(vix);
run;

data q5; set storage.q5; mktret=r_mkt-r_f; run;

/* Step 1: Regress ME, BE, and PE on mktret and obtain residuals */
proc reg data=q5(where=('1feb1986'd<monthend<'1jan2001'd)) noprint outest=intercepts;
    model R_ME = mktret;
    output out=residuals_ME r=res_ME; 

    model R_IA = mktret;
    output out=residuals_IA r=res_IA; 

    model R_ROE = mktret;
    output out=residuals_ROE r=res_ROE; 
    
    model R_EG = mktret;
    output out=residuals_EG r=res_EG;
run;


data intercepts;
    set intercepts(keep=_depvar_ intercept);
run;
proc transpose data=intercepts out=intercepts_clean(drop=_name_ _label_);
id _depvar_;
run;

/* Step 2: Merge residuals with original dataset */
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
if _n_=1 then set intercepts_clean;
ME=r_me+res_me;
IA=r_ia+res_ia;
ROE=r_roe+res_roe;
EG=r_eg+res_eg;
keep monthend me ia roe eg;
run;

proc sql;
create table mkthedgedanoms
as select a.*, b.dvixraw as dvix
from mkthedgedanoms a left join vixcboe b 
on a.monthend=b.monthend;
quit;

proc rank data=mkthedgedanoms(where=(not missing(dvix))) groups=10 out=mkthedgedanoms;
var dvix; ranks vixr; run;

proc sort data=mkthedgedanoms; by vixr; run;

proc means data=mkthedgedanoms noprint; by vixr; var ME IA ROE EG; 
output out=anomalym1h(drop=_type_ _freq_) mean= ME IA ROE EG; run;



/* Step 1: Regress ME, BE, and PE on mktret and obtain residuals */
proc reg data=q5(where=('1jan2001'd<monthend<'1jan2023'd)) noprint outest=intercepts;
    model R_ME = mktret;
    output out=residuals_ME r=res_ME; 

    model R_IA = mktret;
    output out=residuals_IA r=res_IA; 

    model R_ROE = mktret;
    output out=residuals_ROE r=res_ROE; 
    
    model R_EG = mktret;
    output out=residuals_EG r=res_EG;
run;


data intercepts;
    set intercepts(keep=_depvar_ intercept);
run;
proc transpose data=intercepts out=intercepts_clean(drop=_name_ _label_);
id _depvar_;
run;

/* Step 2: Merge residuals with original dataset */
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
if _n_=1 then set intercepts_clean;
ME=r_me+res_me;
IA=r_ia+res_ia;
ROE=r_roe+res_roe;
EG=r_eg+res_eg;
keep monthend me ia roe eg;
run;

proc sql;
create table mkthedgedanoms
as select a.*, b.dvixraw as dvix
from mkthedgedanoms a left join vixcboe b 
on a.monthend=b.monthend;
quit;

proc rank data=mkthedgedanoms(where=(not missing(dvix))) groups=10 out=mkthedgedanoms;
var dvix; ranks vixr; run;

proc sort data=mkthedgedanoms; by vixr; run;

proc means data=mkthedgedanoms noprint; by vixr; var ME IA ROE EG; 
output out=anomalym2h(drop=_type_ _freq_) mean= ME IA ROE EG; run;

data storage.anomalym;
   merge anomalym1h anomalym2h(rename=(me=me2 ia=ia2 roe=roe2 eg=eg2));
   by vixr; 
run;

PROC DATASETS LIB=work NOlist MEMTYPE=view kill;RUN; QUIT;
PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;

      
%mend anomalybyvix;


