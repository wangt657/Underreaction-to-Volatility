%macro readdata;
proc import dbms=csv datafile="&workpath/Data/SPX_RV_Clean.csv" 
out=storage.spxrv replace;run;

data storage.spxrv; 
set storage.spxrv; 
date=mdy(month,day,year);
rv=rv5; 
format date yymmdd10.; 
keep date rv; 
run;

data storage.spxrv(drop=lagrv);
set storage.spxrv;
retain lagrv;
if rv=. then rv=lagrv;
lagrv=rv;
run; 

data dates;
set crsp.dsi;
where '31dec2022'd>=date>='1jan1986'd;
ind=_n_;
monthend=intnx('month',date,0,'E');
keep ind date monthend;
run;

proc sql;
create table eomdates
as select *
from dates 
group by monthend
having date=max(date);
quit;

proc sql;
create table storage.spxrv
as select a.*
from storage.spxrv a, dates b 
where a.date=b.date;
quit;

data rvearly;
set ff.factors_daily;
where '1jan1986'd<=date<'1jan1996'd;
keep date rv;
rv=(mktrf+rf)**2;
run;

data rv2022;
set ff.factors_daily;
where '13dec2021'd<date<'1jan2023'd;
keep date rv;
rv=(mktrf+rf)**2;
run;

data storage.spxrv;
set rvearly storage.spxrv rv2022;
monthend=intnx('month',date,0,'E');
run;

proc import dbms=csv datafile="&workpath/Data/FF_5factors.csv" 
out=storage.ff5f replace; run;

data storage.ff5f; set storage.ff5f; monthend=intnx('month',mdy(mod(yyyymm,100),1,int(yyyymm/100)),0,'E'); 
format monthend yymmdd10.; run;


proc import dbms=csv datafile="&workpath/Data/Giglio_VarianceSwap.csv" 
out=storage.vswap replace; run;

data storage.vswap; set storage.vswap; monthend=intnx('month',mdy(mod(yyyymm,100),1,int(yyyymm/100)),0,'E'); 
format monthend yymmdd10.; run;


proc import dbms=csv datafile="&workpath/Data/BDBG_vix.csv" 
out=storage.earlyvix replace; run;

data storage.earlyvix; set storage.earlyvix; 
monthend=intnx('month',mdy(mod(dates,100),1,int(dates/100)),0,'E'); 
vix=vix1;
drop vix1;
format monthend yymmdd10.; run;



proc import dbms=csv datafile="/home/ou/wangt657/data/Raw/disagree_macro.csv" 
out=storage.disagree_macro replace;run;

proc import dbms=xlsx datafile="/home/ou/wangt657/data/Raw/Risk_Aversion_BEX.xlsx" 
out=storage.ra_bex replace;run;

data storage.ra_bex;
set storage.ra_bex;
monthend=intnx('month',mdy(mod(yyyymm,100),1,int(yyyymm/100)) ,0,'E');
format monthend yymmdd10.;
run;

proc import dbms=csv datafile="/home/ou/wangt657/data/Raw/49_Industry_Portfolios_Daily.csv" 
out=storage.ff49ind replace;run;

data storage.ff49ind; set storage.ff49ind; 
date=mdy(int(mod(yyyymmdd,10000)/100),mod(mod(yyyymmdd,10000),100),int(yyyymmdd/10000));
format date yymmdd10.;
run;

proc transpose data=storage.ff49ind(drop=yyyymmdd) out=storage.ff49ind(where=(ret^=-99.99) rename=(COL1=ret)) name=industry;
by date;
run;

proc import dbms=csv datafile="&workpath/Data/betas.csv" 
out=storage.beta_welch replace;run;

data storage.beta_welch;
set storage.beta_welch;
where _____n>=300;
rankdate=mdy(int(mod(_yyyymmdd,10000)/100),mod(mod(_yyyymmdd,10000),100),int(_yyyymmdd/10000));
rankdate=intnx('month',rankdate,0,'E');
format rankdate yymmdd10.;
mktbeta=_bswa32;
keep permno rankdate mktbeta; 
run;

%welchbeta(startyear=2022, endyear=2022);

data tmp; set storage.welchbetaadd(where=(year(rankdate)=2022 and _edf_>=302)); run;

data storage.beta_welch(where=(rankdate>'1jan1980'd));
set storage.beta_welch
tmp;
keep permno rankdate mktbeta;
run;

proc export data=crspa.dsp500(where=(caldt>='1jan1986'd)) outfile="&workpath/Data/spret.xlsx" dbms=xlsx replace; run;


proc import dbms=csv datafile="&workpath/Data/MI.csv" 
out=storage.mi replace;run;


proc import dbms=csv datafile="/home/ou/wangt657/data/Martin_sentiment.csv" 
out=storage.martin_sentiment replace;run;


proc import dbms=xlsx datafile="/home/ou/wangt657/data/Raw/bwsentiment.xlsx" 
out=storage.bwsentiment replace;run;

data storage.bwsentiment;
set storage.bwsentiment;
monthenddate=intnx('month', mdy(mod(yearmo,100),1,int(yearmo/100))  ,0,'E');
format monthenddate yymmdd10.;
run;

        data STORAGE.GWPREDICTORSQTR    ;
              %let _EFIERR_ = 0; /* set the ERROR detection macro variable */
              infile
         '/home/ou/wangt657/data/Raw/GWPredictorData2023_Quarterly.csv'
         delimiter = ',' MISSOVER DSD lrecl=32767 firstobs=2 ;
                 informat yyyyq best32. ;
                 informat Index best32. ;
                 informat D12 best32. ;
                 informat E12 best32. ;
                 informat b_m best32. ;
                 informat tbl best32. ;
                 informat AAA best32. ;
                 informat BAA best32. ;
                 informat lty best32. ;
                 informat cay best32. ;
                 informat ntis best32. ;
                 informat Rfree best32. ;
                 informat infl best32. ;
                 informat ltr best32. ;
                informat corpr best32. ;
                informat svar best32. ;
                informat csp best32. ;
                informat ik best32. ;
                informat CRSP_SPvw best32. ;
                informat CRSP_SPvwx best32. ;
                informat D3 best32. ;
                informat E3 best32. ;
                format yyyyq best12. ;
                format Index best12. ;
               format D12 best12. ;
                format E12 best12. ;
                format b_m best32. ;
                format tbl best32. ;
                format AAA best32. ;
                format BAA best32. ;
                format lty best32. ;
                format cay best32. ;
                format ntis best32. ;
                format Rfree best32. ;
                format infl best32. ;
                format ltr best32. ;
                format corpr best32. ;
                format svar best32. ;
                format csp best32. ;
                format ik best32. ;
                format CRSP_SPvw best32. ;
                format CRSP_SPvwx best32. ;
                format D3 best32. ;
                format E3 best32. ;
             input
                         yyyyq
                         Index
                         D12
                         E12
                         b_m  
                         tbl  
                         AAA  
                         BAA  
                         lty  
                         cay  
                         ntis  
                         Rfree  
                         infl  
                         ltr  
                         corpr  
                         svar  
                         csp  
                         ik  
                         CRSP_SPvw  
                         CRSP_SPvwx  
                         D3  
                         E3  
             ;
             if _ERROR_ then call symputx('_EFIERR_',1);  
            run;
            
            data storage.gwpredictorsqtr;
            set storage.gwpredictorsqtr;
            qenddate=mdy(mod(yyyyq,10)*3,1,int(yyyyq/10));
            format qenddate yymmdd10.;
            run;
            
            
            
            
   data STORAGE.GWPREDICTORSMONTHLY;
   %let _EFIERR_ = 0; /* set the ERROR detection macro variable */
   infile '/home/ou/wangt657/data/Raw/GWPredictorData2023_Monthly.csv'
      delimiter = ',' MISSOVER DSD lrecl=32767 firstobs=2;
   informat yyyymm best32.;
   informat Index comma32.;
   informat D12 best32.;
   informat E12 best32.;
   informat b_m best32.;
   informat tbl best32.;
   informat AAA best32.;
   informat BAA best32.;
   informat lty best32.;
   informat ntis best32.;
   informat Rfree best32.;
   informat infl best32.;
   informat ltr best32.;
   informat corpr best32.;
   informat svar best32.;
   informat csp best32.;
   informat CRSP_SPvw best32.;
   informat CRSP_SPvwx best32.;
   format yyyymm best32.;
   format Index comma32.;
   format D12 best32.;
   format E12 best32.;
   format b_m best32.;
   format tbl best32.;
   format AAA best32.;
   format BAA best32.;
   format lty best32.;
   format ntis best32.;
   format Rfree best32.;
   format infl best32.;
   format ltr best32.;
   format corpr best32.;
   format svar best32.;
   format csp best32.;
   format CRSP_SPvw best32.;
   format CRSP_SPvwx best32.;
   input
      yyyymm
      Index
      D12
      E12
      b_m
      tbl
      AAA
      BAA
      lty
      ntis
      Rfree
      infl
      ltr
      corpr
      svar
      csp
      CRSP_SPvw
      CRSP_SPvwx;
   if _ERROR_ then call symputx('_EFIERR_',1); /* set ERROR detection macro variable */
run;

data STORAGE.GWPREDICTORSMONTHLY;
set STORAGE.GWPREDICTORSMONTHLY;
monthenddate=intnx('month',mdy(mod(yyyymm,100), 1, int(yyyymm/100)),0,'E');
format monthenddate yymmdd10.;
run;

proc sort data=STORAGE.GWPREDICTORSMONTHLY; by monthenddate; run;

data STORAGE.GWPREDICTORSMONTHLY;
set STORAGE.GWPREDICTORSMONTHLY;
dp=log(D12)-log(index);
ep=log(E12)-log(index);
dy=log(D12)-log(lag12(index));
tms=ltr-tbl;
dfy=BAA-AAA;
dfr=AAA-lty;
run;


proc sql;
create table storage.spxprc
as select a.*, b.spindx as spindex
from storage.spxprc a left join crspa.dsp500(where=(caldt>='1jan1996'd)) b
on a.date=b.caldt;
quit;


proc import dbms=csv datafile="/home/ou/wangt657/Underreaction to volatility/Python/correlations_june.csv" 
out=corr_june replace;run;

proc import dbms=csv datafile="/home/ou/wangt657/Underreaction to volatility/Python/correlations_march.csv" 
out=corr_mar replace;run;

data allcorr;
set corr_june corr_mar;
run;

proc sort data=allcorr;
    by date permno1 descending correlation;
run;

data allcorr10(drop=count);
    set allcorr;
    by date permno1;
    if first.permno1 then count=0;
    count+1;
    if count=11 then do; permno2=permno1; correlation=1; end;
    if count <= 11;
run;

data storage.corrtop10;
set allcorr10;
qend=intnx('qtr',date,0,'E');
format qend yymmdd10.;
run;

proc import datafile="/home/ou/wangt657/data/VRPtable.txt"
            out=storage.vrpdata
            dbms=dlm
            replace;
   delimiter=' ';
   getnames=yes;
run;

proc import dbms=csv datafile="/home/ou/wangt657/data/VRPtable.csv" 
out=storage.vrp replace;run;

/*
proc import dbms=csv datafile="&workpath/Data/VRPtable.csv" 
out=storage.vrp replace;run;
*/
data storage.vrp; set storage.vrp; monthend=intnx('month', mdy(month,1,year), 0,'E'); format monthend yymmdd10.; run;
data storage.vrp; set storage.vrp; lagevrp=lag(evrp); run;


proc import dbms=csv datafile="/home/ou/wangt657/data/FFmebm6_daily.csv" 
out=storage.ffmebm6daily replace;run;

data storage.ffmebm6daily; 
set storage.ffmebm6daily(rename=(date=numeric_date small_lobm=sbm1 me1_bm2=sbm2 small_hibm=sbm3 big_lobm=lbm1 me2_bm2=lbm2 big_hibm=lbm3)); 
  
    char_date = put(numeric_date, 8.);
    date = input(char_date, yymmdd8.);
    format date date9.;
    
    drop char_date numeric_date ;
run;


proc import dbms=csv datafile="/home/ou/wangt657/data/FFmebm6.csv" 
out=storage.ffmebm6 replace;run;

data storage.ffmebm6; 
set storage.ffmebm6(rename=(small_lobm=sbm1 me1_bm2=sbm2 small_hibm=sbm3 big_lobm=lbm1 me2_bm2=lbm2 big_hibm=lbm3)); 
  
    date = intnx('month', input(put(yyyymm, 6.), yymmn6.), 0, 'e');
    format date date9.;
    
   
run;

proc sort data=storage.ffmebm6;  by date; run;



data storage.GWPREDICTORS;
    %let _EFIERR_ = 0; /* set the ERROR detection macro variable */
    
    infile '/home/ou/wangt657/Underreaction to volatility/Data/GW_Data2023_Monthly.csv'
           delimiter = ',' 
           MISSOVER 
           DSD
           lrecl=32767 
           firstobs=2;
    
    informat yyyymm 8.;
    informat tchi   best32.;
    informat shtint best32.;
    informat tby    best32.;
    informat lty    best32.;
    informat tms    best32.;
    informat pce    best32.;
    informat crdstd best32.;
    informat i_k    best32.;
    informat accrul best32.;
    informat gpce   best32.;
    informat eqis   best32.;
    
    format yyyymm 8.;
    format tchi   best12.;
    format shtint best12.;
    format tby    best12.;
    format lty    best12.;
    format tms    best12.;
    format pce    best12.;
    format crdstd best12.;
    format i_k    best12.;
    format accrul best12.;
    format gpce   best12.;
    format eqis   best12.;
    
    input 
         yyyymm 
         tchi 
         shtint 
         tby 
         lty 
         tms 
         pce 
         crdstd 
         i_k 
         accrul 
         gpce 
         eqis;
    
    /* Compute monthend: last day of the month indicated by yyyymm.
       We assume yyyymm is in YYYYMM format. */
    monthend = intnx('month', input(cats(put(yyyymm, z6.), '01'), yymmdd8.), 0, 'end');
    format monthend date9.;
    
    if _ERROR_ then call symputx('_EFIERR_',1);
    drop yyyymm;
run;

proc import dbms=xlsx datafile="/home/ou/wangt657/Underreaction to volatility/Data/KSDataFinal_Web.xlsx" 
out=storage.goodbadvrp replace;run;

data storage.goodbadvrp; set storage.goodbadvrp; monthend=intnx('month',date,0,'E'); run;

PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;

PROC DATASETS LIB=work NOlist MEMTYPE=view kill;RUN; QUIT;


%mend;

