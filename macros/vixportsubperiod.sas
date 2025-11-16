%macro vixportsubperiod(monthlyport, dailyport, outname, startyear=1988, startyear2=1988);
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
proc sort data=vixcboe(keep=vix monthend) nodupkey; by monthend; run;

data vixcboe;
set 
storage.earlyvix(where=('1jan1986'd<monthend<'1jan1990'd) keep=monthend vix)
vixcboe;
run;

proc sql;
create table vsr
as select a.*, intnx('month',dateff,0,'E') as monthend, a.rv/((b.vix/100)**2)-1 as vsret, 
(b.vix/100)**2 as vixsqr, (b.vix/100)**2/365*30 as vixm
from vsr a inner join vixcboe b
on intck('month',a.dateff,b.monthend)=0;
quit;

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
proc sql;
create table mktregdatam
as select intnx('month',dateff,0,'E') format yymmdd10. as monthend, b.rankdate, b.ret, b.mktrf
from ff.factors_monthly(where=(dateff>"1jan&startyear"d) keep=dateff) a left join 
storage.&monthlyport(where=(port="port5_1")) b 
on b.rankdate<a.dateff
order by a.dateff;
quit;

proc reg data=mktregdatam noprint edf outest=rollingbetam;
by monthend;
model ret=mktrf;
run;

proc sql;
create table vixportm1
as select a.*, b._edf_, a.ret-a.mktrf*b.mktrf as rethdg
from storage.&monthlyport(where=(rankdate>"1jan&startyear"d and port="port5_1")) a left join rollingbetam b 
on a.rankdate=b.monthend;
quit;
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
as select a.*, b.strad1m as stradret
from vixportm1 a left join storage.monthlystraddle  b 
on a.retdate=b.monthend;
quit;

proc sql;
create table vixportm1
as select a.rankdate format yymmdd10., a.ret, a.rethdg, a.stradret*100 as stradret, b.dvix
from vixportm1 a left join storage.vixeom b 
on a.rankdate=b.monthend;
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

/*
proc rank data=vixportm1 groups=10 out=vixportm1;
var dvixsimple; ranks lagvixr; run;

proc sort data=vixportm1; by lagvixr; run; 
proc means data=vixportm1 noprint; by lagvixr; var ret rethdg stradret; 
output out=storage.&outname.mlag mean=ret rethdg stradret; run;
*/

/********************************** Daily *************************************/

proc sql;
create table mktregdatad
as select intnx('month',a.date,0,'E') format yymmdd10. as monthend, b.date,  b.ret, b.mktret
from ff.factors_monthly(where=(date>="1jan&startyear"d) keep=date) a left join storage.&dailyport(where=(port="port5_1")) b 
on b.futdate<=a.date
order by a.date;
quit;

proc reg data=mktregdatad noprint edf outest=rollingbetad;
by monthend;
model ret=mktret;
run;

proc sql;
create table vixportd
as select a.*, b._edf_, a.ret-a.mktret*b.mktret as rethdg
from storage.&dailyport(where=(date>"1jan&startyear"d and port="port5_1")) a left join rollingbetad b 
on intck('month',b.monthend,a.date)=1;
quit;
/*
proc sql;
create table vixportd
as select a.*, b.stradret
from vixportd a left join storage.dailystraddle b 
on a.futdate=b.date;
quit;*/

proc sql;
create table vixportd
as select a.*, b.stradret*100 as stradret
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
