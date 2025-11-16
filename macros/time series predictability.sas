
proc sql;
create table storage.vrp
as select a.*, b.evrp as futevrp
from storage.vrp a left join storage.vrp b 
on intck('month',a.monthend,b.monthend)=1;
quit;

proc sql;
create table vrpregdata
as select distinct a.monthend, b.monthend as date, b.evrp, b.lagevrp, b.futevrp
from storage.vrp(keep=monthend where=(monthend>'1jan1992'd)) a  left join storage.vrp b 
on b.monthend<a.monthend
order by a.monthend;
quit;

proc reg data=vrpregdata noprint outest=vrpcoef;
by monthend;
model futevrp=evrp lagevrp;
run;

proc sql;
create table storage.vrp
as select a.*, a.futevrp-b.intercept-b.evrp*a.evrp-b.lagevrp*a.lagevrp as evrpsurp
from storage.vrp a left join vrpcoef b
on a.monthend=b.monthend;
quit;


 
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
create table vsr
as select a.*, intnx('month',dateff,0,'E') as monthend, (a.rv/((b.vix/100)**2)-1)*100 as vsret, 
(b.vix/100)**2 as vixsqr, (b.vix/100)**2/365*30 as vixm
from vsr a inner join (select distinct vix, date from cboe.cboe where not missing(vix)) b
on a.dateff=b.date;
quit;

%let term=1;

proc sql;
create table vixportpred
as select a.*, b.rvsurp*12*10000 as rvsurp, b.rvexp as lagrvexp, b.rvhat as lagrvhat
from storage.vixportm&term a left join storage.rvpred b 
on intck('month',b.monthend,a.rankdate)=1;
quit;

proc sql;
create table vixportpred
as select a.*,  b.rvexp*12*10000 as rvexp, b.rvhat*12*10000 as rvhat
from vixportpred a left join storage.rvpred b 
on intck('month',b.monthend,a.rankdate)=0;
quit;

proc sql;
create table vixportpred
as select a.*, b.stradret
from vixportpred a left join storage.monthlystraddle b 
on a.retdate=b.monthend;
quit;

proc sql;
create table vixportpred
as select a.*, b.vrp, b.evrp, b.iv, b.rv, b.erv
from vixportpred a left join storage.vrp b 
on b.monthend=a.rankdate;
quit;

proc sql;
create table  vixportpred
as select a.*, b.evrpsurp
from  vixportpred a left join storage.vrp b 
on intck('month',b.monthend,a.rankdate)=1;
quit;

proc sql;
create table vixportpred
as select a.*, b.dvix, b.nextvix as vix, b.dvixsimple, b.dvix/10000-a.rvsurp*12 as dvrp
from vixportpred a left join storage.vixeom b 
on intck('month',b.monthend,a.rankdate)=1;
quit;

proc sql;
create table vixportpred
as select a.*, b.vsret
from vixportpred a left join vsr b 
on a.rankdate=b.monthend;
quit;

proc sql;
create table regdata
as select a.rankdate, b.port, b.exret, b.mktrf, b.retdate
from (select distinct rankdate from vixportpred) a left join vixportpred b 
on b.rankdate<a.rankdate
order by a.rankdate,b.port, b.retdate;
quit;

proc reg data=regdata outest=betas noprint;
by rankdate port;
model exret=mktrf;
quit;

proc sql;
create table vixportpred 
as select a.*, a.exret-a.mktrf*b.mktrf as hedgeret
from vixportpred a left join betas b 
on a.port=b.port
and a.rankdate=b.rankdate;
quit;

proc means data=vixportpred(where=(port="port5_1" and rankdate>'1jan1988'd)); var rvsurp rvexp rvhat evrp dvix vix;
 output out=tmp mean=rvsurpm rvexpm rvhatm evrpm dvixm vixm std=rvsurpsd rvexpsd rvhatsd evrpsd dvixsd vixsd; run;
 
data vixportpred;
set vixportpred;
if _n_=1 then set tmp(keep=rvsurpm rvexpm rvhatm evrpm dvixm vixm rvsurpsd rvexpsd rvhatsd evrpsd dvixsd vixsd);
run; 

data vixportpred;
set vixportpred;
rvsurpz=(rvsurp-rvsurpm)/rvsurpsd;
rvexpz=(rvexp-rvexpm)/rvexpsd;
rvhatz=(rvhat-rvhatm)/rvhatsd;
evrpz=(evrp-evrpm)/evrpsd;
dvixz=(dvix-dvixm)/dvixsd;
vixz=(vix-vixm)/vixsd;
run;

proc sort data=vixportpred; by port rankdate; run;




%macro tsregression;


%regression(vixportpred(where=(port="port5_1" and rankdate>'1jan1988'd)), 
mktrf, rvsurpz dvixz, nw=2, outname=reg1);
%regression(vixportpred(where=(port="port5_1" and rankdate>'1jan1988'd)), 
mktrf, rvhatz rvexpz, nw=2, outname=reg2);
%regression(vixportpred(where=(port="port5_1" and rankdate>'1jan1988'd)), 
mktrf, rvsurpz dvixz rvhatz rvexpz evrpz, nw=2, outname=reg3);


proc sort data=reg1; by paraname _name_; run;
proc sort data=reg2; by paraname _name_; run;
proc sort data=reg3; by paraname _name_; run;

data reg; 
merge reg1(keep= coef paraname _name_) 
reg2(keep= coef paraname _name_ rename=(coef=coef2)) 
reg3(keep= ind coef paraname _name_ rename=(coef=coef3));
by paraname _name_;
run;

proc sort data=reg out=mktreg(drop=ind _name_); by ind _name_;  run;

proc export data=mktreg outfile="&workpath/tables/TABLE4A.xlsx" dbms=xlsx replace; run;


%regression(vixportpred(where=(port="port5_1" and rankdate>'1jan1988'd)), 
vsret, rvsurpz dvixz, nw=2, outname=reg1);
%regression(vixportpred(where=(port="port5_1" and rankdate>'1jan1988'd)), 
vsret, rvhatz rvexpz, nw=2, outname=reg2);
%regression(vixportpred(where=(port="port5_1" and rankdate>'1jan1988'd)), 
vsret, rvsurpz dvixz rvhatz rvexpz evrpz, nw=2, outname=reg3);

proc sort data=reg1; by paraname _name_; run;
proc sort data=reg2; by paraname _name_; run;
proc sort data=reg3; by paraname _name_; run;

data reg; 
merge reg1(keep= coef paraname _name_) 
reg2(keep= coef paraname _name_ rename=(coef=coef2)) 
reg3(keep= ind coef paraname _name_ rename=(coef=coef3));
by paraname _name_;
run;

proc sort data=reg out=vsreg(drop=ind _name_); by ind _name_;  run;

proc export data=vsreg outfile="&workpath/tables/TABLE4B.xlsx" dbms=xlsx replace; run;


%let portlist=port1 port2 port3 port4 port5 port5_1;

%do i = 1 %to 6;

	%let portname=%scan(&portlist,&i," ");
	
	%regression(vixportpred(where=(port="&portname" and rankdate>'1jan1988'd)), 
	exret, rvsurpz dvixz, nw=2, outname=reg1);
	%regression(vixportpred(where=(port="&portname" and rankdate>'1jan1988'd)), 
	exret, rvsurpz dvixz rvhatz rvexpz evrpz, nw=2, outname=reg2);
	
	%if &i=1 %then %do;
	
		data model1;
		set reg1;
		keep paraname coef;
		run;
		data model2;
		set reg2;
		keep paraname coef;
		run;
	
	%end;
	
	%else %do;
		data model1;
		merge model1 reg1(keep=paraname coef rename=(coef=coef&i));
		run;
		data model2;
		merge model2 reg2(keep=paraname coef rename=(coef=coef&i));
		run;
	%end;

%end;

proc export data=Model1 outfile="&workpath/tables/TABLE4C.xlsx" dbms=xlsx replace; run;
proc export data=Model2 outfile="&workpath/tables/TABLE4D.xlsx" dbms=xlsx replace; run;


%mend;

%tsregression;



proc model data=vixportpred(where=(port="port5_1" and rankdate>'1jan1988'd));
   by port;
   instruments  rvexp rvhat;
   mktrf=b0+b1*rvexp+b2*rvhat;
   fit mktrf/ gmm kernel=(bart,2,0) vardef=n;
   ods output ParameterEstimates=estimates2  ResidSummary=fitout2;
run; 

proc model data=vixportpred(where=(port="port5_1" and rankdate>'1jan1988'd));
   by port;
   instruments  dvix;
   vsret=b0+b1*dvix;
   fit vsret/ gmm kernel=(bart,2,0) vardef=n;
   ods output ParameterEstimates=estimates3  ResidSummary=fitout3;
run; 

proc model data=vixportpred(where=(port="port5_1" and rankdate>'1jan1988'd));
   by port;
   instruments  dvix evrp;
   vsret=b0+b1*dvix+b2*evrp;
   fit vsret/ gmm kernel=(bart,2,0) vardef=n;
   ods output ParameterEstimates=estimates4  ResidSummary=fitout4;
run; 


data vixportpred;
set vixportpred;
if rvsurp>-6.33e-4 then rvsurppos=rvsurp; else rvsurppos=0;
run;

proc univariate data=vixportpred(where=(port="port5_1" and rankdate>'1jan1988'd));
var rvsurp;
run;

proc sql;
create table vix
as select distinct date, vxo 
from cboe.cboe
order by date;
quit;

data vix; set vix; dvix=vxo-lag(vxo); monthend=intnx('month',date,0,'E'); run;
proc means data=vix noprint; by monthend;  output out=vixmonth std(dvix)=dvixvol; run;
proc sql;
create table vixportpred
as select a.*, b.dvixvol
from vixportpred a left join vixmonth b 
on a.rankdate=b.monthend;
quit;

proc sort data=vixportpred; by port rankdate; run;

proc model data=vixportpred(where=(rvsurp<-6.33e-4 and rankdate>'1jan1988'd));
   by port;
   instruments  rvsurp;
   exret=b0+b1*rvsurp;
   fit exret/ gmm kernel=(bart,2,0) vardef=n;
   ods output ParameterEstimates=estimates1  ResidSummary=fitout1;
run; 

proc sort data=vixportpred; by port rankdate; run;

proc model data=vixportpred(where=(rankdate>'1jan1988'd));
   by port;
   instruments  rvsurp;
   hedgeret=b0+b1*rvsurp;
   fit hedgeret/ gmm kernel=(bart,2,0) vardef=n;
   ods output ParameterEstimates=estimates1  ResidSummary=fitout1;
run; 

proc model data=vixportpred(where=(rankdate>'1jan1988'd));
   by port;
   instruments  rvsurp evrp;
   hedgeret=b0+b1*rvsurp+b2*evrp;
   fit hedgeret/ gmm kernel=(bart,2,0) vardef=n;
   ods output ParameterEstimates=estimates2  ResidSummary=fitout2;
run; 

proc model data=vixportpred(where=(rankdate>'1jan1988'd));
   by port;
   instruments  dvix;
   hedgeret=b0+b1*dvix;
   fit hedgeret/ gmm kernel=(bart,2,0) vardef=n;
   ods output ParameterEstimates=estimates3  ResidSummary=fitout3;
run; 

proc model data=vixportpred(where=(rankdate>'1jan1988'd));
   by port;
   instruments  dvix evrp;
   hedgeret=b0+b1*dvix+b2*evrp;
   fit hedgeret/ gmm kernel=(bart,2,0) vardef=n;
   ods output ParameterEstimates=estimates4  ResidSummary=fitout4;
run; 

data hmlretpred;
set estimates1-estimates4;
run;

proc model data=vixportpred(where=(port="port5_1" and rankdate>'1jan1988'd));
   by port;
   instruments  rvsurp;
   vsret=b0+b1*rvsurp;
   fit vsret/ gmm kernel=(bart,2,0) vardef=n;
   ods output ParameterEstimates=estimates1  ResidSummary=fitout1;
run; 

proc model data=vixportpred(where=(port="port5_1" and rankdate>'1jan1988'd));
   by port;
   instruments  rvsurp evrp;
   vsret=b0+b1*rvsurp+b2*evrp;
   fit vsret/ gmm kernel=(bart,2,0) vardef=n;
   ods output ParameterEstimates=estimates2  ResidSummary=fitout2;
run; 

proc model data=vixportpred(where=(port="port5_1" and rankdate>'1jan1988'd));
   by port;
   instruments  dvix;
   vsret=b0+b1*dvix;
   fit vsret/ gmm kernel=(bart,2,0) vardef=n;
   ods output ParameterEstimates=estimates3  ResidSummary=fitout3;
run; 

proc model data=vixportpred(where=(port="port5_1" and rankdate>'1jan1988'd));
   by port;
   instruments  dvix evrp;
   vsret=b0+b1*dvix+b2*evrp;
   fit vsret/ gmm kernel=(bart,2,0) vardef=n;
   ods output ParameterEstimates=estimates4  ResidSummary=fitout4;
run; 

data vsretpred;
set estimates1-estimates4;
run;

proc model data=vixportpred(where=(port="port5_1" and rankdate>'1jan1988'd));
   by port;
   instruments  rvsurp;
   stradret=b0+b1*rvsurp;
   fit stradret/ gmm kernel=(bart,2,0) vardef=n;
   ods output ParameterEstimates=estimates1  ResidSummary=fitout1;
run; 

proc model data=vixportpred(where=(port="port5_1" and rankdate>'1jan1988'd));
   by port;
   instruments  rvsurp evrp;
   stradret=b0+b1*rvsurp+b2*evrp;
   fit stradret/ gmm kernel=(bart,2,0) vardef=n;
   ods output ParameterEstimates=estimates2  ResidSummary=fitout2;
run; 

proc model data=vixportpred(where=(port="port5_1" and rankdate>'1jan1988'd));
   by port;
   instruments  dvix;
   stradret=b0+b1*dvix;
   fit stradret/ gmm kernel=(bart,2,0) vardef=n;
   ods output ParameterEstimates=estimates3  ResidSummary=fitout3;
run; 

proc model data=vixportpred(where=(port="port5_1" and rankdate>'1jan1988'd));
   by port;
   instruments  dvix evrp;
   stradret=b0+b1*dvix+b2*evrp;
   fit stradret/ gmm kernel=(bart,2,0) vardef=n;
   ods output ParameterEstimates=estimates4  ResidSummary=fitout4;
run; 

data stradpred;
set estimates1-estimates4;
run;


proc model data=vixportpred(where=(port="port5_1" and rankdate>'1jan1988'd));
   by port;
   instruments  rvsurp;
   mktrf=b0+b1*rvsurp;
   fit mktrf/ gmm kernel=(bart,2,0) vardef=n;
   ods output ParameterEstimates=estimates1  ResidSummary=fitout1;
run; 

proc model data=vixportpred(where=(port="port5_1" and rankdate>'1jan1988'd));
   by port;
   instruments  rvsurp evrp;
   mktrf=b0+b1*rvsurp+b2*evrp;
   fit mktrf/ gmm kernel=(bart,2,0) vardef=n;
   ods output ParameterEstimates=estimates2  ResidSummary=fitout2;
run; 

proc model data=vixportpred(where=(port="port5_1" and rankdate>'1jan1988'd));
   by port;
   instruments  dvix;
   mktrf=b0+b1*dvix;
   fit mktrf/ gmm kernel=(bart,2,0) vardef=n;
   ods output ParameterEstimates=estimates3  ResidSummary=fitout3;
run; 

proc model data=vixportpred(where=(port="port5_1" and rankdate>'1jan1988'd));
   by port;
   instruments  dvix evrp;
   mktrf=b0+b1*dvix+b2*evrp;
   fit mktrf/ gmm kernel=(bart,2,0) vardef=n;
   ods output ParameterEstimates=estimates4  ResidSummary=fitout4;
run; 

data mktpred;
set estimates1-estimates4;
run;

