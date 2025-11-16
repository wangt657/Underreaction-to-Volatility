%macro vixbeta_weeklyall(beginyear, endyear,T=365, NMIN=17, nm=11);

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


proc sql;
create table storage.vixfactorwk
as select a.date, b.vix, b.vxo
from ff.factors_daily(where=("&START"d<=date<="&END"d)) a left join (select distinct date, vix, vxo from cboe.cboe) b 
on a.date=b.date
order by a.date;
quit;

data storage.vixfactorwk(rename=(lagdate=date)); set storage.vixfactorwk; 
lagdate=lag5(date); dvix=vix-lag5(vix); dvxo=vxo-lag5(vxo); if date<'22sep2003'd and dvxo^=. then dvix=dvxo;
futdate=date; drop date; run;

proc sql;
create table storage.vixfactorwk
as select distinct a.*, exp(sum(log(1+b.mktrf+b.rf)))-1 as mktret, exp(sum(log(1+b.rf)))-1 as rf
from storage.vixfactorwk a left join ff.factors_daily(where=("&START"d<=date<="&END"d) keep=date mktrf rf) b 
on a.date<b.date<=a.futdate
group by a.date;
quit;

data vix;
set storage.vixfactorwk;
if dvix>0 then dvixpos=dvix; else dvixpos=0;
monthend=intnx('month',futdate,0,'E');
if dvix<=0 then negind=1; else negind=0;
if dvix>0 then posind=1; else posind=0;
run;

proc sort data=vix; by monthend; run;
proc means data=vix noprint; by monthend; output out=vixcount sum(negind)=negn sum(posind)=posn; run;


proc sql;
create table _crsp2
as select a.*, b.dvix, b.dvixpos, b.posind, b.mktret-b.rf as mktrf, a.ret-b.rf as exret
from storage.weeklyret(where=("&START2"d<=futdate<="&END"d)) a left join vix b
on a.futdate=b.futdate;
quit;

data dates;
set ff.factors_daily(where=(date>="&START2"d));
lag5date=lag5(date);
keep date lag5date; 
run;

proc sql;
create table garchdata
as select a.date as form_date, b.mktrf+b.rf as mktret, b.date
from dates(where=(date>="&START"d)) a left join ff.factors_daily(where=(date>="&START2"d)) b 
on a.lag5date-365<b.date<=a.lag5date
order by a.date,b.date;
quit;

 proc autoreg data = garchdata ;
      by form_date;
      model mktret = / garch = ( q=1,p=1 ) noprint ;
      output out = gchpred  cev=vhat;
 run ;
 

proc sort data=gchpred; by form_date descending date; run;
proc sort data=gchpred nodupkey; by form_date; run;

proc sql;
create table gchpred
as select a.form_date, (b.mktrf+b.rf)**2-a.vhat as drv
from gchpred a left join ff.factors_daily b 
on a.form_date=b.date;
quit;

proc sql;
create table _crsp2
as select a.*, b.drv, case when a.posind>0 then b.drv else 0 end as drvpos
from _crsp2 a left join gchpred b
on a.futdate=b.form_date;
quit;

data gchpred;
set gchpred;
monthend=intnx('month',form_date,0,'E');
if drv<=0 then negind=1; else negind=0;
if drv>0 then posind=1; else posind=0;
run;

proc sort data=gchpred; by monthend; run;
proc means data=gchpred noprint; by monthend; output out=rvcount sum(negind)=negn sum(posind)=posn; run;



proc sql;
create table permnosrankdates2
as select a.permno, a.rankdate, a.date,b.futdate, b.exret, b.mktrf, b.drv, b.drvpos, b.dvix, b.dvixpos
from permnosrankdates a , _crsp2 b
where a.permno=b.permno
and a.date=b.date
and b.futdate<=a.rankdate
order by a.permno,a.rankdate;
quit;


%do i=1 %to 4;
        %let term=%scan(1 3 6 12, &i, " ");

	proc reg data=permnosrankdates2(where=(intck('month',futdate,rankdate)<&term)) noprint edf tableout outest=vixbeta;
	      model exret=mktrf dvix;
		  by permno rankdate;
	run;
	
	proc reg data=permnosrankdates2(where=(intck('month',futdate,rankdate)<&term)) noprint edf tableout outest=asymvixbeta;
	      model exret=mktrf dvix dvixpos;
		  by permno rankdate;
	run;
	
	proc reg data=permnosrankdates2(where=(intck('month',futdate,rankdate)<&term)) noprint edf tableout outest=rvbeta;
	      model exret=mktrf drv;
		  by permno rankdate;
	run;
	
	proc reg data=permnosrankdates2(where=(intck('month',futdate,rankdate)<&term)) noprint edf tableout outest=asymrvbeta;
	      model exret=mktrf drv drvpos;
		  by permno rankdate;
	run;
	
	data asymvixbeta; set asymvixbeta; dvixpos=dvixpos+dvix; dvixneg=dvix; run;
	data asymrvbeta; set asymrvbeta; drvpos=drvpos+drv; drvneg=drv; run;
	
	
	data vixbetacoef;
	merge vixbeta(where=(_type_="PARMS") keep=permno rankdate dvix _type_ _edf_) 
	asymvixbeta(where=(_type_="PARMS") keep=permno rankdate dvixpos dvixneg _type_)
	rvbeta(where=(_type_="PARMS") keep=permno rankdate drv _type_)
	asymrvbeta(where=(_type_="PARMS") keep=permno rankdate drvpos drvneg _type_);
	by permno rankdate;
	run;
	
	data vixbetavar;
	merge vixbeta(where=(_type_="STDERR") keep=permno rankdate dvix _type_) 
	asymvixbeta(where=(_type_="STDERR") keep=permno rankdate dvixpos dvixneg _type_)
	rvbeta(where=(_type_="STDERR") keep=permno rankdate drv _type_)
	asymrvbeta(where=(_type_="STDERR") keep=permno rankdate drvpos drvneg _type_);
	by permno rankdate;
	run;
	
	data vixbetavar;
	set vixbetavar;
	dvixerr=dvix**2;
	dvixposerr=dvixpos**2;
	dvixnegerr=dvixneg**2;
	drverr=drv**2;
	drvposerr=drvpos**2;
	drvnegerr=drvneg**2;
	keep permno rankdate dvixerr dvixposerr dvixnegerr drverr drvposerr drvnegerr;
	run;
	
	proc sql;
	create table vixbetacoef
	as select a.*, 1/b.dvixerr as dvixerr, 1/b.dvixposerr as dvixposerr, 1/b.dvixnegerr as dvixnegerr,
	  1/b.drverr as drverr, 1/b.drvposerr as drvposerr, 1/b.drvnegerr as drvnegerr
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
	as select distinct a.rankdate, mean(b.dvix) as meandvix, var(b.dvix) as vardvix,
	mean(b.dvixpos) as meandvixpos, var(b.dvixpos) as vardvixpos,
	mean(b.dvixneg) as meandvixneg, var(b.dvixneg) as vardvixneg,
	mean(b.drv) as meandrv, var(b.drv) as vardrv,
	mean(b.drvpos) as meandrvpos, var(b.drvpos) as vardrvpos,
	mean(b.drvneg) as meandrvneg, var(b.drvneg) as vardrvneg
	from rankdatelist a left join vixbetacoef(where=(_edf_>=&term.*&NMIN.-3)) b
	on b.rankdate=a.rankdate
	group by a.rankdate;
	quit;
	
	proc sql;
	create table vixbetacoef 
	as select a.*, 
	b.meandvix, 1/b.vardvix as vardvix, 
	b.meandvixpos, 1/b.vardvixpos as vardvixpos,
	b.meandvixneg, 1/b.vardvixneg as vardvixneg,
	
	b.meandrv, 1/b.vardrv as vardrv, 
	b.meandrvpos, 1/b.vardrvpos as vardrvpos,
	b.meandrvneg, 1/b.vardrvneg as vardrvneg
	
	from vixbetacoef a left join rankdatelist b
	on a.rankdate=b.rankdate;
	quit;
	
	data vixbetacoefm&term.(keep=rankdate permno vixbeta&term. vixbetapos&term. vixbetaneg&term. rvbeta&term. 
	rvbetapos&term. rvbetaneg&term.
	vixbetaraw&term. vixbetaposraw&term. vixbetanegraw&term. rvbetaraw&term. 
	rvbetaposraw&term. rvbetanegraw&term. nobs&term);
	
	set vixbetacoef;
	where _edf_>=&term.*&NMIN.-3;
	
	vixbeta&term.=dvix*dvixerr/(dvixerr+vardvix)+meandvix*vardvix/(dvixerr+vardvix);
	vixbetapos&term.=dvixpos*dvixposerr/(dvixposerr+vardvixpos)+meandvixpos*vardvixpos/(dvixposerr+vardvixpos);
	vixbetaneg&term.=dvixneg*dvixnegerr/(dvixnegerr+vardvixneg)+meandvixneg*vardvixneg/(dvixnegerr+vardvixneg);
	
	rvbeta&term.=drv*drverr/(drverr+vardrv)+meandvix*vardrv/(drverr+vardrv);
	rvbetapos&term.=drvpos*drvposerr/(drvposerr+vardrvpos)+meandrvpos*vardrvpos/(drvposerr+vardrvpos);
	rvbetaneg&term.=drvneg*drvnegerr/(drvnegerr+vardrvneg)+meandrvneg*vardrvneg/(drvnegerr+vardrvneg);
	
	vixbetaraw&term.=dvix;
	vixbetaposraw&term.=dvixpos;
	vixbetanegraw&term.=dvixneg;
	
	rvbetaraw&term.=drv;
	rvbetaposraw&term.=drvpos;
	rvbetanegraw&term.=drvneg;
	
	nobs&term=_edf_+3;
	
	run;
	
	proc sort data=vixbetacoefm&term; by rankdate permno; run;
	
	%if &i=1 %then %do;
	data storage.vixbetawkly;set vixbetacoefm&term; run;
	%end;
	%else %do;
	data storage.vixbetawkly;
	merge storage.vixbetawkly vixbetacoefm&term;
	by rankdate permno;
	run;
	%end;
	
%end;


proc sql;
create table storage.vixbetawkly
	as select a.*, b.posn as vixposn, b.negn as vixnegn, c.posn as rvposn, c.negn as rvnegn
	from storage.vixbetawkly a left join vixcount b 
	on a.rankdate=b.monthend
	left join rvcount c
        on a.rankdate=c.monthend;
quit;


%let sfilter = (exchcd in (1 2 3) and shrcd in (10,11));
%let msfvars = permno date prc shrout;
%let msevars = exchcd shrcd;

%crspmerge(s=m,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

proc sql;
create table storage.vixbetawkly
as select distinct a.*, abs(b.prc*b.shrout) as meone, abs(b.prc) as filterprc, b.exchcd
from storage.vixbetawkly a left join (select *, intnx('month',date,0,'E') as monthend from crsp_m) b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;



ods exclude none;
ods results;

PROC DATASETS LIB=work NOlist MEMTYPE=view kill;RUN; QUIT;
PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;

%mend;
