%macro vixbeta_ar_qtr(beginyear, endyear);

ods exclude all;
ods noresults;

options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;

%let beginyear0=%eval(&beginyear-5); 
%let START2=01JAN&beginyear0;  
%let START=01JAN&beginyear; 
%let END  =31DEC&endyear;
%let maxlag=40;

%let msfvars = permno date ret;
%let msevars = exchcd shrcd;


%crspmerge(s=m,start=&START2., end=&END.,sfvars=&msfvars,sevars=&msevars);

proc sort data=crsp_m nodupkey; by date permno; run;

proc sql;
create table crsp_q
as select distinct a.*, exp(sum(log(1+b.ret)))-1 as ret, count(b.date) as nday
from crsp_m(keep=permno date) a left join crsp_m(where=(not missing(ret) and ret>=-1) keep=permno date ret) b 
on
a.permno=b.permno
and intck('month',b.date,a.date) in (0 1 2)
group by a.permno,a.date;
quit;
 
proc sql;
create table permrankdates
as select a.permno, intnx('month',a.date,0,'E') as rankdate, b.ret, intnx('month',b.date,0,'E') as date
from crsp_m(drop=ret where=(date>"&START"d and exchcd in (1 2 3) and shrcd in (10 11))) a 
left join crsp_q(where=(nday=3)) b 
on a.permno=b.permno
and 0<=intck('month',b.date,a.date)<=&maxlag;
quit;

proc sql;
create table factors_qtr
as select distinct intnx('month',a.date,0,'E') as date, exp(sum(log(1+b.mktrf+b.rf)))-1 as mkt,
exp(sum(log(1+b.rf)))-1 as rf
from ff.factors_monthly(where=(date>="&START2"d)) a left join ff.factors_monthly(where=(date>="&START2"d-50)) b 
on intck('month',b.date,a.date) in (0 1 2)
group by a.date;
quit;
 
proc sql;
create table permrankdates
as select a.*, b.mkt-b.rf as mktrf, a.ret-b.rf as exret
from permrankdates a left join factors_qtr b 
on a.date=b.date;
quit;

data permrankdates; set permrankdates;
 

if mktrf>0 then do;
 if exret>4*mktrf then exret=4*mktrf;
 if exret<-2*mktrf then exret=-2*mktrf;
end;

else do;
 if exret<4*mktrf then exret=4*mktrf;
 if exret>-2*mktrf then exret=-2*mktrf;
end;

run;

proc import dbms=csv datafile="&workpath/Data/Generated/vix_forecasts_q_ar1.csv" 
out=sprv replace;run;

proc sql;
create table permrankdates
as select a.*, b.vix_shock_level as rvsurp
from permrankdates a left join sprv b 
on a.date=b.forecast_target_month;
quit;

proc sort data=permrankdates; by permno rankdate; run;

%let term_list = 36;
%let num_items = %sysfunc(countw(&term_list)); /* Counts the number of items */

%do i=1 %to &num_items;
        %let term=%scan(&term_list, &i, " ");
        
        proc reg data=permrankdates(where=(not missing (exret) 
        and not missing(mktrf) and not missing(rvsurp) and intck('month',date,rankdate)<&term)) 
        noprint edf tableout outest=rvbeta;
	      model exret=mktrf rvsurp;
	      by permno rankdate;	      
	    run;

	data rvbetacoefm&term.(keep=rankdate permno rvbeta&term mktbeta&term nobs&term);
	set rvbeta;
	where _edf_>=&term.*5/6-3;	
	rvbeta&term.=rvsurp;
	mktbeta&term.=mktrf;	  
    nobs&term=_edf_+3;
	run;
	
	proc sort data=rvbetacoefm&term; by rankdate permno; run;
	
    %if &i=1 %then %do;
	data storage.vixbetamonthq;set rvbetacoefm&term; format rankdate yymmdd10.; run;
	%end;
	%else %do;
	data storage.vixbetamonthq;
	merge storage.vixbetamonthq rvbetacoefm&term;
	by rankdate permno;
	run;
	%end;
%end;


%let sfilter = (exchcd in (1 2 3) and shrcd in (10,11));
%let msfvars = permno date prc shrout;
%let msevars = exchcd shrcd;

%crspmerge(s=m,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

proc sql;
create table storage.vixbetamonthq
as select distinct a.*, abs(b.prc*b.shrout) as meone, abs(b.prc) as filterprc, b.exchcd
from storage.vixbetamonthq a left join (select *, intnx('month',date,0,'E') as monthend from crsp_m) b 
on a.permno=b.permno
and a.rankdate=b.monthend
order by a.rankdate, a.permno;
quit;



data storage.vixbetamonthq;
set storage.vixbetamonthq;
if 6<=month(rankdate) then compyear=year(rankdate); else compyear=year(rankdate)-1; 
run;


proc sql;
create table storage.vixbetamonthq
as select distinct a.*, b.beme, b.me as compme, log(b.me/1000) as logme
from storage.vixbetamonthq a left join storage.ffmebm b 
on a.permno=b.permno
and a.compyear=year(b.date);
quit;


proc sql;
create table storage.vixbetamonthq
as select a.*, b.me20, b.beme20
from storage.vixbetamonthq a left join storage.mebebreak b 
on a.compyear=year(b.date);
quit;

ods exclude none;
ods results;

PROC DATASETS LIB=work NOlist MEMTYPE=view kill;RUN; QUIT;
PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;

%mend;







