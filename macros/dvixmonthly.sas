%macro dvixmonthly(startyear=1986);

data dates;
set crsp.dsi;
where date>'1jan1986'd;
ind=_n_;
keep ind date;
run;

proc sql;
create table vix
as select distinct a.date, a.vix, a.vxo, b.ind
from cboe.cboe a left join dates b 
on a.date=b.date;
quit;

data vix(where=(vix^=. and ind^=.)); set vix; if date<'22sep2003'd then vix=vxo; vix=vix**2; run;

proc sql;
create table vix 
as select a.*, b.vix as futvix, b.date as futdate
from vix(where=(ind^=.)) a left join vix b
on a.ind+22=b.ind;
quit;
proc sql;
create table vix 
as select a.*, b.vix as lagvix5
from vix a left join vix b
on a.ind-5=b.ind;
quit;
proc sql;
create table vix(where=(lagvix22^=.)) 
as select a.*,  intnx('month',a.date,0,'E') as monthend, b.vix as lagvix22
from vix a left join vix b
on a.ind-22=b.ind;
quit;

proc sort data=vix; by monthend descending date; run;
proc sort data=vix nodupkey out=vixeom; by monthend; run;

data vix; set vix(where=(lagvix22^=. and futvix^=.)) ; run;

proc sql;
create table vixeom(where=(futvix^=.))
as select a.*, b.vix as nextvix
from vixeom a left join vixeom b 
on intck('month',a.monthend,b.monthend)=1;
quit;

proc sql;
create table vixregdatam
as select intnx('month',a.date,0,'E') format yymmdd10. as monthend, 
b.date, b.vix as lagvix, b.lagvix5, b.lagvix22, b.futvix
from ff.factors_monthly(where=(date>='1jan1988'd) keep=date) a left join vix b 
on b.futdate<=a.date
order by a.date;
quit;

proc reg data=vixregdatam noprint edf outest=rollingvixm;
by monthend;
model futvix=lagvix lagvix5 lagvix22;
run;

proc sql;
create table vixeom
as select a.monthend format yymmdd10., b._edf_, a.nextvix, a.nextvix-a.vix as dvixsimple, 
sqrt(a.nextvix)-sqrt(a.vix) as dvixsimplert,
b.intercept+b.lagvix*a.vix+b.lagvix5*a.lagvix5+b.lagvix22*a.lagvix22 as vixhat
from vixeom(where=(monthend>"1jan&startyear"d)) a left join rollingvixm b 
on a.monthend=b.monthend;
quit;

data storage.vixeom; set vixeom;
dvix=nextvix-vixhat;
dvixrt=sqrt(nextvix)-sqrt(vixhat);
run;


PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;
PROC DATASETS LIB=work NOlist MEMTYPE=view kill;RUN; QUIT;


%mend;
