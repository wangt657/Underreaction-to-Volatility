%macro welchivol(startyear, endyear);

%local START END sfilter msfvars msevars startyear1 T START2 s sf si iyear;

options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;

%let START=01JAN&startyear;  /* Sample Start Date */
%let END  =31Dec&endyear;  /* Sample End Date */
%let sfilter = (exchcd in (1 2 3) and shrcd in (10,11));
%let msfvars = permno date;
%let msevars = exchcd shrcd;

%crspmerge(s=m,start=&start,end=&end,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

%let startyear1=%eval(&startyear-1);
%let T=360;
%let START2=01JAN&startyear1;  /* Sample Start Date */

%put &start;
%put &end;
%put &start2;


 %let s=d;   /*d for daily return*/
 %let sf       = crsp.&s.sf ; /* CRSP Stock Dataset: Daily vs. Monthly */
 %let si       = crsp.&s.si ; /* CRSP Index Dataset: Daily vs. Monthly */

proc export data=crsp_m outfile="&workpath/tables/update2024/Septemper/crsp.csv" dbms=csv replace; run;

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

%let msfvars = permno date ret;
%let msevars = exchcd shrcd;
%crspmerge(s=d,start=&START2,end=&END,sfvars=&msfvars,sevars=&msevars);

/* Daily stock returns */ 
data crsp_d;
set crsp_d;
where not missing(ret) and ret>=-1; 
keep permno date ret;
run;


proc sql;
create table crsp_d
   as select a.*, b.mktrf as mkt, a.ret-b.rf as exret
   from crsp_d a left join ff.factors_daily b
   on a.date=b.date;
quit;


%do iyear=&startyear %to &endyear;

proc sql;
create table permnosrankdates2
as select a.*, b.mktbeta as beta
from permnosrankdates(where=(year(rankdate)=&iyear)) a left join storage.beta_welch b
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;

data crsp_d2;
set crsp_d;
where &iyear.-1<=year(date)<=&iyear;
run;

proc sql;
create table permnosrankdates2
as select a.permno, a.rankdate, b.exret-a.beta*b.mkt as res
from permnosrankdates2(keep=permno rankdate date beta) a , 
crsp_d2(keep=date permno exret ret mkt where=(not missing(ret) and ret>=-1)) b
where a.permno=b.permno
and a.date=b.date;
quit;

proc sort data=permnosrankdates2; by permno rankdate; run;
proc means data=permnosrankdates2 noprint; by permno rankdate; var res; output out=welchidiovol1 std=ivol; run;

%if &iyear=&startyear %then %do;
data storage.welchidiovol;
set welchidiovol1;
run;
%end;
%else %do;
data storage.welchidiovol;
set storage.welchidiovol
welchidiovol1;
run;
%end;

%end;



proc sql;
drop table permnosrankdates, permnosrankdates2, firstandlastdates, crsp_d;
quit;


PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;
PROC DATASETS LIB=work NOlist MEMTYPE=view kill;RUN; QUIT;


%mend;




