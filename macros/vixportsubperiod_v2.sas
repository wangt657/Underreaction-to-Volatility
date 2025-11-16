%macro vixportsubperiod(monthlyport, monthlyporthedge, dailyport, outname, startyear=1986, startyear2=1986);
/*market hedge return are calculated differently;*/
/*********Monthly**********/

data sp500;
set crspa.dsp500(where=(caldt>='1jan1985'd));
retsqr=log(spindx/lag(spindx))**2;
run;

proc sql;
create table vsr
as select distinct a.dateff, sum(b.retsqr)/30*365 as rv, sum(b.retsqr) as rvm
from ff.factors_monthly(keep=dateff where=(dateff>'1jan1986'd)) a left join sp500 b 
on a.dateff<b.caldt<=a.dateff+30
group by a.dateff;
quit;

proc sql;
create table vixcboe
as select distinct vix, date, intnx('month',date,0,'E') as monthend 
from cboe.cboe 
where not missing(vix);
quit;

proc sort data=vixcboe; by monthend descending date; run;
proc sort data=vixcboe(keep=vix monthend date) nodupkey; by monthend; run;

data vixcboe;
set 
storage.earlyvix(where=('1jan1986'd<monthend<'1jan1990'd) keep=monthend vix)
vixcboe(drop=date);
run;

proc sql;
create table vsr
as select a.*, intnx('month',dateff,0,'E') as monthend, a.rv/((b.vix/100)**2)-1 as vsret, 
(b.vix/100)**2 as vixsqr, (b.vix/100)**2/365*30 as vixm
from vsr a inner join vixcboe b
on intck('month',a.dateff,b.monthend)=0;
quit;

proc sort data=vixcboe; by monthend; run;

data vixcboe;
set vixcboe;
dvixraw=vix-lag(vix);
run;

/*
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
as select intnx('month',a.date,0,'E') format yymmdd10. as monthend, b.date, b.vix as lagvix, b.lagvix5, b.lagvix22, b.futvix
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
a.nextvix-b.intercept-b.lagvix*a.vix-b.lagvix5*a.lagvix5-b.lagvix22*a.lagvix22 as dvix
from vixeom(where=(monthend>'1jan1988'd)) a left join rollingvixm b 
on a.monthend=b.monthend;
quit;
*/

/*
proc sql;
create table vixportm1
as select a.*, b.stradret, b.stradexpret
from vixportm1 a left join storage.monthlystraddle  b 
on a.retdate=b.monthend;
quit;
*/

proc sql;
create table vixportm1
as select a.*, b.ret as rethdg
from storage.&monthlyport(where=(port="port5_1")) a left join storage.&monthlyporthedge(where=(port="port5_1")) b 
on a.port=b.port
and a.retdate=b.retdate;
quit;

proc sql;
create table vixportm1
as select a.*, b.strad1m as stradret
from vixportm1 a left join storage.monthlystraddle  b 
on a.retdate=b.monthend;
quit;

proc sql;
create table vixportm1
as select a.rankdate format yymmdd10., a.retdate, a.ret, a.rethdg, a.stradret*100 as stradret, b.dvix as dvixsurp
from vixportm1 a left join storage.vixeom b 
on a.rankdate=b.monthend;
quit;

proc sql;
create table vixportm1
as select a.*, b.dvixraw as dvix
from vixportm1 a left join vixcboe b 
on a.retdate=b.monthend;
quit;

proc sql;
create table vixportm1
as select a.*, b.vsret*100 as vsret
from vixportm1 a left join vsr b 
on a.rankdate=b.monthend;
quit;

proc sql;
create table vixportm1
as select a.*, b.vsr*100 as vsr
from vixportm1 a left join storage.vswap b 
on intck('month',a.rankdate,b.monthend)=1;
quit;


proc sort data=vixportm1; by rankdate; run;
proc rank data=vixportm1(where=(not missing(dvix) and rankdate>="1jan&startyear2"d)) groups=10 out=vixportm1;
var dvix; ranks vixr; run;

proc sort data=vixportm1; by vixr; run; 
proc means data=vixportm1 noprint; by vixr; var ret rethdg vsret vsr stradret; 
output out=storage.&outname.m mean=ret rethdg vsret vsr stradret; run;

data vixportm1fh;
set vixportm1(where=(rankdate<'1dec2000'd));
drop vixr;
run;
proc rank data=vixportm1fh groups=10 out=vixportm1fh;
var dvix; ranks vixr; run;
proc sort data=vixportm1fh; by vixr; run;
proc means data=vixportm1fh noprint; by vixr; var rethdg ret stradret; 
output out=&outname.m1h mean= rethdg ret stradret; run;


data vixportm1sh;
set vixportm1(where=(rankdate>'1dec2000'd));
drop vixr;
run;
proc rank data=vixportm1sh groups=10 out=vixportm1sh;
var dvix; ranks vixr; run;
proc sort data=vixportm1sh; by vixr; run;
proc means data=vixportm1sh noprint; by vixr; var rethdg ret stradret; 
output out=&outname.m2h mean= rethdg ret stradret; run;

data storage.&outname.msubp;
merge &outname.m1h(keep=vixr rethdg ret stradret) 
&outname.m2h(keep=vixr rethdg ret stradret rename=(rethdg=rethdg2 ret=ret2 stradret=stradret2));
by vixr;
run;
/*
proc rank data=vixportm1 groups=10 out=vixportm1;
var dvixsimple; ranks lagvixr; run;

proc sort data=vixportm1; by lagvixr; run; 
proc means data=vixportm1 noprint; by lagvixr; var ret rethdg stradret; 
output out=storage.&outname.mlag mean=ret rethdg stradret; run;
*/

/********************************** Daily *************************************/

data vixportd; 
set storage.&dailyport(where=(date>"1jan&startyear"d and port="port5_1"));
rethdg=mktadjret;
run;

/*
proc sql;
create table vixportd
as select a.*, b.stradret
from vixportd a left join storage.dailystraddle b 
on a.futdate=b.date;
quit;*/

proc sql;
create table vixportd
as select a.*, b.stradret
from vixportd a left join storage.dailystraddle b 
on a.futdate=b.date;
quit;
proc sort data=vixportd; by date; run;
data vixportd; set vixportd; format date yymmdd10.;run;
proc rank data=vixportd(where=(not missing(dvix) and date>="1jan&startyear2"d)) groups=10 out=vixportd;
var dvix; ranks vixr; run;

data vixportd; set vixportd; ret=ret; rethdg=rethdg; stradret=stradret; run;
proc sort data=vixportd; by vixr; run; 
proc means data=vixportd(where=(vixr^=.)) noprint; 
by vixr; var ret rethdg stradret; 
output out=storage.&outname.d
mean=ret rethdg stradret; run;

data vixportdfh;
set vixportd(where=(vixr^=. and date<'1jan2001'd));
drop vixr;
run;
proc rank data=vixportdfh groups=10 out=vixportdfh;
var dvix; ranks vixr; run;
proc sort data=vixportdfh; by vixr; run;
proc means data=vixportdfh noprint; by vixr; var rethdg ret stradret; 
output out=&outname.d1h mean= rethdg ret  stradret; run;


data vixportdsh;
set vixportd(where=(vixr^=. and date>'1jan2001'd));
drop vixr;
run;
proc rank data=vixportdsh groups=10 out=vixportdsh;
var dvix; ranks vixr; run;
proc sort data=vixportdsh; by vixr; run;
proc means data=vixportdsh noprint; by vixr; var rethdg ret  stradret; 
output out=&outname.d2h mean= rethdg ret  stradret; run;

data storage.&outname.dsubp;
merge &outname.d1h(keep=vixr rethdg ret stradret) 
&outname.d2h(keep=vixr rethdg ret stradret rename=(rethdg=rethdg2 ret=ret2 stradret=stradret2));
by vixr;
run;

/*
PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;
PROC DATASETS LIB=work NOlist MEMTYPE=view kill;RUN; QUIT;
*/

/*
proc means data=vixportd(where=(vixr^=. and stradret^=.)) noprint; 
by vixr; var ret rethdg stradret; 
output out=subsample 
mean=ret rethdg stradret; run;

data storage.hedgeperform1;
merge storage.hedgeperform1 subsample(rename=(ret=retsub rethdg=rethdgsub));
drop _type_;
run;

proc sort data=vixportm1; by descending rankdate; run;

*/


%mend;
