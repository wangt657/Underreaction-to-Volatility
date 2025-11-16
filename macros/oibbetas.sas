%macro oibbetas;
data oib;
set storage.oibimpact_vol;
run;

proc sort data=oib; by permno date; run;
proc means data=oib noprint; by permno date; var sum_ibuysize sum_isellsize impact; output out=oibdaily sum=buy sell impact;run;

options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;
%crspmerge(s=d,start=1jan1992,end=31Dec2020,sfvars=permno date shrout vol ret,
sevars=exchcd shrcd);

proc sql;
create table oibdaily
as select a.*, b.shrout, b.vol/b.shrout as to
from oibdaily a left join crsp_d b 
on a.date=b.date
and a.permno=b.permno;
quit;

data oibdaily; set oibdaily; 
sto=sum(buy/shrout,-sell/shrout);
oib=sum(buy,-sell)/sum(buy,sell);
rankdate=intnx('month',date,0,'E');
run;

proc sql;
create table oibdaily
as select a.*, b.dvix, b.mktrf
from oibdaily a left join storage.vixfactorday1 b 
on a.date=b.futdate;
quit;

proc sort data=oibdaily; by permno rankdate; run;
proc reg data=oibdaily(where=(not missing(sto) and not missing(mktrf) and not missing(dvix))) noprint edf outest=storeg;
      model sto=mktrf dvix;
	  by permno rankdate;
run;

proc reg data=oibdaily(where=(not missing(oib) and not missing(mktrf) and not missing(dvix))) noprint edf outest=oibreg;
      model oib=mktrf dvix;
	  by permno rankdate;
run;

proc reg data=oibdaily(where=(not missing(to) and not missing(mktrf) and not missing(dvix))) noprint edf outest=toreg;
      model to=mktrf dvix;
	  by permno rankdate;
run;

data storage.oibreg; 
merge storeg(keep=_edf_ permno rankdate mktrf dvix rename=(_edf_=ston mktrf=stomktbeta dvix=stovixbeta)) 
oibreg(keep=_edf_ permno rankdate mktrf dvix rename=(_edf_=oibn mktrf=oibmktbeta dvix=oibvixbeta))
toreg(keep=_edf_ permno rankdate mktrf dvix rename=(_edf_=ton mktrf=tomktbeta dvix=tovixbeta));
by permno rankdate;
run;

%mend;
