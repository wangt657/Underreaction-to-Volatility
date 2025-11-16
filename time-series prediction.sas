libname mydata '/home/ou/wangt657/data';

proc sql;
create table vxo
as select distinct date, vxo
from cboe.cboe;
quit;

data vxo;
set vxo;
lagvxo=lag(vxo);
lagvxo2=lag2(vxo);
lagvxo5=lag5(vxo);
dvxo=vxo-lagvxo;
run;

proc sql;
create table vxo
as select a.*, b.mktrf 
from vxo a left join ff.factors_daily b 
on a.date=b.date;
quit;

*lagvxo lagvxo2 lagvxo5;
proc reg data=vxo; 
model dvxo=mktrf lagvxo lagvxo2 lagvxo5;
output out=vxores residual=rvxo;
run;

data mktret;
set ff.factors_daily;
where date>'1jan1980'd;
lagdate=lag(date);
lagmkt=lag(mktrf);
run;

proc sql;
create table vxores
as select a.date, a.rvxo, b.mktrf, b.lagmkt, a.dvxo
from vxores a left join mktret b 
on a.date=b.lagdate;
quit;

proc model data=vxores(where=('1jan1986'd<date<'1jan2021'd));
			   instruments rvxo lagmkt;
			    mktrf=b0+b1*rvxo+b2*lagmkt;
			   fit mktrf/ gmm kernel=QS;
			   ods output ParameterEstimates=estimates;
run; quit;
				
data vxores;
set vxores; monthend=intnx('month',date,0,'E');
if (lagmkt>0 and dvxo>0) or (lagmkt<0 and dvxo<0) then surpdvxo=dvxo; else surpdvxo=0; run;
run;

proc means data=vxores(where=(day(date)>0)) noprint; by monthend; 
output out=vxoresm mean(rvxo)=rvxo sum(surpdvxo)=surpdvxo; run;

proc sql;
create table vxoresm 
as select a.*, b.mktrf
from vxoresm a left join ff.factors_monthly b 
on intck('month',a.monthend,b.dateff)=1;
quit;

proc sql;
create table vxoresm 
as select a.*, b.mktrf as mktrf2
from vxoresm a left join ff.factors_monthly b 
on intck('month',a.monthend,b.dateff)=2;
quit;

proc sql;
create table vxoresm 
as select a.*, b.mktrf as mktrf3
from vxoresm a left join ff.factors_monthly b 
on intck('month',a.monthend,b.dateff)=3;
quit;

proc sql;
create table vxoresm 
as select a.*, b.mktrf as lagmktrf
from vxoresm a left join ff.factors_monthly b 
on intck('month',a.monthend,b.dateff)=0;
quit;

data vxoresm;
set vxoresm;
rvxojump=abs(rvxo)*rvxo;
if rvxo>0 then rvxopos=rvxo; else rvxopos=0; 
if rvxo>0 then rvxoposjump=rvxojump; else rvxoposjump=0; 
run;

proc sort data=vxoresm; by monthend; run;
proc model data=vxoresm(where=('1jan1986'd<monthend<'1jan2021'd));
			   instruments rvxo lagmktrf;
			    mktrf3=b0+b1*rvxo+b2*lagmktrf;
			   fit mktrf3/ gmm kernel=QS;
			   ods output ParameterEstimates=estimates1;
run; quit;
proc model data=vxoresm(where=('1jan1986'd<monthend<'1jan2021'd));
			   instruments surpdvxo lagmktrf ;
			    mktrf=b0+b1*surpdvxo+b2*lagmktrf;
			   fit mktrf/ gmm kernel=QS;
			   ods output ParameterEstimates=estimates1;
run; quit;
proc model data=vxoresm(where=('1jan1986'd<monthend<'1jan2021'd));
			   instruments rvxo rvxopos ;
			    mktrf=b0+b1*rvxo+b2*rvxopos;
			   fit mktrf/ gmm kernel=QS;
			   ods output ParameterEstimates=estimates2;
run; quit;
proc model data=vxoresm(where=('1jan1986'd<monthend<'1jan2021'd));
			   instruments rvxo rvxojump rvxopos;
			    mktrf=b0+b1*rvxo+b2*rvxojump+b3*rvxopos;
			   fit mktrf/ gmm kernel=QS;
			   ods output ParameterEstimates=estimates3;
run; quit;


proc sql;
create table vxoresm 
as select a.*, b.vrp, b.evrp, b.iv, b.rv, a.rvxo*b.iv as rvxocrs
from vxoresm a left join mydata.vrp b 
on a.monthend=b.monthenddate;
quit;

proc model data=vxoresm(where=('1jan1986'd<monthend<'1jan2021'd));
			   instruments rvxo rvxocrs iv;
			    mktrf=b0+b5*rvxo+b6*rvxocrs+b7*iv;
			   fit mktrf/ gmm kernel=QS;
			   ods output ParameterEstimates=estimates3;
run; quit;

proc corr data=vxoresm; var rvxojump rvxo vrp;run;

*****************************************************************************;


proc sql;
create table vxo
as select distinct date, vxo, intnx('month',date,0,'E') format yymmdd10. as monthend
from cboe.cboe;
quit;

proc sort data=vxo; by monthend date; run;

proc sort data=vxo nodupkey out=vxomonth; by monthend; run;

data vxomonth;
set vxomonth;
lagvxo=0.5*lag(vxo);
dvxo=vxo-lag(vxo);
lagvxo2=0.5**2*lag2(vxo);
lagvxo3=0.5**3*lag3(vxo);
lagvxo4=0.5**4*lag4(vxo);
lagvxo5=0.5**5*lag5(vxo);
lagvxo6=0.5**6*lag6(vxo);
vxoexp=sum(vxo,lagvxo, lagvxo2,lagvxo3,lagvxo4,lagvxo5);
vxoexp2=sum(lagvxo, lagvxo2,lagvxo3,lagvxo4,lagvxo5, lagvxo6);
run;

proc reg data=vxomonth(where=(monthend<'1jan2020'd)); 
model vxo=lagvxo;
output out=vxomonth residual=dvxores;
run;

proc sql;
create table vxomonth
as select a.*, b.dvxo as futdvxo
from vxomonth a left join vxomonth b 
on intck('month',a.monthend,b.monthend)=1;
quit;

proc sql;
create table vxomonth
as select a.*, b.mktrf
from vxomonth a left join ff.factors_monthly b 
on intck('month',a.monthend,b.date)=1;
quit;

proc univariate data=vxomonth; var vxo dvxo; run;


proc model data=vxomonth(where=(35>lagvxo>18 and 4>dvxo>0));
			   instruments dvxo lagvxo;
			    mktrf=b0+b5*dvxo+b4*lagvxo;
			   fit mktrf/ gmm kernel=QS;
			   ods output ParameterEstimates=estimates3;
run; quit;

proc model data=vxomonth(where=(18>lagvxo and 0>dvxo>-4));
			   instruments dvxo lagvxo;
			    mktrf=b0+b5*dvxo+b4*lagvxo;
			   fit mktrf/ gmm kernel=QS;
			   ods output ParameterEstimates=estimates3;
run; quit;


proc model data=vxomonth(where=(35>lagvxo>18 and 4>dvxo>0));
			   instruments /intonly;
			    mktrf=b0;
			   fit mktrf/ gmm kernel=QS;
			   ods output ParameterEstimates=estimates3;
run; quit;



		