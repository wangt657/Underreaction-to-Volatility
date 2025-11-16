%macro asymvixqtr(beginyear, endyear,T=70, NMIN=17, term=2);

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
where intck('month',date,rankdate)>=&term;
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


data vix;
set storage.vixfactorday1;
if dvix>0 then posind=1; else posind=0;
run;


proc sql;
create table _crsp2
as select a.*, b.dvix, b.posind
from _crsp2 a left join vix b
on a.date=b.futdate;
quit;


proc sql;
create table permnosrankdates2
as select a.permno, a.rankdate, a.date, b.exret, b.mktrf, b.dvix, b.posind
from permnosrankdates a , _crsp2 b
where a.permno=b.permno
and a.date=b.date
order by a.permno,a.rankdate;
quit;




	proc reg data=permnosrankdates2(where=(intck('month',date,rankdate)<&term)) noprint edf  outest=vixbeta;
	      model exret=mktrf dvix;
		  by permno rankdate;
	run;
	
	proc reg data=permnosrankdates2(where=(posind=1 and intck('month',date,rankdate)<&term)) noprint edf  outest=vixbetapos;
	      model exret=mktrf dvix;
		  by permno rankdate;
	run;
	
	proc reg data=permnosrankdates2(where=(posind=0 and intck('month',date,rankdate)<&term)) noprint edf outest=vixbetaneg;
	      model exret=mktrf dvix;
		  by permno rankdate;
	run;
	
	proc reg data=permnosrankdates2(where=(intck('month',date,rankdate)<&term)) noprint edf  outest=vixbetasign;
	      model exret=mktrf posind;
		  by permno rankdate;
	run;
	
	
	data storage.asymvixqtr;
	merge vixbeta( keep=permno rankdate dvix  _edf_) 
	vixbetapos( keep=permno rankdate dvix rename=(dvix=dvixpos))
	vixbetaneg( keep=permno rankdate dvix rename=(dvix=dvixneg))
	vixbetasign( keep=permno rankdate posind);
	by permno rankdate;
	run;
		


%let sfilter = (exchcd in (1 2 3) and shrcd in (10,11));
%let msfvars = permno date prc shrout;
%let msevars = exchcd shrcd;

%crspmerge(s=m,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

proc sql;
create table storage.asymvixqtr
as select distinct a.*, abs(b.prc*b.shrout) as meone, abs(b.prc) as filterprc, b.exchcd
from storage.asymvixqtr a left join (select *, intnx('month',date,0,'E') as monthend from crsp_m) b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;


ods exclude none;
ods results;

PROC DATASETS LIB=work NOlist MEMTYPE=view kill;RUN; QUIT;
PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;

%mend;
