%macro tspredict(portdata, rvrange=0 1, optret=vsret); 

ods exclude all;
ods noresults;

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
as select a.*, b.rvsurp as rvsurp, b.lagrvsurp, b.lagrvsurp2, b.lagrvsurp3, b.lagrvsurp4, 
b.rvsurp+b.lagrvsurp+b.lagrvsurp2 as rvsurpq, b.rvsurp+b.lagrvsurp+b.lagrvsurp2+b.lagrvsurp3+b.lagrvsurp4 as rvsurplong
from &portdata a left join storage.rvpred b 
on intck('month',b.monthend,a.rankdate)=1;
quit;

proc sql;
create table vixportpred
as select a.*,  b.rvexp as rvexp, b.rvhat as rvhat, b.drvhat, b.drvhat2, b.drvhat3, b.drvhat4, b.drvhat5,
drvhat+drvhat2+drvhat3 as drvhatq, drvhat+drvhat2+drvhat3+drvhat4+drvhat5 as drvhatlong
from vixportpred a left join storage.rvpred b 
on intck('month',b.monthend,a.rankdate)=0;
quit;

proc sql;
create table vixportpred
as select a.*, b.evrp
from vixportpred a left join storage.vrp b 
on b.monthend=a.rankdate;
quit;

proc sql;
create table vixportpred
as select a.*, b.dvix 
from vixportpred a left join storage.vixeom b 
on intck('month',b.monthend,a.rankdate)=1;
quit;

proc sql;
create table vixportpred
as select a.*, b.vsret*100 as vsret
from vixportpred a left join vsr b 
on a.rankdate=b.monthend;
quit;

proc sql;
create table vixportpred
as select a.*, b.vsr*100 as vsr
from vixportpred a left join storage.vswap b 
on intck('month',a.rankdate,b.monthend)=1;
quit;

proc sql;
create table vixportpred
as select a.*, b.strad1m*100 as stradret
from vixportpred a left join storage.straddlereturnsm  b 
on intck('month',a.rankdate,b.monthend)=1;
quit;


proc means data=vixportpred(where=(port="port5_1" and rankdate>'1jan1988'd)); var rvsurp ;
 output out=tmp  p50=rvsurpmed; run;
 

data vixportpred;
set vixportpred;
if _n_=1 then set tmp(keep=rvsurpmed);
if rvsurp>rvsurpmed then rvhigh=1; else rvhigh=0;
run; 


proc means data=vixportpred(where=(port="port5_1" and rankdate>'1jan1988'd and rvhigh in (&rvrange))); 
var rvsurp rvexp rvhat evrp dvix drvhat drvhat2 drvhat3 drvhat4 drvhat5 lagrvsurp lagrvsurp2 lagrvsurp3 lagrvsurp4 drvhatq drvhatlong rvsurpq rvsurplong;
output out=tmp 
mean=rvsurpm rvexpm rvhatm evrpm dvixm drvhatm drvhat2m drvhat3m drvhat4m drvhat5m lagrvsurpm lagrvsurp2m lagrvsurp3m lagrvsurp4m drvhatqm drvhatlongm rvsurpqm rvsurplongm 
std=rvsurpsd rvexpsd rvhatsd evrpsd dvixsd drvhatsd drvhat2sd drvhat3sd drvhat4sd drvhat5sd lagrvsurpsd lagrvsurp2sd lagrvsurp3sd lagrvsurp4sd  drvhatqsd drvhatlongsd rvsurpqsd rvsurplongsd; 
run;
 

data vixportpred;
set vixportpred(where=(rankdate>'1jan1988'd and rvhigh in (&rvrange)));
if _n_=1 then set tmp(keep=rvsurpm rvexpm rvhatm evrpm dvixm drvhatm drvhat2m drvhat3m drvhat4m drvhat5m lagrvsurpm lagrvsurp2m lagrvsurp3m lagrvsurp4m drvhatqm drvhatlongm rvsurpqm rvsurplongm
rvsurpsd rvexpsd rvhatsd evrpsd dvixsd drvhatsd drvhat2sd drvhat3sd drvhat4sd drvhat5sd lagrvsurpsd lagrvsurp2sd lagrvsurp3sd lagrvsurp4sd  drvhatqsd drvhatlongsd rvsurpqsd rvsurplongsd);
run; 

data vixportpred;
set vixportpred;

rvsurpz=(rvsurp-rvsurpm)/rvsurpsd;
rvexpz=(rvexp-rvexpm)/rvexpsd;
rvhatz=(rvhat-rvhatm)/rvhatsd;
evrpz=(evrp-evrpm)/evrpsd;
dvixz=(dvix-dvixm)/dvixsd;

drvhatz=(drvhat-drvhatm)/drvhatsd;
drvhat2z=(drvhat2-drvhat2m)/drvhat2sd;
drvhat3z=(drvhat3-drvhat3m)/drvhat3sd;
drvhat4z=(drvhat4-drvhat4m)/drvhat4sd;
drvhat5z=(drvhat5-drvhat5m)/drvhat5sd;
drvhatqz=(drvhatq-drvhatqm)/drvhatqsd;
drvhatlongz=(drvhatlong-drvhatlongm)/drvhatlongsd;


lagrvsurpz=(lagrvsurp-lagrvsurpm)/lagrvsurpsd;
lagrvsurp2z=(lagrvsurp2-lagrvsurp2m)/lagrvsurp2sd;
lagrvsurp3z=(lagrvsurp3-lagrvsurp3m)/lagrvsurp3sd;
lagrvsurp4z=(lagrvsurp4-lagrvsurp4m)/lagrvsurp4sd;
rvsurpqz=(rvsurpq-rvsurpqm)/rvsurpqsd;
rvsurplongz=(rvsurplong-rvsurplongm)/rvsurplongsd;

run;

proc sql;
create table vixportpred
as select a.*, b.exret as lagexret
from vixportpred a left join vixportpred b 
on a.port=b.port
and intck('month',b.rankdate,a.rankdate)=1;
quit;
 
proc sort data=vixportpred; by port rankdate; run;

data storage.vixportpred;set vixportpred; format rankdate yymmdd10.;run;

%regression(vixportpred(where=(port="port5_1" and rankdate>'1jan1988'd)), 
mktrf, rvsurpz dvixz, nw=2, outname=reg1);
%regression(vixportpred(where=(port="port5_1" and rankdate>'1jan1988'd)), 
mktrf, rvhatz rvexpz, nw=2, outname=reg2);
%regression(vixportpred(where=(port="port5_1" and rankdate>'1jan1988'd)), 
mktrf, drvhatz dvixz , nw=2, outname=reg3);
%regression(vixportpred(where=(port="port5_1" and rankdate>'1jan1988'd)), 
mktrf, drvhatz drvhat2z drvhat3z drvhat4z drvhat5z, nw=2, outname=reg4);
%regression(vixportpred(where=(port="port5_1" and rankdate>'1jan1988'd)), 
mktrf, rvsurpz lagrvsurpz lagrvsurp2z lagrvsurp3z lagrvsurp4z, nw=2, outname=reg5);

proc sort data=reg1; by paraname _name_; run;
proc sort data=reg2; by paraname _name_; run;
proc sort data=reg3; by paraname _name_; run;
proc sort data=reg4; by ind _name_; run;
proc sort data=reg5; by ind _name_; run;

data reg; 
merge reg1(keep= coef paraname _name_) 
reg2(keep= coef paraname _name_ rename=(coef=coef2)) 
reg3(keep= ind coef paraname _name_ rename=(coef=coef3));
by paraname _name_;
run;

proc sort data=reg out=storage.mktreg(drop=ind _name_); by ind _name_;  run;

data storage.mktregalt;
merge reg4(keep=coef paraname _name_ rename=(coef=drvcoef paraname=drvpara _name_=drvname)) 
reg5(keep=coef paraname _name_ rename=(coef=rvscoef paraname=rvspara _name_=rvsname));
run;


%regression(vixportpred(where=(port="port5_1" and rankdate>'1jan1988'd)), 
&optret, rvsurpz dvixz, nw=2, outname=reg1);
%regression(vixportpred(where=(port="port5_1" and rankdate>'1jan1988'd)), 
&optret, rvhatz rvexpz, nw=2, outname=reg2);
%regression(vixportpred(where=(port="port5_1" and rankdate>'1jan1988'd)), 
&optret, drvhatz dvixz , nw=2, outname=reg3);

%regression(vixportpred(where=(port="port5_1" and rankdate>'1jan1988'd)), 
&optret, drvhatz drvhat2z drvhat3z drvhat4z drvhat5z, nw=2, outname=reg4);

%regression(vixportpred(where=(port="port5_1" and rankdate>'1jan1988'd)), 
&optret, rvsurpz lagrvsurpz lagrvsurp2z lagrvsurp3z lagrvsurp4z, nw=2, outname=reg5);


proc sort data=reg1; by paraname _name_; run;
proc sort data=reg2; by paraname _name_; run;
proc sort data=reg3; by paraname _name_; run;
proc sort data=reg4; by ind _name_; run;
proc sort data=reg5; by ind _name_; run;

data reg; 
merge reg1(keep= coef paraname _name_) 
reg2(keep= coef paraname _name_ rename=(coef=coef2)) 
reg3(keep= ind coef paraname _name_ rename=(coef=coef3));
by paraname _name_;
run;

proc sort data=reg out=storage.vsreg(drop=ind _name_); by ind _name_;  run;

data storage.vsregalt;
merge reg4(keep=coef paraname _name_ rename=(coef=drvcoef paraname=drvpara _name_=drvname)) 
reg5(keep=coef paraname _name_ rename=(coef=rvscoef paraname=rvspara _name_=rvsname));
run;


%let portlist=port1 port2 port3 port4 port5 port5_1;

%do i = 1 %to 6;

	%let portname=%scan(&portlist,&i," ");
	
	%regression(vixportpred(where=(port="&portname" and rankdate>'1jan1988'd)), 
	exret, rvsurpz dvixz, nw=2, outname=reg1);
	%regression(vixportpred(where=(port="&portname" and rankdate>'1jan1988'd)), 
	exret, drvhatz dvixz, nw=2, outname=reg2);
	%regression(vixportpred(where=(port="&portname" and rankdate>'1jan1988'd)), 
	exret, mktrf rvsurpz dvixz , nw=2, outname=reg3);
	%regression(vixportpred(where=(port="&portname" and rankdate>'1jan1988'd)), 
	exret, mktrf rvsurpqz dvixz, nw=2, outname=reg4);
	%regression(vixportpred(where=(port="&portname" and rankdate>'1jan1988'd)), 
	exret, mktrf rvsurplongz dvixz, nw=2, outname=reg5);
	%regression(vixportpred(where=(port="&portname" and rankdate>'1jan1988'd)), 
	exret, rvsurpz dvixz lagexret, nw=2, outname=reg6);
	
	%if &i=1 %then %do;
	
		data model1;
		set reg1;
		keep paraname coef;
		run;
		data model2;
		set reg2;
		keep paraname coef;
		run;
		data model3;
		set reg3;
		keep paraname coef;
		run;
		data model4;
		set reg4;
		keep paraname coef;
		run;
		data model5;
		set reg5;
		keep paraname coef;
		run;
		data model6;
		set reg6;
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
		data model3;
		merge model3 reg3(keep=paraname coef rename=(coef=coef&i));
		run;
		data model4;
		merge model4 reg4(keep=paraname coef rename=(coef=coef&i));
		run;
		data model5;
		merge model5 reg5(keep=paraname coef rename=(coef=coef&i));
		run;
		data model6;
		merge model6 reg6(keep=paraname coef rename=(coef=coef&i));
		run;
	%end;

%end;

data storage.model1; set model1; run;
data storage.model2; set model2; run;
data storage.model3; set model3; run;
data storage.model4; set model4; run;
data storage.model5; set model5; run;
data storage.model6; set model6; run;

ods exclude none;
ods results;

%mend;

