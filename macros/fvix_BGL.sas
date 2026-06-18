%macro fvix_BGL(calbeta=1,nw=13,endyear=2000,vintage=2000,portnamedaily=vixportd,portnamemonthly=vixportm1,fname=fvixbgl,fvixoutname=fvixbgl, model=ff3);

ods exclude all;
ods noresults;

proc sql;
create table tmp
as select *, ret as exret
from storage.&portnamedaily(where=(futdate<="31dec&endyear"d));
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
output out=predval predicted=m;
run;

proc sql;
create table predval
as select a.*, b.mktrf, b.smb, b.hml
from predval a left join ff.factors_daily(where=(date>='1jan1986'd)) b 
on a.futdate=b.date
order by a.monthend;
quit;

proc reg data=predval noprint;
by monthend; 
model m=mktrf smb hml;
output out=mres residual=mres;
run;
proc reg data=predval noprint;
by monthend; 
model dvix=mktrf smb hml;
output out=fres residual=fres;
run;
proc means data=mres noprint; by monthend; var mres; output out=mres2 var=mresvar; run;
proc means data=fres noprint; by monthend; var fres; output out=fres2 var=fresvar; run;
data resvar; merge mres2(keep=monthend mresvar) fres2(keep=monthend fresvar); by monthend; run;


proc sql;
create table tmp2 
as select a.*, a.port1*b.port1+a.port2*b.port2+a.port3*b.port3+a.port4*b.port4+a.port5*b.port5 as mimicret
from tmp2 a left join mimicloading b 
on a.monthend=b.monthend
order by a.futdate;
quit;


/*
proc sql;
create table tmp2 
as select a.*, a.mimicret0*b.fresvar/b.mresvar as mimicret
from tmp2 a left join resvar b 
on a.monthend=b.monthend;
quit;
*/


proc means data=mimicloading noprint; var port1 port2 port3 port4 port5; 
output out=averageloading(drop=_type_ _freq_) mean=port1 port2 port3 port4 port5; run;

data storage.mimicret;
set tmp2;
date=futdate;
keep date mimicret;
run;

proc sql;
create table storage.mimicret
as select a.*, b.dvix
from storage.mimicret a left join storage.vixfactorday1 b 
on a.date=b.futdate;
quit;

%if &calbeta=1 %then %do;
proc sort data=storage.&portnamemonthly; by retdate; run;
proc transpose data=storage.&portnamemonthly out=vixportm1;
by retdate;
id port; 
var exret;
run;

proc sql;
create table fvixret
as select a.*, a.port1*b.port1+a.port2*b.port2+a.port3*b.port3+a.port4*b.port4+a.port5*b.port5 as mimicret0
from vixportm1 a left join mimicloading b 
on a.retdate=b.monthend;
quit;
/*b.fresvar/b.mresvar;*/
proc sql;
create table fvixret
as select a.*, a.mimicret0*b.fresvar/b.mresvar as mimicret
from fvixret a left join resvar b 
on a.retdate=b.monthend;
quit;

data storage.&fname.retmonthly;
set fvixret;
run;

proc sql;
create table vixportm1
as select a.*, b.mimicret
from storage.&portnamemonthly a left join fvixret b 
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
proc sql;
create table vixportm1
as select distinct a.*, b.rmw, b.cma,b.smb as smb5
from vixportm1 a left join storage.ff5f b
on a.retdate=b.monthend;
quit;
proc sql;
create table vixportm1
as select distinct a.*, b.r_me, r_ia, r_roe, r_eg,mgmt, perf,hml_devil,fin, pead
from vixportm1 a left join storage.factorzoo b
on a.retdate=b.monthend
order by a.port;
quit;

/*proc model data=vixportm1(where=(retdate<="31dec&endyear"d));
   by port;
   instruments mktrf05 hml05 smb05 mimicret;
   exret=b0+b4*mktrf05+b2*hml05+b3*smb05+b1*mimicret;
   fit exret / gmm kernel=(bart,&nw,0) vardef=n;
   ods output ParameterEstimates=postfvixbeta  ResidSummary=fitout;
run; */

%if &model=ff3 %then %do;
%if  &vintage<2005 %then %do;
proc model data=vixportm1(where=(retdate<="31dec&endyear"d));
   by port;
   instruments mktrf05 hml05 smb05 mimicret;
   exret=b0+b4*mktrf05+b2*hml05+b3*smb05+b1*mimicret;
   fit exret / gmm kernel=(bart,&nw,0) vardef=n;
   ods output ParameterEstimates=postfvixbeta  ResidSummary=fitout;
run; 
%end;
%else %do;
proc model data=vixportm1(where=(retdate<="31dec&endyear"d));
   by port;
   instruments mktrf hml smb mimicret;
   exret=b0+b4*mktrf+b2*hml+b3*smb+b1*mimicret;
   fit exret / gmm kernel=(bart,&nw,0) vardef=n;
   ods output ParameterEstimates=postfvixbeta  ResidSummary=fitout;
run; 
%end;
%end;
%else %if &model=ff6 %then %do;
proc model data=vixportm1(where=(retdate<="31dec&endyear"d));
   by port;
   instruments  mimicret mktrf hml smb5 rmw cma umd;
   exret=b0+b1*mimicret+b2*mktrf+b3*hml+b4*smb5+b5*rmw+b6*cma+b7*umd;
   fit exret / gmm kernel=(bart,&nw,0) vardef=n;
   ods output ParameterEstimates=postfvixbeta  ResidSummary=fitout;
run; 
%end;
%else %if &model=q %then %do;
proc model data=vixportm1(where=(retdate<="31dec&endyear"d));
   by port;
   instruments  mimicret mktrf r_me r_ia r_roe r_eg;
   exret=b0+b1*mimicret+b2*mktrf+b3*r_me+b4*r_ia+b5*r_roe+b6*r_eg;
   fit exret / gmm kernel=(bart,&nw,0) vardef=n;
   ods output ParameterEstimates=postfvixbeta  ResidSummary=fitout;
run; 
%end;
%else %if &model=bs6 %then %do;
proc model data=vixportm1(where=(retdate<="31dec&endyear"d));
   by port;
   instruments  mimicret mktrf smb hml_devil r_ia r_roe umd;
   exret=b0+b1*mimicret+b2*mktrf+b3*smb+b4*hml_devil+b5*r_ia+b6*r_roe+b7*umd;
   fit exret / gmm kernel=(bart,&nw,0) vardef=n;
   ods output ParameterEstimates=postfvixbeta  ResidSummary=fitout;
run; 
%end;
%else %if &model=misp6 %then %do;
proc model data=vixportm1(where=(retdate<="31dec&endyear"d));
   by port;
   instruments  mimicret mktrf smb mgmt perf fin pead;
   exret=b0+b1*mimicret+b2*mktrf+b3*smb+b4*mgmt+b5*perf+b6*fin+b7*pead;
   fit exret / gmm kernel=(bart,&nw,0) vardef=n;
   ods output ParameterEstimates=postfvixbeta  ResidSummary=fitout;
run; 
%end;


data postfvixbeta;
set postfvixbeta;
where parameter="b1";
ls=length(port);
keep parameter port estimate tvalue ls;
run;
proc sort data=postfvixbeta; by ls port; run;

proc transpose data=postfvixbeta(drop=ls) out=postfvixbeta(drop=_label_ parameter);  
   by parameter;
   id port;
   var estimate tvalue;
run;


    *averageloading;
    data storage.&fvixoutname;
    set 
    postfvixbeta;
    run;
/*
proc reg data=vixportm1(where=(retdate<'1jan2023'd)) outest=postfvixbetafull(keep=port mimicret);
by port;
model exret=mktrf smb hml mimicret;
run;

proc reg data=vixportm1(where=(retdate<'1jan2001'd)) outest=postfvixbetaahxz(keep=port mimicret);
by port;
model exret=mktrf05 smb05 hml05 mimicret;
run;

data storage.fvixrep;
merge postfvixbetafull postfvixbetaahxz(rename=(mimicret=mimicretaz)) ;
by port;
run;
*/
%end;

PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;


ods exclude none;
ods results;

%mend;

/*
data tmp ;
set vixportm1;
where not missing(exret) and not missing(mktrf) and not missing(smb)
and not missing(hml) and not missing(mimicret);
run;

data tmp; set ff.factors_monthly; run;

data dvixm;
set cboe.cboe;
where date>'1jan1985'd;
monthend=intnx('month',date,0,'E');
run;

proc sort data=dvixm nodupkey; by monthend descending date ;run;

proc sort data=dvixm nodupkey; by monthend;run;

data dvixm; set dvixm; dvixm=vxo-lag(vxo); run;

proc sql;
create table fvixret
as select a.*, b.dvixm
from fvixret a left join dvixm b 
on a.retmonthend=b.monthend;
quit;


proc reg data=fvixret(where=(retmonthend<'1jan2001'd));
model port5=mktrf smb hml dvixm;
run;


%postform_portbeta(Day,vixholdbeta,keepport=1,portname=vixportd,START=1jan1986,END=31dec2020, filters=exchcd^=4);

*/



















