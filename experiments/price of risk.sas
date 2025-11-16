libname storage '/scratch/ou/wangtong';

options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;

%let START=01JAN1986;  
%let END  =31DEC2022;
%let sfilter = (exchcd in (1 2 3) );
%let msfvars = permno date ret ;
%let msevars = exchcd shrcd;

%crspmerge(s=m,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

data storage.crsp_m; set crsp_m; lagmonthend=intnx('month',date,-1,'E'); run;



%macro priceofriskdata(repfilter, repdsffilter, portsuffix);
      
proc sort data=storage.vixbetaallstk; by rankdate; run;

proc rank data=storage.vixbetaallstk(where=(&repfilter)) groups=5 out=tmp;
by rankdate; 
var capmbeta;
ranks mktbetar;
run;

proc sort data=tmp; by rankdate mktbetar; run;

proc rank data=tmp groups=5 out=tmp;
by rankdate mktbetar; 
var vixbeta;
ranks vixbetar;
run;

proc sql;
create table tmp
as select a.*, b.ret
from tmp a left join storage.crsp_m b 
on a.permno=b.permno
and a.rankdate=b.lagmonthend;
run;

proc sort data=tmp; by rankdate mktbetar vixbetar; run;
proc means data=tmp noprint; by rankdate mktbetar vixbetar; var ret; weight meone; output out=storage.port25 mean=ret; run;


%portrettable(vixbeta, vixbetaallstk, storage.vixout, ng=5, keepportret=1, portretname=vixportm, 
      begindate="1Jan1986"d,enddate="30Nov2022"d, nw=13, datafilter=&repfilter,  
      betalist=beme logme, longterm=6, charnw=13,charvw=0, charwtvar=meone, shortversion=0, 
      vintage=2022,fvbsuffix=full,nwkernel=qs,msfretname=msfret);
    
%postform_portbeta(Day,vixholdbeta,keepport=1,betadata=vixbetaallstk, portname=vixportd,START=1jan1986,
      END=31dec2022, filters=&repfilter, dsffilters=&repdsffilter);     
      
%fvix(calbeta=1,endyear=2022,vintage=2022);


proc sql;
create table port25
as select a.*, b.mktrf, b.smb, b.hml, b.umd, a.ret-b.rf as exret
from storage.port25 a left join ff.factors_monthly b 
on intck('month',a.rankdate,b.date)=1;
quit;

proc sql;
create table port25
as select a.*, b.mimicret/100 as mimicret
from port25 a left join storage.fvixretmonthly b 
on intck('month',a.rankdate,b.retdate)=1;
quit;

proc sql;
create table port25
as select distinct a.*, b.mkt_rf as mktrf05,  
b.hml as hml05, b.smb as smb05
from port25 a left join storage.ff_2005 b
on intck('month',a.rankdate,b.monthend)=1;
quit;

data storage.port25&portsuffix;
set port25;
run;

%mend priceofriskdata;


%priceofriskdata(shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3), shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3), full);

%priceofriskdata(shrcd in (10 11) and  compme>me20 and filterprc>1, shrcd in (10 11), robust);

%priceofriskdata(shrcd in (10 11) and  compme>me20 and filterprc>1 and exchcd^=3, shrcd in (10 11) and exchcd^=3, nonas);


data storage.port25full; set storage.port25full; format rankdate yymmdd10.;run;
proc export data=storage.port25full(drop=_type_ _freq_) 
outfile="&workpath/tables/update2024/Dissection/priceofrisk_full.csv" dbms=csv replace; run;


data storage.port25robust; set storage.port25robust; format rankdate yymmdd10.;run;
proc export data=storage.port25robust(drop=_type_ _freq_) 
outfile="&workpath/tables/update2024/Dissection/priceofrisk_robust.csv" dbms=csv replace; run;


data storage.port25nonas; set storage.port25nonas; format rankdate yymmdd10.;run;
proc export data=storage.port25nonas(drop=_type_ _freq_) 
outfile="&workpath/tables/update2024/Dissection/priceofrisk_nonas.csv" dbms=csv replace; run;

/*

proc sort data=port25; by mktbetar vixbetar; run;
proc reg data=port25(where=(rankdate<'1jan2001'd)) outest=port25beta noprint;
by mktbetar vixbetar;
model exret=mktrf smb hml umd mimicret;
run;    

proc means data=port25(where=(rankdate<'1jan2001'd)) noprint; var exret; by mktbetar vixbetar; output out=port25ret mean=exret; run;

proc sql;
create table port25beta
as select a.*, b.exret as averet
from port25beta a left join port25ret b 
on a.mktbetar=b.mktbetar
and a.vixbetar=b.vixbetar;
quit;

proc reg data=port25beta; 
model averet=mktrf smb hml umd mimicret;
run;

*/