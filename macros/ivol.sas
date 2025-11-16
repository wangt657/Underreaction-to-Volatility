%macro ivol(beginyear);

%local START END sfilter msfvars msevars T INDEX NMIN;

options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;

%let START=01JAN&beginyear;  /* Sample Start Date */
%let END  = %sysfunc(today(), date7.);  /* Sample End Date */
%let sfilter = (exchcd in (1 2 3));
%let msfvars = permno date ret;
%let msevars = exchcd shrcd;

%crspmerge(s=d,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

%let T=31;
%let INDEX=mkt;
%let NMIN =15;

/*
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

  
data permnosrankdates(drop=firstdate lastdate rename=(date=rankdate));
      set firstandlastdates;
      date=firstdate;
      do while(date<=lastdate);
         output;
	 date=intnx('month', date, 1, 'E');
      end;
run;

 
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
*/


proc sql;
drop table  _crsp2;
quit;
proc sql;
drop view  _crsp2;
quit;


proc sql;
create table _crsp2
as select a.*, intnx('month',a.date,0,'E') as rankdate, b.mktrf, b.smb, b.hml
from crsp_d(where=(not missing(ret))) a left join ff.factors_daily b
on a.date=b.date;
quit;

/*
proc sql;
create table permnosrankdates2
as select a.permno, a.rankdate, a.date, b.ret, b.mktrf, b.smb, b.hml
from permnosrankdates a, _crsp2 b
where a.permno=b.permno
and a.date=b.date
group by a.permno,a.rankdate
having count(b.date)>=&NMIN;
quit;
*/

proc sort data=_crsp2; by permno rankdate; run;
proc reg data=_crsp2 noprint;
      model ret=mktrf hml smb;
	  by permno rankdate;
      output out=ivol
         r=residr;
run;

proc means data=ivol noprint; by permno rankdate; var residr; output out=storage.ivol std=ivol; run;

data storage.ivol;
set storage.ivol;
ivol=ivol*100;
run;

PROC DATASETS LIB=work NOlist MEMTYPE=view kill;RUN; QUIT;
PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;


%mend;
