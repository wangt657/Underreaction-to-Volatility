%let beginyear=1986;
%let endyear=2019;
%let T=93;
%let NMIN=17;
%let nm=2;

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
as select a.date, a.mktrf as mktret, b.vix, b.vxo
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
create table garchdata
as select a.date as form_date, b.mktrf+b.rf as mktret, b.date
from ff.factors_daily(where=(date>="&START"d)) a left join ff.factors_daily(where=(date>="&START2"d)) b 
on 0<a.date-b.date<=365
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
as select a.form_date as date, (b.mktrf+b.rf)**2-a.vhat as drv
from gchpred a left join ff.factors_daily b 
on a.form_date=b.date;
quit;

*use dvix to divide positive and negative changes;
*because mktret^2 is highly skewed while rvhat is not, drv is negative 80% of the time;

proc sql;
create table _crsp2
as select a.*, b.drv, case when a.posind=1 then b.drv else 0 end as drvpos
from _crsp2 a left join gchpred b
on a.date=b.date;
quit;



proc sql;
create table permnosrankdates2
as select a.permno, a.rankdate, a.date, b.exret, b.mktrf, b.mktrf**2 as mktsqr, b.drv, b.drvpos, b.dvix, b.dvixpos
from permnosrankdates a , _crsp2 b
where a.permno=b.permno
and a.date=b.date
order by a.permno,a.rankdate;
quit;

data permnosrankdates2;
set permnosrankdates2;
if mktrf>0 then mktsqrp=mktsqr; else mktsqrp=0; 
if mktrf<=0 then mktsqrn=mktsqr; else mktsqrn=0;
run;

data mktret;
set ff.factors_daily;
mktsqr=(mktrf+rf)**2;
if mktrf>-rf then mktsqrp=mktsqr; else mktsqrp=0;
if mktrf<=-rf then mktsqrn=mktsqr; else mktsqrn=0;
if mktrf>-rf then jump=mktsqr; else jump=-mktsqr;
run;

data mktret; set mktret; 
mktsqrma=mean(lag(mktsqr),lag2(mktsqr),lag3(mktsqr),lag4(mktsqr),lag5(mktsqr));
mktsqrab=mktsqr-mktsqrma;
mktsqrpma=mean(lag(mktsqrp),lag2(mktsqrp),lag3(mktsqrp),lag4(mktsqrp),lag5(mktsqrp));
mktsqrpab=mktsqrp-0.5*mktsqrma;
mktsqrnma=mean(lag(mktsqrn),lag2(mktsqrn),lag3(mktsqrn),lag4(mktsqrn),lag5(mktsqrn));
mktsqrnab=mktsqrn-0.5*mktsqrma;
run;

proc sql;
create table permnosrankdates2
as select a.*, b.mktsqrpab, b.mktsqrnab, b.jump
from permnosrankdates2(drop=mktsqrpab mktsqrnab) a left join mktret(where=(date>'1jan1986'd) keep=date jump mktsqrab mktsqrpab mktsqrnab) b 
on a.date=b.date;
quit;

        proc sort data= permnosrankdates2; by permno rankdate; run;
	proc reg data=permnosrankdates2(where=(intck('month',date,rankdate)<3)) noprint edf tableout outest=vixbeta;
	      model exret=mktrf jump;
		  by permno rankdate;
	run;
	
	data vixbeta;
	set vixbeta(where=(_type_="PARMS" and  _edf_>=17*3-4) keep=permno rankdate  jump _type_ _edf_) 
	;
	run;
	
	
%let sfilter = (exchcd in (1 2 3) and shrcd in (10,11));
%let msfvars = permno date prc shrout;
%let msevars = exchcd shrcd;

%crspmerge(s=m,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

proc sql;
create table storage.vixbetamktsqr
as select distinct a.*, abs(b.prc*b.shrout) as meone, abs(b.prc) as filterprc, b.exchcd
from vixbeta a left join (select *, intnx('month',date,0,'E') as monthend from crsp_m) b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;



%do i=1 %to 4;
        %let term=%scan(1 3 6 12, &i, " ");

	proc reg data=permnosrankdates2(where=(intck('month',date,rankdate)<&term)) noprint edf tableout outest=vixbeta;
	      model exret=mktrf dvix;
		  by permno rankdate;
	run;
	
	proc reg data=permnosrankdates2(where=(intck('month',date,rankdate)<&term)) noprint edf tableout outest=asymvixbeta;
	      model exret=mktrf dvix dvixpos;
		  by permno rankdate;
	run;
	
	proc reg data=permnosrankdates2(where=(intck('month',date,rankdate)<&term)) noprint edf tableout outest=rvbeta;
	      model exret=mktrf drv;
		  by permno rankdate;
	run;
	
	proc reg data=permnosrankdates2(where=(intck('month',date,rankdate)<&term)) noprint edf tableout outest=asymrvbeta;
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
	data storage.vixbetadaily;set vixbetacoefm&term; run;
	%end;
	%else %do;
	data storage.vixbetadaily;
	merge storage.vixbetadaily vixbetacoefm&term;
	by rankdate permno;
	run;
	%end;
	
%end;


proc sql;
create table storage.vixbetadaily
	as select a.*, b.posn as vixposn, b.negn as vixnegn, c.posn as rvposn, c.negn as rvnegn
	from storage.vixbetadaily a left join vixcount b 
	on a.rankdate=b.monthend
	left join rvcount c
        on a.rankdate=c.monthend;
quit;


%let sfilter = (exchcd in (1 2 3) and shrcd in (10,11));
%let msfvars = permno date prc shrout;
%let msevars = exchcd shrcd;

%crspmerge(s=m,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

proc sql;
create table storage.vixbetadaily
as select distinct a.*, abs(b.prc*b.shrout) as meone, abs(b.prc) as filterprc, b.exchcd
from storage.vixbetadaily a left join (select *, intnx('month',date,0,'E') as monthend from crsp_m) b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;



ods exclude none;
ods results;