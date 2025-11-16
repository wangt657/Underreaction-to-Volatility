%macro mktbeta_daily(beginyear, endyear,T=365, NMIN=17, nm=11, term=3);
libname storage '/scratch/ou/wangtong';
ods exclude all;
ods noresults;

options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;

%let beginyear0=%eval(&beginyear-1); 
%let START2=01JAN&beginyear0;  
%let START=01JAN&beginyear; 
%let END  =31DEC&endyear;

%let sfilter = (exchcd in (1 2 3) and shrcd in (10,11));
%let msfvars = permno date;
%let msevars = exchcd shrcd;

%crspmerge(s=m,start=&START, end=&END.,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

proc sort data=crsp_m; by permno date; run;

data firstandlastdates;
     set crsp_m(keep=permno date);
	 where "&START."D<=date<="&END."D;
     by permno date; 
     retain firstdate;
     date=intnx('month', date, 0, 'E');
     if first.permno then firstdate=date;
     if last.permno then do;
         lastdate=date;
	 output;
     end;
	 format firstdate yymmdd10. lastdate yymmdd10.;
 run;

  /* Fill in all the month ends between the first and the last date; */
data permnosrankdates(drop=firstdate lastdate rename=(date=rankdate));
      set firstandlastdates;
      date=firstdate;
      do while(date<=lastdate);
         output;
	 date=intnx('month', date, 1, 'E');
      end;
run;

 /* Obtain all lagged dates for each month end*/
data permnosrankdates(drop=i);
     set permnosrankdates;
     date=rankdate;
     i=1;
     do while(i<=&T);
         output;
         date=date-1;
	 i=i+1;
     end;
	 format date yymmdd10.;
run;

proc sql;
delete from permnosrankdates
where intck('month',date,rankdate)>&nm;
quit;

proc sql;
create table permnosrankdates
as select a.*
from permnosrankdates a, (select date from crsp.dsi where  "&START2"d<=date<="&END"d) b 
where a.date=b.date;
quit;

%let msfvars = permno date ret;

%crspmerge(s=d,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

proc sql;
create table _crsp2
as select a.*, intnx('month',a.date,0,'E') as rankdate, b.mktrf, a.ret-b.rf as exret
from crsp_d(where=(not missing(ret) and ret>=-1)) a left join ff.factors_daily b
on a.date=b.date;
quit;


proc sql;
create table permnosrankdates2
as select a.permno, a.rankdate, a.date, b.exret, b.mktrf
from permnosrankdates a , _crsp2 b
where a.permno=b.permno
and a.date=b.date
order by a.permno,a.rankdate;
quit;


	proc reg data=permnosrankdates2(where=(intck('month',date,rankdate)<&term)) noprint edf tableout outest=mktbeta;
	      model exret=mktrf;
		  by permno rankdate;
              output out=ivol residual=res;		  
	run;
	
	proc means data=ivol noprint; by permno rankdate; var res; output out=capmivol std=ivol; run;
	
	data vixbetacoef;
	set mktbeta(where=(_type_="PARMS") keep=permno rankdate mktrf _type_ _edf_) ;
	
	run;
	
	data vixbetavar;
	set mktbeta(where=(_type_="STDERR") keep=permno rankdate mktrf _type_) ;
	
	run;
	
	data vixbetavar;
	set vixbetavar;
	mkterr=mktrf**2;
	keep permno rankdate mkterr;
	run;
	
	proc sql;
	create table vixbetacoef
	as select a.*, 1/b.mkterr as mkterr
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
	as select distinct a.rankdate, mean(b.mktrf) as meanmktrf, var(b.mktrf) as varmktrf
	from rankdatelist a left join vixbetacoef(where=(_edf_>=&term.*&NMIN.-3)) b
	on b.rankdate=a.rankdate
	group by a.rankdate;
	quit;
	
	proc sql;
	create table vixbetacoef 
	as select a.*, 
	b.meanmktrf, 1/b.varmktrf as varmktrf 	
	from vixbetacoef a left join rankdatelist b
	on a.rankdate=b.rankdate;
	quit;
	
	data storage.mktbeta&term.m(keep=rankdate permno mktrf mktbeta nobs);
	
	set vixbetacoef;
	where _edf_>=&term.*&NMIN.-3;	
	mktbeta=mktrf*mkterr/(mkterr+varmktrf)+meanmktrf*varmktrf/(mkterr+varmktrf);
	nobs=_edf_+3;
	run;
	
	
%let sfilter = (exchcd in (1 2 3) and shrcd in (10,11));
%let msfvars = permno date prc shrout;
%let msevars = exchcd shrcd;

%crspmerge(s=m,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

proc sql;
create table storage.mktbeta&term.m
as select distinct a.*, abs(b.prc*b.shrout) as meone, abs(b.prc) as filterprc, b.exchcd
from storage.mktbeta&term.m a left join (select *, intnx('month',date,0,'E') as monthend from crsp_m) b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;

proc sql;
create table storage.mktbeta&term.m
as select a.*, b.ivol, a.mktbeta/b.ivol as spec
from storage.mktbeta&term.m a left join capmivol b
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;

ods exclude none;
ods results;

PROC DATASETS LIB=work NOlist MEMTYPE=view kill;RUN; QUIT;
PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;

%mend;



