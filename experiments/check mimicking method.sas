   %portrettable(vixbeta, vixbetaallstk, storage.vixout, ng=5, keepportret=1, portretname=vixportm, 
      begindate="1Jan&1986"d,enddate="30Nov2022"d, nw=13, datafilter=shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3),  
      betalist=beme logme, longterm=6, charnw=13,charvw=0, charwtvar=meone, shortversion=0, 
      vintage=2022,fvbsuffix=full,nwkernel=qs,msfretname=msfret);

%let endyear=2022;
%let beginyear=1986;

proc sql;
create table tmp
as select *, ret as exret
from storage.vixportd(where=(futdate<="31dec&endyear"d));
quit;

proc transpose data=tmp(keep=futdate port exret) out=tmp2;
   by futdate;
   id port;
   var exret;
run;

proc sql;
create table tmp2 
as select a.*, b.dvix as dvix, intnx('month',a.futdate,0,'E') as monthend
from tmp2 a left join storage.vixfactorday1 b 
on a.futdate=b.futdate;
quit;

proc sort data=tmp2; by monthend; run;
proc reg data=tmp2 outest=mimicloading noprint; 
by monthend;
model dvix=port1 port2 port3 port4 port5;
run;

proc sql;
create table tmp2 
as select a.*, a.port1*b.port1+a.port2*b.port2+a.port3*b.port3+a.port4*b.port4+a.port5*b.port5 as mimicret
from tmp2 a left join mimicloading b 
on a.monthend=b.monthend
order by a.futdate;
quit;

proc means data=mimicloading noprint; var port1 port2 port3 port4 port5; 
output out=averageloading(drop=_type_ _freq_) mean=port1 port2 port3 port4 port5; run;


proc means data=mimicloading(where=(monthend>'31dec2000'd)) noprint; var port1 port2 port3 port4 port5; 
output out=averageloading(drop=_type_ _freq_) mean=port1 port2 port3 port4 port5; run;

data storage.mimicret;
set tmp2;
date=futdate;
keep date mimicret;
run;


proc sort data=storage.vixportm1; by retdate; run;
proc transpose data=storage.vixportm1 out=vixportm1;
by retdate;
id port; 
var exret;
run;

proc sql;
create table fvixret
as select a.*, a.port1*b.port1+a.port2*b.port2+a.port3*b.port3+a.port4*b.port4+a.port5*b.port5 as mimicret
from vixportm1 a left join mimicloading b 
on a.retdate=b.monthend;
quit;

data storage.fvixretmonthly;
set fvixret;
run;

proc sql;
create table vixportm1
as select a.*, b.mimicret
from storage.vixportm1 a left join fvixret b 
on a.retdate=b.retdate
order by a.port;
quit;

proc sql;
create table vixportm1
as select distinct a.*, b.mkt_rf as mktrf05,  
b.hml as hml05, b.smb as smb05
from vixportm1 a left join storage.ff_2005 b
on a.retdate=b.monthend
order by a.port;
quit;

proc model data=vixportm1(where=(retdate<="31dec2000"d));
   by port;
   instruments mktrf hml smb mimicret;
   exret=b0+b1*mktrf+b2*hml+b3*smb+b4*mimicret;
   fit exret / gmm kernel=(bart,13,0) vardef=n;
   ods output ParameterEstimates=postfvixbeta  ResidSummary=fitout;
run; 

proc model data=vixportm1(where=(retdate>"31dec2000"d));
   by port;
   instruments mktrf hml smb mimicret;
   exret=b0+b1*mktrf+b2*hml+b3*smb+b4*mimicret;
   fit exret / gmm kernel=qs vardef=n;
   ods output ParameterEstimates=postfvixbeta  ResidSummary=fitout;
run; 


proc model data=vixportm1(where=(retdate<="31dec2000"d));
   by port;
   instruments mimicret;
   exret=b0+b4*mimicret;
   fit exret / gmm kernel=qs vardef=n;
   ods output ParameterEstimates=postfvixbeta1  ResidSummary=fitout;
run; 

proc model data=vixportm1(where=(retdate>"31dec2000"d));
   by port;
   instruments  mimicret;
   exret=b0+b4*mimicret;
   fit exret / gmm kernel=qs vardef=n;
   ods output ParameterEstimates=postfvixbeta2  ResidSummary=fitout;
run; 



data tmp; set vixportm1; where port="port5_1"; run;


proc means data=tmp(where=(retdate<="31dec2000"d)); var exret mimicret; run;

proc means data=tmp(where=(retdate>"31dec2000"d)); var exret mimicret; run;



proc model data=vixportm1(where=(retdate<="31dec2000"d));
   by port;
   instruments mktrf05 hml05 smb05 mimicret;
   exret=b0+b1*mktrf05+b2*hml05+b3*smb05+b4*mimicret;
   fit exret / gmm kernel=(bart,13,0) vardef=n;
   ods output ParameterEstimates=postfvixbeta  ResidSummary=fitout;
run; 


