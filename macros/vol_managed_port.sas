proc sql;
create table storage.vixbeta2
as select a.*,b.max1
from storage.vixbeta a left join storage.max b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;

%portrettable(vixbeta, vixbeta storage.vixout, ng=5, keepportret=1, portretname=vixportm, 
begindate='1Jan1986'd,enddate='31Dec2020'd, datafilter=filterprc>1 and exchcd^=3,  
betalist=vixbeta  mktbeta ,longterm=6);

data storage.vixportm1s; 
set storage.vixportm1; 
where '1jan2007'd<rankdate<'1jan2010'd ;
run;

%tspredict(storage.vixportm1, optret=vsret);

data rollunder;
set ff.factors_monthly;
where date>'1jan1986'd;
monthend=intnx('month',date,0,'E');
format monthend yymmdd10.;
keep monthend;
run;

proc sql;
create table rollunder
as select a.*, b.rankdate, b.exret, b.rvsurpz, b.dvixz, b.mktrf, b.rvexpz, b.rvhatz
from rollunder a left join storage.vixportpred(where=(port="port5_1")) b 
on 0<intck('month',b.rankdate,a.monthend)<=24
order by a.monthend;
quit;

proc reg data=rollunder noprint edf outest=rollpred; 
by monthend; 
model exret=rvexpz rvhatz; 
run;

proc corr data=rollunder noprint out=rollcorr; by monthend; var exret rvsurpz; run;
proc corr data=rollunder noprint out=rollcorrm; by monthend; var mktrf rvsurpz; run;
proc corr data=rollunder noprint out=rollcorrv; by monthend; var exret dvixz; run;

/*proc means data=rollcorr(where=(n>20)); 
var rvsurpz; run;
*/

proc sql;
create table rollcorr
as select a.monthend, a.rvsurpz, b.rvsurpz as n
from rollcorr(where=(_type_="CORR" and _name_="exret")) a 
left join rollcorr(where=(_type_="N")) b 
on a.monthend=b.monthend;
quit;
proc sql;
create table rollcorr
as select a.*, b.mktrf
from rollcorr a 
left join rollcorrm(where=(_type_="CORR" and _name_="rvsurpz")) b 
on a.monthend=b.monthend;
quit;
proc sql;
create table rollcorr
as select a.*, b.dvixz
from rollcorr a 
left join rollcorrv(where=(_type_="CORR" and _name_="exret")) b 
on a.monthend=b.monthend;
quit;
proc sql;
create table rollcorr
as select a.*, b.dvixz as vixn
from rollcorr a 
left join rollcorrv(where=(_type_="N")) b 
on a.monthend=b.monthend;
quit;

proc sql;
create table rollcorr
as select a.*, b.rvexpz, b.rvhatz, b._edf_ as edf
from rollcorr a left join rollpred b  
on a.monthend=b.monthend;
quit;


data vixmonth;
set cboe.cboe;
if vix=. then vix=vxo;
monthend=intnx('month',date,0,'E');
run;

proc sort data=vixmonth nodupkey; by monthend; run;
proc means data=vixmonth noprint; by monthend; output out=vixmonth mean(vix)=vix; run;

proc sql;
create table vixmonth
as select distinct a.monthend, mean(b.vix) as vix
from vixmonth a left join vixmonth b 
on 0<intck('month',b.monthend,a.monthend)<=24
group by a.monthend;
quit;

proc sql;
create table rollcorr
as select a.*, b.vix/50-.35 as vix
from rollcorr a left join vixmonth b
on a.monthend=b.monthend
order by a.monthend;
quit;

proc sql;
create table rollcorr
as select distinct a.*, mean(b.exret) as exret
from rollcorr a left join storage.vixportpred(where=(port="port5_1")) b 
on 0<intck('month',b.rankdate,a.monthend)<=24
group by a.monthend;
quit;

data rollcorr; set rollcorr; rvhatz=rvhatz/10; run;
proc sort data=rollcorr; by monthend; run;
proc sgplot data=rollcorr(where=(vixn>20)); 
*series x=monthend y=rvsurpz;
series x=monthend y=exret; 
series x=monthend y=dvixz;
run;

proc corr data=rollcorr(where=(vixn>20)); var dvixz exret; run;

proc model data=rollcorr(where=(monthend<'1jan2021'd and vixn>20));    
  instruments dvixz;
   exret=b0+b1*dvixz;   
   fit exret / gmm kernel=(bart,36,0);
   ods output ParameterEstimates=estimates ResidSummary=fit1;
run; 

data tmp; set rollcorr; run;

data mktret;
set ff.factors_daily;
mktsqr=(mktrf+rf)**2;
monthend=intnx('month',date,0,'E');
run;

proc means data=mktret noprint; by monthend; output out=mktvar var(mktrf)=mktvar sum(mktsqr)=mktrv; run;

proc sql;
create table mktvar
as select a.*, b.mktrf
from mktvar a left join ff.factors_monthly b 
on intck('month',a.monthend,b.date)=1;
quit;

proc sql;
create table mktvar
as select a.*, b.exret as hret
from mktvar(where=(monthend>'1jan1986'd)) a left join storage.vixportm1(where=(port="port5")) b 
on intck('month',b.rankdate,a.monthend)=0;
quit;

proc sql;
create table mktvar
as select a.*, b.exret as lret
from mktvar a left join storage.vixportm1(where=(port="port1")) b 
on intck('month',b.rankdate,a.monthend)=0;
quit;

proc sql;
create table mktvar
as select a.*, b.exret as mret
from mktvar a left join storage.vixportm1(where=(port="port3")) b 
on intck('month',b.rankdate,a.monthend)=0;
quit;

proc sql;
create table mktvar
as select a.*, b.exret as l2ret
from mktvar a left join storage.vixportm1(where=(port="port2")) b 
on intck('month',b.rankdate,a.monthend)=0;
quit;

proc sql;
create table mktvar
as select a.*, b.exret as h2ret
from mktvar a left join storage.vixportm1(where=(port="port4")) b 
on intck('month',b.rankdate,a.monthend)=0;
quit;

data vixmonth;
set cboe.cboe;
if vix=. then vix=vxo;
monthend=intnx('month',date,0,'E');
run;

proc sort data=vixmonth nodupkey; by monthend descending date; run;
proc sort data=vixmonth nodupkey; by monthend ;run;

proc sql;
create table mktvar
as select a.*, b.vix**2 as vixsqr
from mktvar a left join vixmonth b 
on a.monthend=b.monthend;
quit;


proc means data=mktvar; var mktvar; run;

data mktvar; set mktvar; 
mktsc=mktrf/vixsqr; 
hretsc=hret/vixsqr;
h2retsc=h2ret/vixsqr;
lretsc=lret/vixsqr;
l2retsc=l2ret/vixsqr;
mretsc=mret/vixsqr;
if exret< -2 then mktsc2=mktrf/(mktvar)*sqrt(abs(exret));
 else mktsc2=mktrf/(mktvar);
run;

proc means data=mktvar(where=('1jan1988'd<monthend<'1jan2008'd and year(monthend)^=2008)); var mktrf mktsc mktsc2; output out=tmp2; run; 

proc means data=storage.vixportm1(where=('1jan2020'd<retdate and month(retdate) not in (3 2) and port="port5_1")); var exret; run; 

data tmp; set storage.vixportm1(where=('1jan2020'd<retdate  and port="port5_1")); format rankdate yymmdd10.; run;

proc means data=mktvar(where=('1jan1986'd<monthend<'1jan2020'd)); var mktrf mktsc hret hretsc h2ret h2retsc mret mretsc l2ret l2retsc lret lretsc ; output out=tmp2; run; 


