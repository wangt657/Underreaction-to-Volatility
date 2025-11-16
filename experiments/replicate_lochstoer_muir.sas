libname storage '/scratch/ou/wangtong';

proc import dbms=csv datafile="/home/ou/wangt657/data/Raw/GH_CFO_Survey_SP.csv" 
out=cfo_sp replace;run;

data cfo_sp;
set cfo_sp;
qenddate=intnx('month',mdy(3*quarter, 1, year),0,'E');
format qenddate yymmdd10.;
surveyvar=(sp_1_high-sp_1_low)**2;
keep qenddate surveyvar;
run;

data sp;
set crspa.dsp500;
where '1jan2024'd>caldt>'1jan1986'd;
monthend=intnx('month',caldt,0,'E');
keep monthend caldt sprtrn;
run;

proc sort data=sp; by monthend; run;
proc means data=sp noprint; by monthend; var sprtrn; output out=monthlyrv var=spvar; run;

proc sql;
create table cfo_sp
as select a.*, b.spvar*10000 as spvar, b.monthend, intck('month',b.monthend,a.qenddate) as nlag
from cfo_sp a left join monthlyrv b 
on 0<=intck('month',b.monthend,a.qenddate)<=11;
quit;

proc sort data=cfo_sp; by qenddate nlag; run;


data cfo_sp;
set cfo_sp;
lagvar = cats('VAR', put(nlag, 8.));
keep qenddate surveyvar spvar lagvar;
run;


proc transpose data=cfo_sp out=cfo_sp2;
by qenddate surveyvar;
var spvar;
id lagvar; 
run;

proc sort data=cfo_sp2; by qenddate ; run;
data cfo_sp2; set cfo_sp2; drop qenddate _name_; where not missing(surveyvar) and not missing(var0); run;

proc export data=cfo_sp2
outfile="&workpath/tables/update2024/cfovar.csv" dbms=csv replace; run;


data rvpred;
set storage.rvpredupdate;
keep rvhat monthend;
run;


data sp;
set crspa.dsp500;
where '1jan2024'd>caldt>'1jan1986'd;
monthend=intnx('month',caldt,0,'E');
keep monthend caldt sprtrn;
run;

proc sort data=sp; by monthend; run;
proc means data=sp noprint; by monthend; var sprtrn; output out=monthlyrv var=rvhat; run;


proc sql;
create table mktpred
as select a.date, a.mktrf, b.rvhat, intck('month',b.monthend,a.date) as nlag
from ff.factors_monthly(where=(date>'1jan1992'd) keep=date mktrf) a left join rvpred b 
on 1<=intck('month',b.monthend,a.date)<=6;
quit;

proc sort data=mktpred; by date nlag; run;
data mktpred(keep=date mktrf rvhat lagvar); set mktpred; where not missing(nlag); lagvar=cats('VAR',put(nlag,8.)); run;

proc transpose data=mktpred out=mktpred;
by date mktrf;
var rvhat;
id lagvar; 
run;

data mktpred; 
set mktpred;
subexp=.5*var1+var2*(.5**2)+var3*(.5**3)+var4*(.5**4)+var5*(.5**5)+var6*(.5**6);
run;

proc model data=mktpred(where=(1992<=year(date)<=2020));
   instruments var1 subexp;
   mktrf=b0+b1*var1+b2*subexp;
   fit mktrf/ gmm kernel=qs vardef=n;
   ods output ParameterEstimates=estimates;
run; 

data tmp; set mktpred(where=(1992<=year(date)<2020)); run;

proc sort data=tmp nodupkey; by date; run;
