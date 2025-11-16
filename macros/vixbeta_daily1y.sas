%macro vixbeta_daily1y(beginyear, endyear,T=365, NMIN=150, nm=11);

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

%crspmerge(s=d,start=&START2,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

proc sql;
create table _crsp2
as select a.*, intnx('month',a.date,0,'E') as rankdate, b.mktrf, a.ret-b.rf as exret
from crsp_d(where=(not missing(ret) and ret>=-1)) a left join ff.factors_daily b
on a.date=b.date;
quit;


data vix;
set storage.vixfactorday1;
if dvix>0 then dvixpos=dvix; else dvixpos=0;
if dvix>0 then posind=1; else posind=0;
monthend=intnx('month',date,0,'E');
run;

proc sql;
create table _crsp2
as select a.*, b.dvix, b.dvixpos
from _crsp2 a left join vix b
on a.date=b.futdate;
quit;


%do iyear=&beginyear %to &endyear;

proc sql;
create table permnosrankdates2
as select a.permno, a.rankdate, b.exret, b.mktrf, b.dvix, b.dvixpos
from permnosrankdates(where=(year(rankdate)=&iyear) keep=permno rankdate date) a ,
 _crsp2(where=(&iyear-1<=year(date)<=&iyear) keep=permno date exret mktrf dvix dvixpos) b
where a.permno=b.permno
and a.date=b.date
group by a.permno,a.rankdate
having count(b.date)>&NMIN;
quit;

proc reg data=permnosrankdates2 noprint edf outest=vixbeta(drop=_model_ _type_ _depvar_ exret _in_ _p_) ;
model exret=mktrf dvix;
by permno rankdate;
run;

proc reg data=permnosrankdates2 noprint edf outest=vixbetaasym(drop=_model_ _type_ _depvar_ exret _in_ _p_);
model exret=mktrf dvix dvixpos;
by permno rankdate;
run;


%if &iyear=&beginyear %then %do;

proc sql;
create table vixbeta 
as select a.*, b.dvix+b.dvixpos as posvixbeta, b.dvix as negvixbeta
from vixbeta a left join vixbetaasym b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;

data storage.vixbeta1y;
set vixbeta;
run;

%end;

%else %do;

proc sql;
create table vixbeta 
as select a.*, b.dvix+b.dvixpos as posvixbeta, b.dvix as negvixbeta
from vixbeta a left join vixbetaasym b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;

data storage.vixbeta1y;
set storage.vixbeta1y
vixbeta;
run;
%end;

%end;

data storage.vixbeta1y;
set storage.vixbeta1y;
vixbeta=dvix;
mktbeta=mktrf;
run;
		
%let sfilter = (exchcd in (1 2 3) and shrcd in (10,11));
%let msfvars = permno date prc shrout;
%let msevars = exchcd shrcd;

%crspmerge(s=m,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

proc sql;
create table storage.vixbeta1y
as select distinct a.*, abs(b.prc*b.shrout) as meone, abs(b.prc) as filterprc, b.exchcd
from storage.vixbeta1y(where=(_edf_>=&NMIN-3)) a left join (select *, intnx('month',date,0,'E') as monthend from crsp_m) b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;

ods exclude none;
ods results;
/*
PROC DATASETS LIB=work NOlist MEMTYPE=view kill;RUN; QUIT;
PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;
*/
%mend;