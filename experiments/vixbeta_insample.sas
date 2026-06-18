%macro vixbeta_insample(beginyear, endyear);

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

/*
%crspmerge(s=m,start=&START2., end=&END.,sfvars=&msfvars,sevars=&msevars);
*/

data crsp_m;
set crsp.msf_v2;
where "&START2."d<=mthcaldt<="&END."d
and ShareType='NS' 
and SecurityType='EQTY' 
and SecuritySubType='COM' 
and USIncFlg='Y' 
and issuertype in ('ACOR','CORP')
and primaryexch in ('N','A', 'Q') and
conditionaltype = 'RW' and
TradingStatusFlg = 'A';
prc=abs(mthprc);
date=mthcaldt;
ret=mthret;
exchcd=primaryexch;
me=abs(prc)*shrout;
lagmonthend=intnx('month',date,-1,'E');
monthend=intnx('month',date,0,'E');
keep permno date prc shrout ret exchcd lagmonthend monthend me;
run;


proc sort data=crsp_m nodupkey; by date permno; run;

proc sql;
create table permrankdates
as select a.permno, intnx('month',a.date,0,'E') as rankdate, b.ret, intnx('month',b.date,0,'E') as date
from crsp_m(keep=permno date ) a 
left join crsp_m(where=(not missing(ret) and ret>=-1) keep=date ret permno) b 
on a.permno=b.permno
and 0<=intck('month',b.date,a.date)<=&maxlag;
quit;/*where=(date>"&START"d and exchcd in (1 2 3) and shrcd in (10 11))*/

proc sql;
create table permrankdates
as select a.*, b.mktrf, a.ret-b.rf as exret
from permrankdates a left join 
(select intnx('month',date,0,'E') as date, mktrf, rf from ff.factors_monthly where date>="&START2"d) b 
on a.date=b.date;
quit;

data vix; set cboe.cboe; if missing(vix) then vix=vxo; monthend=intnx('month',date,0,'E'); 
keep date monthend vix; run;

proc sort data=vix; by monthend descending date; run;
proc sort data=vix nodupkey; by monthend ;run;
data vix; set vix; lagvix=lag(vix); run;

proc reg data=vix noprint; 
model vix=lagvix;
output out=vixsurp residual=rvsurp;
run;


proc sql;
create table permrankdates
as select a.*, b.rvsurp
from permrankdates a left join vixsurp b 
on a.date=b.monthend;
quit;

/*
%include "/home/ou/wangt657/mymacros/winsor.sas";
%winsor(permrankdates, permrankdates0, permno rankdate, exret
, winsor, 5 95);*/

data permrankdates; set permrankdates;
if rvsurp<0 then rvneg=rvsurp; else rvneg=0; 
run;

proc sort data=permrankdates; by permno rankdate; run;

%let term_list = 24 36;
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
	data storage.vixbetamonth;set rvbetacoefm&term; format rankdate yymmdd10.; run;
	%end;
	%else %do;
	data storage.vixbetamonth;
	merge storage.vixbetamonth rvbetacoefm&term;
	by rankdate permno;
	run;
	%end;
%end;

/*
%let sfilter = (exchcd in (1 2 3) and shrcd in (10,11));
%let msfvars = permno date prc shrout;
%let msevars = exchcd shrcd;

%crspmerge(s=m,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);
*/

proc sql;
create table storage.vixbetamonth
as select distinct a.*, abs(b.prc*b.shrout) as meone, abs(b.prc) as filterprc, b.exchcd
from storage.vixbetamonth a left join (select *, intnx('month',date,0,'E') as monthend from crsp_m) b 
on a.permno=b.permno
and a.rankdate=b.monthend
order by a.rankdate, a.permno;
quit;

proc sort data=crsp_m; by date; run;
proc univariate data=crsp_m(where=(exchcd='N')) noprint;
  class date;            /* Do this PROC for each DATE in the data set */
  var me;                  /* SIZE is the variable of interest           */
  output out=NYSE_BRKPOINTS  
    pctlpts = 20 /* Calc percentiles 0, 10, 20, ... 90         */
    pctlpre=me_            /* Vars to be named PCTL_0 PCTL_10 .. PCTL_100*/;
run;


proc sql;
create table storage.vixbetamonth
as select a.*, b.me_20
from storage.vixbetamonth a left join nyse_brkpoints b 
on intck('month',a.rankdate,b.date)=0;
quit;

/*
data storage.vixbetamonth;
set storage.vixbetamonth;
if 6<=month(rankdate) then compyear=year(rankdate); else compyear=year(rankdate)-1; 
run;


proc sql;
create table storage.vixbetamonth
as select distinct a.*, b.beme, b.me as compme, log(b.me/1000) as logme
from storage.vixbetamonth a left join storage.ffmebm b 
on a.permno=b.permno
and a.compyear=year(b.date);
quit;


proc sql;
create table storage.vixbetamonth
as select a.*, b.me20, b.beme20
from storage.vixbetamonth a left join storage.mebebreak b 
on a.compyear=year(b.date);
quit;
*/
ods exclude none;
ods results;

PROC DATASETS LIB=work NOlist MEMTYPE=view kill;RUN; QUIT;
PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;

%mend;







