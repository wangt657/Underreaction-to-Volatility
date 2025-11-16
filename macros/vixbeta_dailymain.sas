%macro vixbeta_dailymain(beginyear, endyear,T=365, NMIN=17, nm=11);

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
create table storage.vixfactorday1
as select a.date, a.mktrf, b.vix, b.vxo
from ff.factors_daily(where=("&START"d<=date<="&END"d)) a left join (select distinct date, vix, vxo from cboe.cboe) b 
on a.date=b.date
order by a.date;
quit;

data storage.vixfactorday1(rename=(lagdate=date)); set storage.vixfactorday1; 
lagdate=lag(date); dvix=vix-lag(vix); dvxo=vxo-lag(vxo); if date<'22sep2003'd and dvxo^=. then dvix=dvxo;
futdate=date; drop date; run;


data vix;
set storage.vixfactorday1;
if dvix>0 then dvixpos=dvix; else dvixpos=0;
monthend=intnx('month',futdate,0,'E');
if dvix<=0 then negind=1; else negind=0;
if dvix>0 then posind=1; else posind=0;
run;

proc sort data=vix; by monthend; run;
proc means data=vix noprint; by monthend; output out=vixcount sum(negind)=negn sum(posind)=posn; run;

proc sql;
create table _crsp2
as select a.*, b.dvix, b.dvixpos, b.posind
from _crsp2 a left join vix b
on a.date=b.futdate;
quit;

proc sql;
create table _crsp2
as select a.*, b.dayret, b.nightret, b.dayspread, b.nightspread
from _crsp2 a left join storage.openclosereturns_vol b 
on a.permno=b.permno
and a.date=b.date;
quit;

proc sql;
create table permnosrankdates2
as select a.permno, a.rankdate, a.date, b.exret, b.mktrf, b.dvix, 
b.dvixpos, b.dayret, b.nightret, b.dayspread, b.nightspread
from permnosrankdates a , _crsp2 b
where a.permno=b.permno
and a.date=b.date
order by a.permno,a.rankdate;
quit;


%do i=1 %to 2;
        %let term=%scan(1 12, &i, " ");
 
        data regdata; set permnosrankdates2(where=(not missing(exret) and not missing(mktrf) and not missing(dvix) and intck('month',date,rankdate)<&term)); 
        keep permno rankdate exret mktrf dvix dvixpos; run;
	proc reg data=regdata noprint edf outest=vixbeta;
	      model exret=mktrf dvix;
		  by permno rankdate;
	run;
	
	proc reg data=regdata noprint edf outest=asymvixbeta;
	      model exret=mktrf dvix dvixpos;
		  by permno rankdate;
	run;
	
	
	data regdata; set permnosrankdates2(where=(not missing(dayret) and dayspread<.1 and not missing(mktrf) and not missing(dvix) and intck('month',date,rankdate)<&term)); 
	keep permno rankdate dayret dayspread mktrf dvix; run;
	proc reg data=regdata
	noprint edf outest=daybeta;
	      model dayret=mktrf dvix;
		  by permno rankdate;
	run;
	
	data regdata; set permnosrankdates2(where=(not missing(nightret) and nightspread<.1 and not missing(mktrf) and not missing(dvix) and intck('month',date,rankdate)<&term)); 
	keep permno rankdate nightret nightspread mktrf dvix; run;
	proc reg data=regdata
	noprint edf outest=nightbeta;
	      model nightret=mktrf dvix;
		  by permno rankdate;
	run;
	
	
	data asymvixbeta; set asymvixbeta; dvixpos=dvixpos+dvix; dvixneg=dvix; run;
	
	
	data vixbetacoef;
	merge vixbeta(keep=permno rankdate dvix  _edf_) 
	asymvixbeta(keep=permno rankdate dvixpos dvixneg )
	daybeta(keep=permno rankdate dvix  _edf_ rename=(dvix=dayvixbeta&term _edf_=dayobs&term))
	nightbeta(keep=permno rankdate dvix  _edf_ rename=(dvix=nightvixbeta&term _edf_=nightobs&term));
	by permno rankdate;
	run;
		
	data vixbetacoefm&term.(keep=rankdate permno vixbeta&term vixbetapos&term 
	vixbetaneg&term nobs&term dayobs&term nightobs&term dayvixbeta&term nightvixbeta&term);
	
	set vixbetacoef;
	where _edf_>=&term.*&NMIN.-3;

	vixbeta&term.=dvix;
	vixbetapos&term.=dvixpos;
	vixbetaneg&term.=dvixneg;
	
	
	nobs&term=_edf_+3;
	
	run;
	
	
	proc sort data=vixbetacoefm&term; by rankdate permno; run;
	
	%if &i=1 %then %do;
	data storage.vixbetadaymain;set vixbetacoefm&term; run;
	%end;
	%else %do;
	data storage.vixbetadaymain;
	merge storage.vixbetadaymain vixbetacoefm&term;
	by rankdate permno;
	run;
	%end;
	
%end;


proc sql;
create table storage.vixbetadaymain
	as select a.*, b.posn as vixposn, b.negn as vixnegn
	from storage.vixbetadaymain a left join vixcount b 
	on a.rankdate=b.monthend;
quit;


%let sfilter = (exchcd in (1 2 3) and shrcd in (10,11));
%let msfvars = permno date prc shrout;
%let msevars = exchcd shrcd;

%crspmerge(s=m,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

proc sql;
create table storage.vixbetadaymain
as select distinct a.*, abs(b.prc*b.shrout) as meone, abs(b.prc) as filterprc, b.exchcd
from storage.vixbetadaymain a left join (select *, intnx('month',date,0,'E') as monthend from crsp_m) b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;



ods exclude none;
ods results;

PROC DATASETS LIB=work NOlist MEMTYPE=view kill;RUN; QUIT;
PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;

%mend;
