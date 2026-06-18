%macro vixbeta_ar_robust(beginyear, endyear);
%include "/home/ou/wangt657/mymacros/winsor.sas";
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
create table permrankdates
as select a.permno, intnx('month',a.date,0,'E') as rankdate, b.ret, intnx('month',b.date,0,'E') as date

from crsp_m(drop=ret where=(date>"&START"d and exchcd in (1 2 3) and shrcd in (10 11))) a 
left join crsp_m(where=(not missing(ret) and ret>=-1) keep=date ret permno) b 
on a.permno=b.permno
and 0<=intck('month',b.date,a.date)<=&maxlag;
quit;

proc sql;
create table permrankdates
as select a.*, b.mktrf, a.ret-b.rf as exret
from permrankdates a left join 
(select intnx('month',date,0,'E') as date, mktrf, rf from ff.factors_monthly where date>="&START2"d) b 
on a.date=b.date;
quit;

proc import dbms=csv datafile="&workpath/Data/Generated/vix_forecasts_ar1.csv" 
out=sprv replace;run;

proc sql;
create table permrankdates
as select a.*, b.vix_shock as rvsurp
from permrankdates a left join sprv b 
on a.date=b.forecast_month;
quit;


%winsor(permrankdates, permrankdates0, permno rankdate, exret
, winsor, 5 95);



data permrankdates; set permrankdates0;
if rvsurp<0 then rvneg=rvsurp; else rvneg=0; 
decay=exp(-log(2)/360*(rankdate-date));

/*
if mktrf>0 then do;
 if exret>4*mktrf then exret=4*mktrf;
 if exret<-2*mktrf then exret=-2*mktrf;
end;

else do;
 if exret<4*mktrf then exret=4*mktrf;
 if exret>-2*mktrf then exret=-2*mktrf;
end;
*/
run;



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
	    
	    proc reg data=permrankdates(where=(not missing (exret) 
        and not missing(mktrf) and not missing(rvsurp) and intck('month',date,rankdate)<&term)) 
        noprint edf tableout outest=rvbetaasym;
	      model exret=mktrf rvsurp rvneg;
	      by permno rankdate;	 
	       
	    run;

	data rvbetacoefm&term.(keep=rankdate permno rvbeta&term mktbeta&term nobs&term);
	set rvbeta;
	where _edf_>=&term.*5/6-3;	
	rvbeta&term.=rvsurp;
	mktbeta&term.=mktrf;	  
    nobs&term=_edf_+3;
	run;
	
	data rvbetacoefmasym&term.(keep=rankdate permno rvbetapos&term rvbetaneg&term);
	set rvbetaasym;
	where _edf_>=&term.*5/6-4;	
	rvbetapos&term.=rvsurp;
	rvbetaneg&term.=rvsurp+rvneg;  
	run;
	
	proc sql;
	create table rvbetacoefm&term.
	as select a.*, b.rvbetapos&term., b.rvbetaneg&term.
	from rvbetacoefm&term. a left join rvbetacoefmasym&term. b 
	on a.permno=b.permno
	and a.rankdate=b.rankdate;
	quit;
	
	proc sort data=rvbetacoefm&term; by rankdate permno; run;
	
    %if &i=1 %then %do;
	data storage.vixbetamonthrob;set rvbetacoefm&term; format rankdate yymmdd10.; run;
	%end;
	%else %do;
	data storage.vixbetamonthrob;
	merge storage.vixbetamonthrob rvbetacoefm&term;
	by rankdate permno;
	run;
	%end;
%end;


%let sfilter = (exchcd in (1 2 3) and shrcd in (10,11));
%let msfvars = permno date prc shrout;
%let msevars = exchcd shrcd;

%crspmerge(s=m,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

proc sql;
create table storage.vixbetamonthrob
as select distinct a.*, abs(b.prc*b.shrout) as meone, abs(b.prc) as filterprc, b.exchcd
from storage.vixbetamonthrob a left join (select *, intnx('month',date,0,'E') as monthend from crsp_m) b 
on a.permno=b.permno
and a.rankdate=b.monthend
order by a.rankdate, a.permno;
quit;



data storage.vixbetamonthrob;
set storage.vixbetamonthrob;
if 6<=month(rankdate) then compyear=year(rankdate); else compyear=year(rankdate)-1; 
run;


proc sql;
create table storage.vixbetamonthrob
as select distinct a.*, b.beme, b.me as compme, log(b.me/1000) as logme
from storage.vixbetamonthrob a left join storage.ffmebm b 
on a.permno=b.permno
and a.compyear=year(b.date);
quit;


proc sql;
create table storage.vixbetamonthrob
as select a.*, b.me20, b.beme20
from storage.vixbetamonthrob a left join storage.mebebreak b 
on a.compyear=year(b.date);
quit;

ods exclude none;
ods results;

PROC DATASETS LIB=work NOlist MEMTYPE=view kill;RUN; QUIT;
PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;

%mend;







