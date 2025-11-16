%macro vixbeta_monthlyall(beginyear, endyear);

ods exclude all;
ods noresults;

options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;

%let beginyear0=%eval(&beginyear-5); 
%let START2=01JAN&beginyear0;  
%let START=01JAN&beginyear; 
%let END  =31DEC&endyear;

%let msfvars = permno date ret;
%let msevars = exchcd shrcd;


%crspmerge(s=m,start=&START2., end=&END.,sfvars=&msfvars,sevars=&msevars);

proc sort data=crsp_m nodupkey; by date permno; run;

proc sql;
create table permrankdates
as select a.permno, intnx('month',a.date,0,'E') as rankdate, b.ret, intnx('month',b.date,0,'E') as date, 
1/(intck('month',b.date,a.date)+1) as age, intnx('month',b.date,-1,'E') as lagdate
from crsp_m(drop=ret where=(date>"&START"d and exchcd in (1 2 3) and shrcd in (10 11))) a left join crsp_m(where=(not missing(ret) and ret>=-1) keep=date ret permno) b 
on a.permno=b.permno
and 0<=intck('month',b.date,a.date)<=59;
quit;

proc sql;
create table permrankdates
as select a.*, b.mktrf, a.ret-b.rf as exret
from permrankdates a left join 
(select intnx('month',date,0,'E') as date, mktrf, rf from ff.factors_monthly where date>="&START2"d) b 
on a.date=b.date;
quit;

proc sql;
create table permrankdates
as select a.*, b.rvsurp
from permrankdates a left join storage.rvpred b 
on a.lagdate=b.monthend;
quit;

proc sql;
create table permrankdates
as select a.*, b.dvixrt as dvix
from permrankdates a left join storage.vixeom b 
on a.lagdate=b.monthend
order by a.permno, a.rankdate;
quit;



%do i=1 %to 1;
        %let term=%scan(36, &i, " ");
        
        proc reg data=permrankdates(where=(date>'1jan1988'd and not missing (exret) and not missing(mktrf) and not missing(rvsurp) and intck('month',date,rankdate)<&term)) noprint edf tableout outest=rvbeta;
	      model exret=mktrf rvsurp;
	      by permno rankdate;
	      
	run;
	
	  proc reg data=permrankdates(where=(date>'1jan1988'd and not missing (exret) and not missing(mktrf) and not missing(rvsurp) and intck('month',date,rankdate)<&term)) noprint edf tableout outest=rvbetaw;
	      model exret=mktrf dvix;
	      by permno rankdate;	     
	run;
	
	data vixbetacoef;
	merge rvbeta(where=(_type_="PARMS") keep=permno rankdate rvsurp _type_ _edf_) 
	rvbetaw(where=(_type_="PARMS") keep=permno rankdate dvix _type_ rename=(dvix=rvsurpw));
	by permno rankdate;
	run;
	
	data vixbetavar;
	merge rvbeta(where=(_type_="STDERR") keep=permno rankdate rvsurp _type_) 
	rvbetaw(where=(_type_="STDERR") keep=permno rankdate dvix _type_ rename=(dvix=rvsurpw));
	by permno rankdate;
	run;
	
	data vixbetavar;
	set vixbetavar;
	rvsurperr=rvsurp**2;
	rvsurpwerr=rvsurpw**2;
	keep permno rankdate rvsurperr rvsurpwerr;
	run;
	
	proc sql;
	create table vixbetacoef
	as select a.*, 1/b.rvsurperr as rvsurperr, 1/b.rvsurpwerr as rvsurpwerr
	from vixbetacoef a left join vixbetavar b
	on a.permno=b.permno
	and a.rankdate=b.rankdate;
	quit;
	
	proc sql;
	create table rankdatelist
	as select distinct rankdate
	from vixbetacoef;
	quit;
	
	proc sql;
	create table rankdatelist
	as select distinct a.rankdate, mean(b.rvsurp) as meanrvsurp, var(b.rvsurp) as varrvsurp,
	mean(b.rvsurpw) as meanrvsurpw, var(b.rvsurpw) as varrvsurpw
	from rankdatelist a left join vixbetacoef(where=(_edf_>=&term.*5/6-3)) b
	on b.rankdate=a.rankdate
	group by a.rankdate;
	quit;
	
	proc sql;
	create table vixbetacoef 
	as select a.*, 
	b.meanrvsurp, 1/b.varrvsurp as varrvsurp, 
	b.meanrvsurpw, 1/b.varrvsurpw as varrvsurpw 
	from vixbetacoef a left join rankdatelist b
	on a.rankdate=b.rankdate;
	quit;
	
	data vixbetacoefm&term.(keep=rankdate permno rvbeta&term vixbeta&term rvbetaraw&term vixbetaraw&term nobs&term);
	
	set vixbetacoef;
	where _edf_>=&term.*5/6-3;
	
	rvbeta&term.=rvsurp*rvsurperr/(rvsurperr+varrvsurp)+meanrvsurp*varrvsurp/(rvsurperr+varrvsurp);
	vixbeta&term.=rvsurpw*rvsurpwerr/(rvsurpwerr+varrvsurpw)+meanrvsurpw*varrvsurpw/(rvsurpwerr+varrvsurpw);
		
	rvbetaraw&term.=rvsurp;
        vixbetaraw&term.=rvsurpw;
        
        nobs&term=_edf_+3;
        
	run;
	
	proc sort data=vixbetacoefm&term; by rankdate permno; run;
	
        %if &i=1 %then %do;
	data storage.vixbetamonthly;set vixbetacoefm&term; format rankdate yymmdd10.; run;
	%end;
	%else %do;
	data storage.vixbetamonthly;
	merge storage.vixbetamonthly vixbetacoefm&term;
	by rankdate permno;
	run;
	%end;
%end;


%let sfilter = (exchcd in (1 2 3) and shrcd in (10,11));
%let msfvars = permno date prc shrout;
%let msevars = exchcd shrcd;

%crspmerge(s=m,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

proc sql;
create table storage.vixbetamonthly
as select distinct a.*, abs(b.prc*b.shrout) as meone, abs(b.prc) as filterprc, b.exchcd
from storage.vixbetamonthly a left join (select *, intnx('month',date,0,'E') as monthend from crsp_m) b 
on a.permno=b.permno
and a.rankdate=b.monthend
order by a.rankdate, a.permno;
quit;



ods exclude none;
ods results;

PROC DATASETS LIB=work NOlist MEMTYPE=view kill;RUN; QUIT;
PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;

%mend;







