%macro fvix(calbeta=1,nw=13,endyear=2000,vintage=2000);

ods exclude all;
ods noresults;

proc sql;
create table tmp2 
as select a.*, b.dvix as dvix, intnx('month',a.date,0,'E') as monthend
from storage.ffmebm6daily(where=('31dec2022'd>=date>='1jan1986'd)) a left join storage.vixfactorday1 b 
on a.date=b.futdate;
quit;

proc sort data=tmp2; by monthend; run;
proc reg data=tmp2 outest=mimicloading noprint; 
by monthend;
model dvix=sbm1 sbm2 sbm3 lbm1 lbm2 lbm3;
run;

proc sql;
create table tmp2 
as select a.*, a.sbm1*b.sbm1+a.sbm2*b.sbm2+a.sbm3*b.sbm3+a.lbm1*b.lbm1+a.lbm2*b.lbm2+a.lbm3*b.lbm3 as mimicret
from tmp2 a left join mimicloading b 
on a.monthend=b.monthend
order by a.date;
quit;

data storage.mimicretmebm6;
set tmp2;
keep date mimicret;
run;

proc sql;
create table storage.mimicretmebm6
as select a.*, b.dvix
from storage.mimicretmebm6 a left join storage.vixfactorday1 b 
on a.date=b.futdate;
quit;

proc corr data= storage.mimicretmebm6; var dvix mimicret; run;


%if &calbeta=1 %then %do;

proc sql;
create table fvixret
as select a.*, a.sbm1*b.sbm1+a.sbm2*b.sbm2+a.sbm3*b.sbm3+a.lbm1*b.lbm1+a.lbm2*b.lbm2+a.lbm3*b.lbm3  as mimicret
from storage.ffmebm6 a left join mimicloading b 
on a.date=b.monthend;
quit;


proc sql;
create table vixportm1
as select a.*, b.mimicret
from storage.vixportm1 a left join fvixret b 
on a.retdate=b.date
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


%if &vintage<2005 %then %do;
proc model data=vixportm1(where=(retdate<="31dec&endyear"d));
   by port;
   instruments mktrf05 hml05 smb05 mimicret;
   exret=b0+b1*mktrf05+b2*hml05+b3*smb05+b4*mimicret;
   fit exret / gmm kernel=(bart,&nw,0) vardef=n;
   ods output ParameterEstimates=postfvixbeta  ResidSummary=fitout;
run; 
%end;
%else %do;
proc model data=vixportm1(where=(retdate<="31dec2000"d));
   by port;
   instruments mktrf hml smb mimicret;
   exret=b0+b1*mktrf+b2*hml+b3*smb+b4*mimicret;
   fit exret / gmm kernel=(bart,3,0) vardef=n;
   ods output ParameterEstimates=postfvixbeta  ResidSummary=fitout;
run; 
%end;



data postfvixbeta;
set postfvixbeta;
where parameter="b4";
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
    data storage.fvixrep;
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

      %let repfilter=shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3);
      
      %portrettable(vixbeta, vixbetaallstk, storage.vixout, ng=5, keepportret=1, portretname=vixportfullm, 
      begindate="1Jan1986"d,enddate="30Nov2022"d, nw=13, datafilter=&repfilter,  
      betalist=beme logme, longterm=6, charnw=13,charvw=0, charwtvar=meone, shortversion=0, 
      vintage=2022,fvbsuffix=full,nwkernel=qs,msfretname=msfret);
   
      %fvix(calbeta=1,endyear=&g_endyear,vintage=&g_endyear,portnamedaily=vixportd&g_suffix,portnamemonthly=vixportfullm1);

   
      %let repfilter= shrcd in (10 11) and  compme>me20 and filterprc>1; 
      
      %portrettable(vixbeta, vixbetaallstk, storage.vixout, ng=5, keepportret=1, portretname=vixportrobustm, 
      begindate="1Jan1986"d,enddate="30Nov2022"d, nw=13, datafilter=&repfilter,  
      betalist=beme logme, longterm=6, charnw=13,charvw=0, charwtvar=meone, shortversion=0, 
      vintage=2022,fvbsuffix=full,nwkernel=qs,msfretname=msfret);
      
      
      %let repfilter= shrcd in (10 11) and  compme>me20 and filterprc>1 and exchcd^=3; 
      
      %portrettable(vixbeta, vixbetaallstk, storage.vixout, ng=5, keepportret=1, portretname=vixportnonasm, 
      begindate="1Jan1986"d,enddate="30Nov2022"d, nw=13, datafilter=&repfilter,  
      betalist=beme logme, longterm=6, charnw=13,charvw=0, charwtvar=meone, shortversion=0, 
      vintage=2022,fvbsuffix=full,nwkernel=qs,msfretname=msfret);
 
      
proc sql;
create table vixportm1
as select a.*, b.mimicret
from storage.vixportnonasm1 a left join storage.fvixretmonthly b 
on a.retdate=b.retdate
order by a.port;
quit;

proc sql;
create table vixportm1
as select a.*, b.strad1m
from vixportm1 a left join storage.monthlystraddle b 
on a.retdate=b.monthend;
quit;

proc sql;
create table vixportm1
as select a.*, b.vixres, b.dvix
from vixportm1 a left join storage.vixres b 
on a.retdate=b.date;
quit;

proc means data=storage.monthlystraddle(where=(monthend>'1jan2001'd)); var strad1m; run;

proc corr data=vixportm1(where=(port="port5_1")); var strad1m dvix vixres mimicret; run;

proc sort data=vixportm1; by port ; run;
proc model data=vixportm1(where=(retdate<="31dec2000"d));
   by port;
   instruments mktrf hml smb vixres;
   exret=b0+b1*mktrf+b2*hml+b3*smb+b4*vixres;
   fit exret / gmm kernel=(bart,3,0) vardef=n;
   ods output ParameterEstimates=postfvixbeta  ResidSummary=fitout;
run; 


      %let repfilter=shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3) and not missing(beme) and beme>0;
      
      %portrettable(beme, vixbetaallstk, storage.vixout, ng=5, keepportret=1, portretname=bmportm, 
      begindate="1Jan1986"d,enddate="30Nov2022"d, nw=13, datafilter=&repfilter,  
      betalist=beme logme, longterm=6, charnw=13,charvw=0, charwtvar=meone, shortversion=0, 
      vintage=2022,fvbsuffix=full,nwkernel=qs,msfretname=msfret,dsvar=vixbeta,doublesort=0);
      
      
      %let repfilter=shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3) and not missing(beme) and beme>0; 
      %let repdsffilter=shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3);      
      %let g_suffix=full;
        
      %postform_portbeta(Day,vixholdbeta,keepport=1,betadata=vixbetaallstk, ds=1, betaname=beme, 
      dsname=vixbeta, portname=bmportd,START=1jan1986,
      END=31dec2022, filters=&repfilter, dsffilters=&repdsffilter);  
      
      
      %let repfilter=shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3) and not missing(beme) and beme>0; 
      %let repdsffilter=shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3);      
      %let g_suffix=full;
        
      %postform_portbeta(Day,vixholdbeta,keepport=1,betadata=vixbetaallstk, ds=0, betaname=beme, 
      dsname=vixbeta, portname=bmportd,START=1jan1986,
      END=31dec2022, filters=&repfilter, dsffilters=&repdsffilter);  
   
   
   
   
proc sql;
create table tmp
as select *, ret as exret
from storage.bmportd(where=(futdate<="31dec2022"d));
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

proc corr data= storage.mimicret; var dvix mimicret; run;


proc sort data=storage.bmportm1; by retdate; run;
proc transpose data=storage.bmportm1 out=bmportm1;
by retdate;
id port; 
var exret;
run;

proc sql;
create table fvixret
as select a.*, a.port1*b.port1+a.port2*b.port2+a.port3*b.port3+a.port4*b.port4+a.port5*b.port5 as mimicret
from bmportm1 a left join mimicloading b 
on a.retdate=b.monthend;
quit;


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

proc model data=vixportm1(where=(retdate<"31dec2000"d));
   by port;
   instruments mktrf hml smb mimicret;
   exret=b0+b1*mktrf+b2*hml+b3*smb+b4*mimicret;
   fit exret / gmm kernel=(bart,3,0) vardef=n;
   ods output ParameterEstimates=postfvixbeta  ResidSummary=fitout;
run; 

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