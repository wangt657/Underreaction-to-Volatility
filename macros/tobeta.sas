%macro tobeta(beginyear, endyear);


%let START=01JAN&beginyear;  
%let END  =31DEC&endyear;
%let sfilter = (exchcd in (1 2 3) and shrcd in (10,11));

%crspmerge(s=d,start=&START,end=&END,sfvars=permno date vol shrout,
sevars=exchcd shrcd, filters=&sfilter);

data dates;
set crsp.dsi;
where date>"&START"d;
lagdate=lag(date);
keep date lagdate;
run;

proc sql;
create table crsp_d
as select a.permno, a.date, a.vol/a.shrout as to, b.vol/b.shrout as lagto
from crsp_d a left join dates c
on a.date=c.date
left join crsp_d b 
on a.permno=b.permno
and c.lagdate=b.date;
quit;

proc sql;
create table crsp_d
as select a.*, a.to-a.lagto as dto, a.to/a.lagto-1 as dtopct, b.dvix, b.mktrf, intnx('month',a.date,0,'E') as rankdate
from crsp_d a left join storage.vixfactorday1 b 
on a.date=b.futdate;
quit;

proc sort data=crsp_d; by permno rankdate; run;
proc reg data=crsp_d(where=(not missing(dto) and not missing(mktrf) and not missing(dvix))) noprint edf outest=toreg;
      model dto=mktrf dvix;
	  by permno rankdate;
run;

proc reg data=crsp_d(where=(not missing(dtopct) and not missing(mktrf) and not missing(dvix))) noprint edf outest=toreg2;
      model dtopct=mktrf dvix;
	  by permno rankdate;
run;

data storage.toreg; 
set toreg(keep=_edf_ permno rankdate mktrf dvix  rename=(_edf_=ton mktrf=tomktbeta dvix=tovixbeta)) ;
run;

proc sql;
create table storage.toreg
as select a.*, b.dvix as tovixbeta2, b.mktrf as tomktbeta2
from storage.toreg a left join toreg2 b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;


%mend;




