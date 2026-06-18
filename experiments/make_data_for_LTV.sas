
libname storage '/scratch/ou/wangtong';
%let workpath=/home/ou/wangt657/Underreaction to volatility;
      
data spxprc; set storage.spxprc; keep date expdate strike 
call_ask call_bid put_ask put_bid call_iv put_iv spindex put_open; run;

proc sql;
create table spxprc
as select a.*, b.rf
from spxprc a left join ff.factors_daily b 
on a.date=b.date;
quit;

data spxprc; set spxprc; 
where expdate-date<60 ; 
rf=(1+rf)**252-1;
format expdate yymmdd10.;
run;
*and put_open>0 and strike/spindex>0.6;

proc sql;
create table sp
as select distinct date, spindex
from spxprc;
quit;

data cboe; set cboe.cboe; keep date vix; run;
proc sort data=cboe nodupkey; by date; run;

proc sql;
create table cboe
as select a.*, b.spindex
from cboe a left join sp b 
on a.date=b.date;
quit;

proc sql;
create table spxprc
as select a.*, b.vix/100 as vix
from spxprc a left join cboe b 
on a.date=b.date;
quit;

data spxprc; set spxprc;
if missing(call_iv) or call_iv>vix then call_iv=vix;
if missing(put_iv) or put_iv>vix then put_iv=vix;
run;

proc export data=spxprc outfile="&workpath/Python/Output/spx_options_panel_vix.csv"
 dbms=csv replace; run;

PROC IMPORT OUT=LTV
    DATAFILE="&workpath/Python/Output/LTV_out.csv" 
    DBMS=CSV 
    REPLACE;
    GETNAMES=YES; 
RUN;

PROC IMPORT OUT=LTV_cboe
    DATAFILE="&workpath/Python/Output/ltv_date_close.csv" 
    DBMS=CSV 
    REPLACE;
    GETNAMES=YES; 
RUN;

data storage.ltv; set ltv(where=(date<'1jan2006'd)) ltv_cboe(rename=(close=ltv)); run;

proc sql;
create table sp
as select distinct date, spindex
from spxprc;
quit;

data cboe; set cboe.cboe; keep date vix; run;
proc sort data=cboe nodupkey; by date; run;

proc sql;
create table cboe
as select a.*, b.spindex
from cboe a left join sp b 
on a.date=b.date;
quit;

proc export data=cboe(where=(not missing(spindex))) outfile="&workpath/Python/Output/sp_vix.csv"
 dbms=csv replace; run;
