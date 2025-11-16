%macro predictskewness(endyear);

%local START END sfilter msfvars msevars;

%include "&workpath/macros/get_cols.sas";

%let START=01JAN1978; 
%let END  =31DEC&endyear;

%let sfilter = (exchcd in (1 2 3) and shrcd in (10,11) and ret>=-1);
%let msfvars = permno date ret prc shrout vol;
%let msevars = exchcd shrcd siccd;

options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;

%crspmerge(s=m,start=&START, end=&END.,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

data crsp_m;
set crsp_m;
  %ffi17(siccd);
run;

data crsp_m; set crsp_m; me=abs(prc*shrout); to=vol/shrout; run;
proc sort data=crsp_m; by date; run;
proc rank data=crsp_m out=crsp_m groups=3;
by date; 
var me;
ranks mer;
run;

data crsp_m; 
set crsp_m;
if mer=0 then small=1; else small=0;
if mer=1 then med=1; else med=0;
if exchcd=3 then nas=1; else nas=0;
run;

proc sql;
create table crsp_m
as select distinct a.*, exp(sum(log(1+b.ret)))-1 as mom, count(b.date) as nmom
from crsp_m a left join crsp_m(keep=permno date ret) b
on a.permno=b.permno
and 1<=intck('month',b.date,a.date)<=12
group by a.permno, a.date;
quit;

proc sql;
create table crsp_m
as select a.*, sqrt(b.r2) as iv, b.r3/(r2**1.5) as iskew, b._freq_ as skewn
from crsp_m a left join storage.moments b 
on a.permno=b.permno
and intck('month',a.date,b.date)=0;
quit;

proc sql;
create table crsp_m
as select a.*, sqrt(b.r2) as ivfut, b.r3/(r2**1.5) as iskewfut
from crsp_m a left join storage.moments b 
on a.permno=b.permno
and intck('month',a.date,b.date)=60
order by a.date;
quit;

data crsp_m;
array dummies(17) ind_1 - ind_17 (17*0); 
set crsp_m;
if ffi17 ne . then dummies(ffi17) = 1;
output;
if ffi17 ne . then dummies(ffi17) = 0;
run;

proc sort data=crsp_m; by date; run;
proc reg data=crsp_m(where=(skewn>800 and not missing(iskew) and not 
missing(iv) and not missing(mom) and not missing(to) and not missing(ind_1))) 
noprint outest=skewcoef;
by date;
model iskewfut=iskew iv mom to ind_1-ind_17 nas small med;
run;

data __coef;
set skewcoef;
drop date _rmse_ intercept iskewfut;
run;

%get_cols(work,__coef,nvars,num);

%macro createformula;
%global formula;
%let nw=%sysfunc(countw(&nvars));
%let thisvar=%scan(&nvars, 1);
%let formula=b.Intercept+a.&thisvar.*b.&thisvar.;
%do i=2 %to %sysfunc(countw(&nvars));
    %let thisvar=%scan(&nvars, &i);
    %let formula=&formula+a.&thisvar.*b.&thisvar.;
%end;
%put &formula;
%mend;

%createformula;

data skewcoef; set skewcoef; futdate=intnx('month',date,60,'E'); run;
data crsp_m ;set crsp_m; monthend=intnx('month',date,0,'E'); run;
proc sql;
create table crsp_m2(where=(not missing(skewpred)))
as select a.*, &formula as skewpred
from crsp_m(where=(skewn>800 and not missing(iskew) and not 
missing(iv) and not missing(mom) and not missing(to) and not missing(ind_1)))  a inner join skewcoef b 
on a.monthend=b.futdate
order by a.monthend;
quit;

data storage.skewpred; set crsp_m2; keep permno monthend me skewpred prc; run;

%let START=01JAN1986; 

%let sfilter = (exchcd in (1 2 3) and shrcd in (10,11) and ret>=-1);
%let msfvars = permno date ret;
%let msevars = exchcd shrcd siccd;

%crspmerge(s=d,start=&START, end=&END.,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

data crsp_d; set crsp_d; monthend=intnx('month',date,0,'E'); run;

proc sort data=crsp_d; by monthend permno descending ret; run;

data crsp_d; set crsp_d; by monthend permno;  retain rank;
if _n_=1 then rank=1; else rank=rank+1;  
if first.monthend or first.permno then rank=1;
run;

proc means data=crsp_d(where=(rank<=3)) noprint; by monthend permno; var ret; output out=max3 mean=max3; run;

proc sql;
create table storage.max
as select a.permno, a.monthend, a.ret as max1, b.max3
from crsp_d(where=(rank=1)) a left join max3 b 
on a.permno=b.permno
and a.monthend=b.monthend;
quit;


PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;
PROC DATASETS LIB=work NOlist MEMTYPE=view kill;RUN; QUIT;


%mend;

