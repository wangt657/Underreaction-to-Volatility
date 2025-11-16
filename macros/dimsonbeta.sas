%macro dimsonbeta(startyear=1985, endyear=2020);

options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;

%let START=01JAN&startyear;  /* Sample Start Date */
%let END  =31Dec&endyear;  /* Sample End Date */
%let sfilter = (exchcd in (1 2 3) );
%let msfvars = permno date;
%let msevars = exchcd shrcd;

%crspmerge(s=m,start=&start,end=&end,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

%let startyear1=%eval(&startyear-1);
%let T=360;
%let START2=01JAN&startyear1;  /* Sample Start Date */
%let NMIN =150;

 %let s=d;   /*d for daily return*/
 %let sf       = crsp.&s.sf ; /* CRSP Stock Dataset: Daily vs. Monthly */
 %let si       = crsp.&s.si ; /* CRSP Index Dataset: Daily vs. Monthly */

 data firstandlastdates;
     set crsp_m(keep=permno date);
	 where "&START."D<=date<="&END."D;
     by permno date; /*MSF and DSF are always sorted by permno date*/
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

data permnosrankdates;
set permnosrankdates;
year=year(rankdate);
run;

%let msfvars = permno date ret;
%let msevars = exchcd shrcd;
%crspmerge(s=d,start=&START2,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

/* Daily stock returns */ 
data _crsp1;
set crsp_d;
where not missing(ret) and ret>=-1; 
keep permno date ret;
run;


data factors;
set ff.factors_daily;
mktrf1=lag1(mktrf);
mktrf2=lag2(mktrf);
mktrf3=lag3(mktrf);
mktrf4=lag4(mktrf);
mktrf5=lag5(mktrf);

rf1=lag1(rf);
rf2=lag2(rf);
rf3=lag3(rf);
rf4=lag4(rf);
rf5=lag5(rf);
run;


proc sql;
create table _crsp2
   as select a.*, log(1+b.mktrf+b.rf) as mkt, log(1+b.mktrf1+b.rf1) as mkt1, log(1+b.mktrf2+b.rf2) as mkt2, 
   log(1+b.mktrf3+b.rf3) as mkt3, log(1+b.mktrf4+b.rf4) as mkt4,
   log(1+b.mktrf5+b.rf5) as mkt5
   from _crsp1 a left join factors b
   on a.date=b.date;
quit;

%do iyear=&startyear %to &endyear;


proc sql;
create table permnosrankdates2
as select a.permno, a.rankdate, a.date, log(1+b.ret) as ret, b.mkt, b.mkt1, b.mkt2, b.mkt3, b.mkt4, b.mkt5
from permnosrankdates(where=(year=&iyear)) a , _crsp2(where=(&iyear-1<=year(date)<=&iyear and not missing(ret) and ret>=-1)) b
where a.permno=b.permno
and a.date=b.date
group by a.permno,a.rankdate
having count(b.date)>&NMIN;
quit;


proc reg data=permnosrankdates2 noprint edf outest=dimsonbeta1(drop=_type_ _model_ _depvar_ _rmse_ ret);
      by permno rankdate;
      model ret=mkt mkt1 mkt2 mkt3 mkt4 mkt5;
      output out=outputdata r=res;
run;

proc sort data=outputdata; by permno rankdate; run;
proc means data=outputdata noprint; by permno rankdate; var res; output out=idiovol std=ivol; run;

proc sql;
create table dimsonbeta1
as select a.*, b.ivol
from dimsonbeta1 a left join idiovol b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;

%if &iyear=&startyear %then %do;
data storage.dimsonbeta;
set dimsonbeta1;
run;
%end;

%else %do;
data storage.dimsonbeta;
set storage.dimsonbeta
dimsonbeta1;
run;
%end;


%end;

data storage.dimsonbeta;
set storage.dimsonbeta;
dimbeta=sum(mkt, mkt1, mkt2, mkt3, mkt4, mkt5);
keep permno rankdate dimbeta ivol;
run;

proc sql;
drop table permnosrankdates, permnosrankdates2, firstandlastdates, _crsp2;
quit;

%mend;



