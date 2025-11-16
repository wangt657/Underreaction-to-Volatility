%macro welchbeta(startyear=2020, endyear=2022);

options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;
%local START END sfilter msfvars msevars startyear1 T START2 NMIN s sf si iyear;

%let START=01JAN&startyear;  /* Sample Start Date */
%let END  =31Dec&endyear;  /* Sample End Date */
%let sfilter = (exchcd in (1 2 3) );
%let msfvars = permno date;
%let msevars = exchcd shrcd;

%crspmerge(s=m,start=&start,end=&end,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

%let startyear1=%eval(&startyear-2);
%let T=730;
%let START2=01JAN&startyear1;  /* Sample Start Date */
%let NMIN =300;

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


proc sql;
create table _crsp2
   as select a.*, b.mktrf, b.mktrf+b.rf as mktret, b.rf
   from _crsp1 a left join ff.factors_daily(where=(year(date)>=&startyear1)) b
   on a.date=b.date;
quit;


%do iyear=&startyear %to &endyear;

proc sql;
create table permnosrankdates2
as select a.permno, a.rankdate, a.date, b.ret, b.mktret, b.mktrf,b.rf
from permnosrankdates(where=(year=&iyear)) a, 
_crsp2(where=(&iyear-2<=year(date)<=&iyear and not missing(ret) and not missing(mktret) and ret>=-1)) b
where a.permno=b.permno
and a.date=b.date
group by a.permno,a.rankdate
having count(b.date)>&NMIN;
quit;

data  permnosrankdates2;
set  permnosrankdates2;

if mktret>0 then do;
 if ret>4*mktret then ret=4*mktret;
 if ret<-2*mktret then ret=-2*mktret;
end;

else do;
 if ret<4*mktret then ret=4*mktret;
 if ret>-2*mktret then ret=-2*mktret;
end;

decay=exp(-log(2)/120*(rankdate-date));
exret=ret-rf; 
keep permno rankdate exret mktrf decay; 
run;

proc reg data=permnosrankdates2 noprint edf outest=marketbeta(drop=_type_ _model_ _depvar_ _rmse_ exret);
      by permno rankdate;
      model exret=mktrf;
      weight decay;
run;

%if &iyear=&startyear %then %do;
data storage.welchbetaadd;
set marketbeta;
run;
%end;

%else %do;
data storage.welchbetaadd;
set storage.welchbetaadd
marketbeta;
run;
%end;


%end;

data storage.welchbetaadd;
set storage.welchbetaadd;
mktbeta=mktrf;
keep permno rankdate mktbeta _edf_;
run;



PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;

PROC DATASETS LIB=work NOlist MEMTYPE=view kill;RUN; QUIT;


%mend;


