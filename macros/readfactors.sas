%macro readfactorzoo; 
       
proc import dbms=csv datafile="&workpath/Data/q5_factors_monthly_2023.csv" 
out=storage.q5 replace;run;

data storage.q5(drop=month year); set storage.q5; 
monthend=intnx('month',mdy(month,1,year),0,'E');
format monthend yymmdd10.;
run;
   
proc import dbms=csv datafile="&workpath/Data/q5_factors_daily_2023.csv" 
out=storage.q5day replace;run;

data storage.q5day; set storage.q5day(rename=(date=numeric_date)); 
  /* Step 1: Convert numeric YYYYMMDD to character */
    char_date = put(numeric_date, 8.);
    /* Step 2: Convert character to SAS date value */
    date = input(char_date, yymmdd8.);
    /* Step 3: Apply a readable date format */
    format date date9.;
    /* Drop the intermediate character variable */
    drop char_date numeric_date ;
run;


        
proc import dbms=csv datafile="&workpath/Data/HML_devil.csv" 
out=storage.hmldevildaily replace;run;

data storage.hmldevildaily; set storage.hmldevildaily;
 monthend=intnx('month',date,0,'E'); 
 format monthend yymmdd10.;
 run;


proc sql;
create table storage.hmldevil
as select monthend, 100*(exp(sum(log(1+hml_devil)))-1) as hml_devil
from storage.hmldevildaily
group by monthend;
quit;


       
proc import dbms=csv datafile="&workpath/Data/M4.csv" 
out=storage.m4 replace;run;

data storage.m4(drop=yyyymm); set storage.m4;
mgmt=mgmt*100;
perf=perf*100;
monthend=intnx('month', mdy(mod(yyyymm,100),1,int(yyyymm/100))  ,0,'E');
format monthend yymmdd10.;
run;
     
proc import dbms=csv datafile="&workpath/Data/DHS factors.csv" 
out=storage.dhs replace;run;

data storage.dhs(drop=date); set storage.dhs;
monthend=intnx('month', mdy(mod(date,100),1,int(date/100))  ,0,'E');
format monthend yymmdd10.;
run;

 
proc import dbms=csv datafile="&workpath/Data/DHS factors daily.csv" 
out=storage.dhsday(keep=date fin pead) replace;run;



proc import dbms=csv datafile="&workpath/Data/misp_mgmt.csv" 
out=storage.misp_mgmt replace; run;

proc import dbms=csv datafile="&workpath/Data/misp_perf.csv" 
out=storage.misp_perf replace; run;
    
    
data storage.m4rep;
merge storage.misp_mgmt(keep=date ret rename=(ret=mgmt)) storage.misp_perf(keep=date ret rename=(ret=perf));
by date;
monthend=intnx('month',date,0,'E');
mgmt=mgmt*100;
perf=perf*100;
format monthend yymmdd10.;
drop date; 
run;


proc import dbms=csv datafile="&workpath/Data/mispricing_mgmt_daily.csv" 
out=storage.misp_mgmt_day replace; run;

proc import dbms=csv datafile="&workpath/Data/mispricing_perf_daily.csv" 
out=storage.misp_perf_day replace; run;

data storage.m4day;
merge  storage.misp_mgmt_day(keep=date ret rename=(ret=mgmt)) storage.misp_perf_day(keep=date ret rename=(ret=perf));
by date;
run;


proc sort data=storage.m4rep(where=(monthend>'1jan1960'd)); by monthend; run;
proc sort data=storage.dhs; by monthend; run;
proc sort data=storage.m4; by monthend; run;
proc sort data=storage.hmldevil; by monthend; run;
proc sort data=storage.q5; by monthend; run;

data storage.m4rep;
set storage.m4(keep=perf mgmt monthend)
storage.m4rep(where=(monthend>'1jan2017'd));
run;

data storage.factorzoo;
merge storage.dhs storage.m4rep storage.hmldevil storage.q5; 
by monthend;
drop mktrf smb rf r_f;
run;

     
proc import dbms=csv datafile="&workpath/Data/FF_2005.csv" 
out=storage.ff_2005 replace;run;

data storage.ff_2005;
set storage.ff_2005;
monthend=intnx('month', mdy(mod(yyyymm,100),1,int(yyyymm/100))  ,0,'E');
format monthend yymmdd10.;
run;

proc import dbms=csv datafile="&workpath/Data/F-F_Research_Data_5_Factors_daily.CSV" 
out=storage.ff5f_day replace;run;


data storage.ff5f_day; set storage.ff5f_day(rename=(date=numeric_date)); 
  /* Step 1: Convert numeric YYYYMMDD to character */
    char_date = put(numeric_date, 8.);
    /* Step 2: Convert character to SAS date value */
    date = input(char_date, yymmdd8.);
    /* Step 3: Apply a readable date format */
    format date date9.;
    /* Drop the intermediate character variable */
    drop char_date numeric_date ;
run;



%mend  readfactorzoo;