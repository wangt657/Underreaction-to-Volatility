%let beginyear0=1969; 
%let START=01JAN&beginyear0;  
%let END  =31DEC2022;
%let sfilter = (exchcd in (1 2 3) and shrcd in (10 11 12));
%let msfvars = permno date prc shrout;
%let msevars = exchcd shrcd;

%crspmerge(s=m,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

proc sql;
create table storage.varbetaall
as select distinct a.*, abs(b.prc*b.shrout) as meone, abs(b.prc) as filterprc, b.exchcd, b.shrcd
from storage.varbetaall a left join (select *, intnx('month',date,0,'E') as monthend from crsp_m) b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;

data storage.varbetaall; set storage.varbetaall; logme=log(meone); beme=meone; vixbeta=varbeta; compme=meone; run;

%stockreturns(0, 1, 1970, 2022,stkfilters=exchcd in (1 2 3)); 
 
%portrettable(varbeta, varbetaall, storage.vixout, ng=5, keepportret=1, portretname=vixportm, 
   begindate="1Jan1970"d,enddate="30Nov1985"d, nw=13, datafilter=shrcd in (10 11 12) and exchcd in (1 2 3),  
   betalist=varbeta, longterm=6, charnw=13,charvw=0, charwtvar=meone, shortversion=0, 
   vintage=2022,fvbsuffix=full,nwkernel=qs,msfretname=msfret,formfvixbeta=0);


%portrettable(varbeta, varbetaall, storage.vixout, ng=5, keepportret=1, portretname=vixportm, 
begindate='1Jan2001'd,enddate='30Nov2022'd, datafilter=filterprc>1 ,  
betalist=varbeta  mktbeta ,longterm=12, charnw=1);
   
   
%portrettable_factorzoo(varbeta, varbetaall, storage.alphas, ng=5, keepportret=0, portretname=vixportm, 
      begindate="1Jan1986"d,enddate="30Nov2022"d, datafilter=shrcd in (10 11 12) and exchcd in (1 2),  
      betalist=vixbeta,longterm=6, charnw=1,nw=13, nwkernel=qs, modellist=ff6 q bs6 m6, doublesort=0, 
      dsvar=meone, nds=5, shortversion=1, nhorizon=1, vw=1, vixposportname=vixpportfullmds1);


%portrettable_factorzoo(varbeta, varbetaall, storage.alphas, ng=5, keepportret=0, portretname=vixportm, 
      begindate="1Jan1986"d,enddate="30Nov2000"d, datafilter=shrcd in (10 11 12) and exchcd in (1 2),  
      betalist=vixbeta,longterm=6, charnw=1,nw=13, nwkernel=qs, modellist=ff6 q bs6 m6, doublesort=0, 
      dsvar=meone, nds=5, shortversion=1, nhorizon=1, vw=1, vixposportname=vixpportfullmds1);
        
        
%portrettable_factorzoo(varbeta, varbetaall, storage.alphas, ng=5, keepportret=0, portretname=vixportm, 
      begindate="1Jan2001"d,enddate="30Nov2022"d, datafilter=shrcd in (10 11 12) and exchcd in (1 2),  
      betalist=vixbeta,longterm=6, charnw=1,nw=13, nwkernel=qs, modellist=ff6 q bs6 m6, doublesort=0, 
      dsvar=meone, nds=5, shortversion=1, nhorizon=1, vw=1, vixposportname=vixpportfullmds1);

      
data dates;
set crsp.dsi;
where date>'1jan1986'd;
monthend=intnx('month',date,0,'E');
run;    

proc sql;
create table dates
as select distinct monthend, date, max(date) as mdate
from dates 
group by monthend;
quit;


proc sql;
create table dates
as select distinct monthend,  mdate, max(date) as m2date
from dates 
where date<mdate
group by monthend;
quit;

data dates; set dates; format mdate yymmdd10.; format m2date yymmdd10.; run;
  
proc sort data=cboe.cboe nodupkey out=cboe; by date; run;
data cboe; set cboe; if missing(vix) then vix=vxo; run;

proc sql;
create table cboe2
as select a.monthend, b.vix as vix, c.vix as vix2
from dates a left join cboe b 
on a.mdate=b.date
left join cboe c
on a.m2date=c.date;
quit;

proc sql;
create table cboe2
as select a.*, a.vix2-b.vix as dvix
from cboe2 a left join cboe2 b 
on intck('month',b.monthend, a.monthend)=1;
quit;

proc sql;
create table vixportm
as select a.*, b.dvix
from storage.vixportm1 a left join cboe2 b 
on b.monthend=a.rankdate;
quit;

proc sort data=vixportm; by port; run; 
data vixportm; set vixportm; if dvix>0 then dvixp=dvix; else dvixp=0;run;
 
proc model data=vixportm(where=(rankdate<'1jan2001'd));
   by port;
   instruments  dvix dvixp;
   ret=b0+b1*dvix+b2*dvixp;
   fit ret/ gmm kernel=(bart,2,0) vardef=n;
   ods output ParameterEstimates=estimates3  ResidSummary=fitout3;
run; 

proc model data=vixportm(where=(rankdate>'1jan2001'd));
   by port;
   instruments  dvix dvixp;
   ret=b0+b1*dvix+b2*dvixp;
   fit ret/ gmm kernel=(bart,2,0) vardef=n;
   ods output ParameterEstimates=estimates3  ResidSummary=fitout3;
run; 

proc sort data=garchvar; by monthend descending date; run;
proc sort data=garchvar nodupkey out=garchvarmonth; by monthend; run;
proc sql;
create table garchvarmonth 
as select a.monthend, a.cond_var-b.cond_var as dvar
from garchvarmonth a left join garchvarmonth b 
on intck('month',b.monthend,a.monthend)=1;
quit;
proc sql;
create table garchvarmonth
as select a.*, b.mktrf
from garchvarmonth a left join ff.factors_monthly b 
on intck('month',a.monthend,b.date)=0;
quit;


proc sql;
create table vixportm
as select a.*, b.dvar, b.mktrf as lagmkt
from storage.vixportm1 a left join garchvarmonth b 
on b.monthend=a.rankdate;
quit;

proc sort data=vixportm; by port; run; 
data vixportm; set vixportm; if dvar>0 then dvarp=dvar; else dvarp=0;run;
 
proc model data=vixportm(where=(rankdate>'1jan2001'd));
   by port;
   instruments  dvar dvarp lagmkt;
   ret=b0+b1*dvar+b2*dvarp+b3*lagmkt;
   fit ret/ gmm kernel=(bart,2,0) vardef=n;
   ods output ParameterEstimates=estimates3  ResidSummary=fitout3;
run;  

