%macro VIX_Decompose;

proc import dbms=csv datafile="&workpath/Data/output_minmed_expiry.csv" 
out=spxrv replace;run;

data spxrv; set spxrv; bv=bpv; jump=rv-bv; rv_ann=sqrt(rv*252)*100; run;

data cboe; set cboe.cboe; where '30nov2023'd>=date>='1jan2004'd; run;
proc sort data=cboe nodupkey; by date; run;

proc sql;
create table cboe
as select a.date, a.vix, b.rv_ann, b.bv, b.jump, b.rv
from cboe a left join  spxrv b 
on a.date=b.date;
quit;

data dates; set crsp.dsi; where date>'1jan2003'd;  ind=_n_; lagdate5=lag5(date); lagdate22=lag22(date); 
keep date ind lagdate5 lagdate22; run;

proc sql;
create table cboe 
as select a.*, b.lagdate5, b.lagdate22
from cboe a left join dates b 
on a.date=b.date;
quit;

proc sql; 
create table regdata
as select distinct a.date, a.rv, a.bv, a.jump, sum(b.rv) as rvlag5,
 sum(b.bv) as bvlag5, sum(b.jump) as jumplag5, a.lagdate22
 from cboe a left join cboe b 
 on a.lagdate5<=b.date<=a.date
 group by a.date;
 quit;

proc sql; 
create table regdata
as select distinct a.*, sum(b.rv) as rvlag22,
 sum(b.bv) as bvlag22, sum(b.jump) as jumplag22
 from regdata a left join cboe b 
 on a.lagdate22<=b.date<=a.date
 group by a.date;
 quit;

proc sql;
create table regdata
as select a.*, b.date as futdate22
from regdata a left join dates b 
on a.date=b.lagdate22;
quit;

proc sql; 
create table regdata
as select distinct a.*, sum(b.rv) as rvfut22,
 sum(b.bv) as bvfut22, sum(b.jump) as jumpfut22, count(*) as n
 from regdata a left join cboe b 
 on a.date<b.date<=a.futdate22
 group by a.date;
 quit;
 
 proc reg data=regdata(where=(date>='1jan2000'd));
    model rvfut22 = rv rvlag5 rvlag22;   * OLS regression;
    output out=predicted_rv
        p = rv_hat  ;        /* predicted values */
run;
quit;

 proc reg data=regdata(where=(date>='1jan2000'd));
    model bvfut22 = bv bvlag5 bvlag22;   * OLS regression;
    output out=predicted_bv
        p = bv_hat ;         /* predicted values */
run;
quit;

 proc reg data=regdata(where=(date>='1jan2000'd));
    model jumpfut22 = jump jumplag5 jumplag22;   * OLS regression;
    output out=predicted_jump
        p = jump_hat ;         /* predicted values */
run;
quit;

data predictedvalues; 
merge predicted_rv(keep=date rv_hat)
predicted_bv(keep=date bv_hat)
predicted_jump(keep=date jump_hat);
by date;
jump_hat2=rv_hat-bv_hat;
run;

proc sql;
create table predictedvalues
as select a.*, b.vix, b.rv, b.bv, b.jump
from predictedvalues a left join cboe b 
on a.date=b.date;
quit;

data predictedvalues; 
set predictedvalues;
where not missing(rv) and not missing(vix); 
rv_ann=sqrt(rv_hat/22*252)*100;
run;

proc sort data=predictedvalues;by date; run;
data storage.vixcomponents; 
set predictedvalues;
drv=rv_hat-lag(rv_hat);
dbv=bv_hat-lag(bv_hat);
djump=jump_hat-lag(jump_hat);
djump2=jump_hat2-lag(jump_hat2);
dprem=vix-lag(vix)-drv;
run;


proc import dbms=csv datafile="&workpath/Data/output_minmed_expiry.csv" 
out=spxrv replace;run;

/************* Anderson's method **************/
/*Cite: Jump-robust volatility estimation using nearest neighbor truncation*/

data spxrv; set spxrv; bv=medrv; jump=rv-bv; rv_ann=sqrt(rv*252)*100; run;

data cboe; set cboe.cboe; where '30nov2023'd>=date>='1jan2004'd; run;
proc sort data=cboe nodupkey; by date; run;

proc sql;
create table cboe
as select a.date, a.vix, b.rv_ann, b.bv, b.jump, b.rv
from cboe a left join  spxrv b 
on a.date=b.date;
quit;

data dates; set crsp.dsi; where date>'1jan2003'd;  ind=_n_; lagdate5=lag5(date); lagdate22=lag22(date); 
keep date ind lagdate5 lagdate22; run;

proc sql;
create table cboe 
as select a.*, b.lagdate5, b.lagdate22
from cboe a left join dates b 
on a.date=b.date;
quit;

proc sql; 
create table regdata
as select distinct a.date, a.rv, a.bv, a.jump, sum(b.rv) as rvlag5,
 sum(b.bv) as bvlag5, sum(b.jump) as jumplag5, a.lagdate22
 from cboe a left join cboe b 
 on a.lagdate5<=b.date<=a.date
 group by a.date;
 quit;

proc sql; 
create table regdata
as select distinct a.*, sum(b.rv) as rvlag22,
 sum(b.bv) as bvlag22, sum(b.jump) as jumplag22
 from regdata a left join cboe b 
 on a.lagdate22<=b.date<=a.date
 group by a.date;
 quit;

proc sql;
create table regdata
as select a.*, b.date as futdate22
from regdata a left join dates b 
on a.date=b.lagdate22;
quit;

proc sql; 
create table regdata
as select distinct a.*, sum(b.rv) as rvfut22,
 sum(b.bv) as bvfut22, sum(b.jump) as jumpfut22, count(*) as n
 from regdata a left join cboe b 
 on a.date<b.date<=a.futdate22
 group by a.date;
 quit;
 
 proc reg data=regdata(where=(date>='1jan2000'd));
    model rvfut22 = rv rvlag5 rvlag22;   * OLS regression;
    output out=predicted_rv
        p = rv_hat  ;        /* predicted values */
run;
quit;

 proc reg data=regdata(where=(date>='1jan2000'd));
    model bvfut22 = bv bvlag5 bvlag22;   * OLS regression;
    output out=predicted_bv
        p = bv_hat ;         /* predicted values */
run;
quit;

 proc reg data=regdata(where=(date>='1jan2000'd));
    model jumpfut22 = jump jumplag5 jumplag22;   * OLS regression;
    output out=predicted_jump
        p = jump_hat ;         /* predicted values */
run;
quit;

data predictedvalues; 
merge predicted_rv(keep=date rv_hat)
predicted_bv(keep=date bv_hat)
predicted_jump(keep=date jump_hat);
by date;
jump_hat2=rv_hat-bv_hat;
run;

proc sql;
create table predictedvalues
as select a.*, b.vix, b.rv, b.bv, b.jump
from predictedvalues a left join cboe b 
on a.date=b.date;
quit;

data predictedvalues; 
set predictedvalues;
where not missing(rv) and not missing(vix); 
rv_ann=sqrt(rv_hat/22*252)*100;
run;

proc sort data=predictedvalues;by date; run;
data storage.vixcomponents_med; 
set predictedvalues;
drv=rv_hat-lag(rv_hat);
dbv=bv_hat-lag(bv_hat);
djump=jump_hat-lag(jump_hat);
djump2=jump_hat2-lag(jump_hat2);
dprem=vix-lag(vix)-drv;
run;

%mend;

