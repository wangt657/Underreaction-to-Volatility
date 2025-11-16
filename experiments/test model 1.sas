libname storage '/scratch/ou/wangtong';
%global workpath;
%let workpath=/home/ou/wangt657/Underreaction to volatility;
%let beginyear=1986;
%let endyear=2020;

%include "&workpath/macros/portrettable.sas";
%include "&workpath/macros/portreturn.sas";
%include "&workpath/macros/portchar.sas";

%portrettable(vixbeta, vixbeta, vixout, ng=5, keepportret=1, portretname=vixportm, 
begindate='1Jan1986'd,enddate='31Dec2020'd, datafilter=filterprc>5 and exchcd^=3, doublesort=1, dsvar=mktbetasingle, 
betalist=vixbeta  mktbeta ,longterm=6, charnw=1);

data vixmonth;
set storage.vixfactorday1; 
monthend=intnx('month',futdate,0,'E');
vxo2=vxo**2;
run;

proc sort data=vixmonth; by monthend; run;

proc means data=vixmonth noprint; by monthend; output out=vixmonth std(vxo2)=vxostd var(vxo2)=vxovar mean(vxo2)=vxomean; run;

proc sql;
create table vixmonth
as select a.*, a.vxostd/a.vxomean as vxostd2, b.exret
from vixmonth a left join storage.vixportm1(where=(port="port5_1")) b 
on intck('month',a.monthend,b.rankdate)=0;
quit;

proc model data=vixmonth(where=('1jan1993'd<=monthend<='31dec2020'd ));
         instruments vxostd2;
         exret=b0+b2*vxostd2;
	 fit exret/ gmm kernel=(bart,1,0);
         ods output ParameterEstimates=estimates1  ResidSummary=fitout1;
run; quit;



%asymvixbetas(1986,2020,postrank=0,version=2);




