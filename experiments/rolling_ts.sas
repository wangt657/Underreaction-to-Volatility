%portrettable(vixbeta, vixbeta, storage.vixout, ng=5, keepportret=1, portretname=vixportm, 
begindate='1Jan1986'd,enddate='31Dec2020'd, datafilter=filterprc>5 and exchcd^=3,  
betalist=vixbeta,longterm=6, charnw=1);

%let windown=24; 
%let nw=36; 
%let dvixversion=1;
%let portdata=storage.vixportm1;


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

proc sql;
create table vixportpred
as select a.*, b.rvsurp as rvsurp 
from &portdata a left join storage.rvpred b 
on intck('month',b.monthend,a.rankdate)=1;
quit;

proc sql;
create table vixportpred
as select a.*, b.evrp
from vixportpred a left join storage.vrp b 
on b.monthend=a.rankdate;
quit;

proc sql;
create table vixeom
as select a.*, b.mktrf
from storage.vixeom a left join ff.factors_monthly(where=(dateff>'1jan1985'd)) b 
on intck('month',a.monthend,b.dateff)=1;
quit;

proc reg data=vixeom;
model dvixrt=mktrf;
output out=vixeomres r=dvixres;
quit;

%if &dvixversion=1 %then %do;
proc sql;
create table vixportpred
as select a.*, b.dvixrt as dvix 
from vixportpred a left join storage.vixeom b 
on intck('month',b.monthend,a.rankdate)=1;
quit;
%end;
%else %if &dvixversion=2 %then %do;
proc sql;
create table vixportpred
as select a.*, b.dvixres as dvix 
from vixportpred a left join vixeomres b 
on intck('month',b.monthend,a.rankdate)=1;
quit;
%end;
%else %do;
proc sql;
create table vixportpred
as select a.*, b.dvixsimple as dvix 
from vixportpred a left join storage.vixeom b 
on intck('month',b.monthend,a.rankdate)=1;
quit;
%end;

proc sql;
create table vixportpred
as select a.*, b.dvixrt as dvixcontemp 
from vixportpred a left join storage.vixeom b 
on intck('month',b.monthend,a.rankdate)=0;
quit;

proc sql;
create table vixportpred
as select a.*, b.strad1m
from vixportpred a left join storage.monthlystraddle b 
on a.retdate=b.monthend;
quit;

proc sql;
create table vixportpred
as select a.*, b.vsret
from vixportpred a left join vsr b 
on a.retdate=b.monthend;
quit;

proc sort data=vixportpred; by port; run;
proc corr data=vixportpred out=allcorr; by port; var dvix exret; run;
data allcorr; set allcorr ; where _name_="exret"; keep port dvix; run;

proc corr data=vixportpred out=allcorrcont; by port; var dvixcontemp exret; run;
data allcorrcont; set allcorrcont ; where _name_="exret"; keep port dvixcontemp; run;



data rollunder;
set ff.factors_monthly;
where '1jan2021'd>date>'1jan1986'd;
monthend=intnx('month',date,0,'E');
format monthend yymmdd10.;
keep monthend;
run;

proc sql;
create table vixportpred
as select a.*, b.exret as hiret, c.exret as loret
from vixportpred(where=(port="port5_1")) a left join vixportpred(where=(port="port5")) b 
on a.rankdate=b.rankdate
left join vixportpred(where=(port="port1")) c 
on a.rankdate=c.rankdate;
quit;

proc sql;
create table vixportpred
as select a.*, b.port5 as hivixbeta, b.port1 as lovixbeta, b.port5_1 as hmlvixbeta
from vixportpred a left join storage.charstore b 
on a.rankdate=b.rankdate;
quit;

proc sql;
create table rollunder
as select a.*, b.rankdate, b.exret, b.rvsurp, b.dvix, b.evrp, b.strad1m, b.vsret, b.hiret, b.loret, b.hivixbeta,
b.lovixbeta, b.hmlvixbeta
from rollunder a left join vixportpred(where=(port="port5_1")) b 
on 0<intck('month',b.rankdate,a.monthend)<=&windown
order by a.monthend;
quit;


proc corr data=rollunder noprint out=rvunder; by monthend; var exret rvsurp; run;
proc corr data=rollunder noprint out=vixunder; by monthend; var exret dvix; run;
proc corr data=rollunder noprint out=vixhiunder; by monthend; var hiret dvix; run;
proc corr data=rollunder noprint out=vixlounder; by monthend; var loret dvix; run;
proc corr data=rollunder(where=(strad1m^=. and dvix^=.)) noprint out=stradunder; by monthend; var strad1m dvix; run;
proc corr data=rollunder(where=(vsret^=. and dvix^=.)) noprint out=vsunder; by monthend; var vsret dvix; run;
proc means data=rollunder noprint; by monthend; var evrp exret strad1m vsret loret hiret hivixbeta lovixbeta hmlvixbeta; output out=rollvrp 
mean=evrp exret strad1m vsret loret hiret hivixbeta lovixbeta hmlvixbeta; run;

proc means data=rollunder noprint; by monthend; var dvix; output out=rollsd 
std=dvixsd; run;


proc sql;
create table rollunder2
as select a.monthend, a.rvsurp, b.rvsurp as n
from rvunder(where=(_type_="CORR" and _name_="exret")) a 
left join rvunder(where=(_type_="N")) b 
on a.monthend=b.monthend;
quit;

proc sql;
create table rollunder2
as select a.*, b.dvix
from rollunder2 a 
left join vixunder(where=(_type_="CORR" and _name_="exret")) b 
on a.monthend=b.monthend;
quit;

proc sql;
create table rollunder2
as select a.*, b.exret*a.dvix as dvixcov
from rollunder2 a 
left join vixunder(where=(_type_="STD")) b 
on a.monthend=b.monthend;
quit;

proc sql;
create table rollunder2
as select a.*, b.dvix as vixn
from rollunder2 a 
left join vixunder(where=(_type_="N")) b 
on a.monthend=b.monthend;
quit;

proc sql;
create table rollunder2
as select a.*, b.strad1m as strad1mcorr
from rollunder2 a 
left join stradunder(where=(_type_="CORR" and _name_="dvix")) b 
on a.monthend=b.monthend;
quit;

proc sql;
create table rollunder2
as select a.*, b.vsret as vsretcorr
from rollunder2 a 
left join vsunder(where=(_type_="CORR" and _name_="dvix")) b 
on a.monthend=b.monthend;
quit;

proc sql;
create table rollunder2
as select a.*, b.loret as locorr
from rollunder2 a 
left join vixlounder(where=(_type_="CORR" and _name_="dvix")) b 
on a.monthend=b.monthend;
quit;

proc sql;
create table rollunder2
as select a.*, b.hiret as hicorr
from rollunder2 a 
left join vixhiunder(where=(_type_="CORR" and _name_="dvix")) b 
on a.monthend=b.monthend;
quit;

proc sql;
create table rollunder2
as select a.*, b.loret*a.locorr as locov
from rollunder2 a 
left join vixlounder(where=(_type_="STD")) b 
on a.monthend=b.monthend;
quit;

proc sql;
create table rollunder2
as select a.*, b.hiret*a.hicorr as hicov
from rollunder2 a 
left join vixhiunder(where=(_type_="STD")) b 
on a.monthend=b.monthend;
quit;

proc sql;
create table rollunder2
as select a.*, sqrt(b.dvix) as dvixstd
from rollunder2 a 
left join vixhiunder(where=(_type_="STD")) b 
on a.monthend=b.monthend;
quit;

proc sql;
create table rollunder2 
as select a.*, b.exret, b.evrp, b.strad1m, b.vsret, b.loret, b.hiret, b.hivixbeta, b.lovixbeta, b.hmlvixbeta
from rollunder2 a left join rollvrp b 
on a.monthend=b.monthend;
quit;

data  rollunder2; set  rollunder2;
hmlvixbeta2=hmlvixbeta*dvixstd;
hivixbeta2=hivixbeta*dvixstd;
lovixbeta2=lovixbeta*dvixstd;
run;


data rollunder2; set rollunder2; monthendmid=intnx('month',monthend,-&windown./2,'E'); run;
proc sort data=rollunder2; by monthend; run;


proc model data=rollunder2(where=(monthend>'1jan1990'd));    
  instruments dvixcov ;
   exret=b0+b1*dvixcov;   
   fit exret / gmm kernel=(bart,&nw,0);
   ods output ParameterEstimates=estimates1 ResidSummary=fit1;
run; 

proc model data=rollunder2(where=(monthend>'1jan1990'd));    
  instruments hicov ;
   hiret=b0+b1*hicov;   
   fit hiret / gmm kernel=(bart,&nw,0);
   ods output ParameterEstimates=estimates3 ResidSummary=fit1;
run; 

proc model data=rollunder2(where=(monthend>'1jan1990'd));    
  instruments locov ;
   loret=b0+b1*locov;   
   fit loret / gmm kernel=(bart,&nw,0);
   ods output ParameterEstimates=estimates3 ResidSummary=fit1;
run; 

proc model data=rollunder2(where=(monthend>'1jan1990'd));    
  instruments hmlvixbeta2;
   dvixcov=b0+b1* hmlvixbeta2;   
   fit dvixcov / gmm kernel=(bart,&nw,0);
   ods output ParameterEstimates=estimates1 ResidSummary=fit1;
run; 

proc model data=rollunder2(where=(monthend>'1jan1990'd));    
  instruments hivixbeta;
   loret=b0+b1* hivixbeta;   
   fit loret / gmm kernel=(bart,&nw,0);
   ods output ParameterEstimates=estimates1 ResidSummary=fit1;
run; 




