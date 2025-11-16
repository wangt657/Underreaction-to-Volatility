%macro agg_disag_ts;

data ffmommonthly;
set ff.factors_monthly;
keep monthend mktrf smb umd hml rf;
monthend=intnx('month',date,-1,'E');
where date>'1jan1980'd;
run;

proc sql;
create table ffmommonthly12
as select distinct a.monthend, exp(sum(log(1+b.mktrf+b.rf)))-1 as mkt12m, 
exp(sum(log(1+b.rf)))-1 as rf12m, exp(sum(log(1+b.smb)))-1 as smb12m,
exp(sum(log(1+b.hml)))-1 as hml12m, exp(sum(log(1+b.umd)))-1 as umd12m
from ffmommonthly(keep=monthend) a left join ffmommonthly(keep=monthend mktrf rf smb umd hml) b 
on 1<=intck('month',a.monthend,b.monthend)<=12
group by a.monthend;
quit;

proc sql;
create table ffmommonthly6
as select distinct a.monthend, exp(sum(log(1+b.mktrf+b.rf)))-1 as mkt6m, 
exp(sum(log(1+b.rf)))-1 as rf6m, exp(sum(log(1+b.smb)))-1 as smb6m,
exp(sum(log(1+b.hml)))-1 as hml6m, exp(sum(log(1+b.umd)))-1 as umd6m
from ffmommonthly(keep=monthend) a left join ffmommonthly(keep=monthend mktrf rf smb umd hml) b 
on 1<=intck('month',a.monthend,b.monthend)<=6
group by a.monthend;
quit;

options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;
%crspmerge(s=m,start=1jan1980,end=31Dec2022,sfvars=permno date prc shrout ret,
sevars=exchcd shrcd ncusip);

data crsp_m; set crsp_m; monthend=intnx('month',date,0,'E'); nextmonthend=intnx('month',date,1,'E'); lagmonthend=intnx('month',date,-1,'E'); me=abs(prc)*shrout; run;

proc sort data=crsp_m; by date; run;
proc means data=crsp_m(where=(exchcd in (1) and shrcd in (10 11))) noprint; by nextmonthend; output out=sizebkp p20(me)=me20 p50(me)=me50; run;

data tmp;
set ibes.statsumu_epsus;
where fpi='0' and fiscalp='LTG';
monthend=intnx('month',statpers,0,'E');
keep cusip monthend stdev meanest;
run;

proc sql;
create table tmp  
as select a.*, b.permno, b.me, abs(b.prc) as prc, b.exchcd
from tmp a left join crsp_m(where=(exchcd in (1 2 3) and shrcd in (10 11)))  b 
on a.cusip=b.ncusip
and a.monthend=b.nextmonthend;
quit;

proc sql;
create table tmp 
as select a.*, b.me20
from tmp a left join sizebkp b 
on a.monthend=b.nextmonthend;
quit;

data disag;
set tmp;
where not missing(me) and me>me20 and prc>=5;
drop me20;
run;

/*
proc sql;
create table disag
as select distinct a.*, b.dimbeta, b.ivol as dimivol
from disag a left join storage.dimsonbeta(keep=permno rankdate dimbeta ivol) b 
on a.permno=b.permno
and intck('month',a.monthend,b.rankdate)=-1;
quit;
*/

proc sql;
create table disag
as select a.*, b.beta as dimbeta,  b.ivol as dimivol
from disag a left join storage.welchidiovol b 
on a.permno=b.permno
and intck('month',b.rankdate,a.monthend)=1;
quit;

data disag; set disag; stockdisag=dimbeta/(dimivol**2); run;

proc sort data=disag; by monthend; run;

proc means data=disag(where=(exchcd=1)) noprint; by monthend; output out=disagbkp p50(stockdisag)=disagbkp; run;

proc sql;
create table disag 
as select a.*, b.disagbkp
from disag a left join disagbkp b 
on a.monthend=b.monthend;
quit;

data disag; set disag; if stockdisag>disagbkp then spec=1; else spec=0;  run;

data storage.disag; set disag; run;

proc sort data=storage.disag; by monthend; run;
proc means data=storage.disag(where=(not missing(dimbeta))) noprint; by monthend; var stdev meanest; weight dimbeta; output out=disagts mean=stdev meanest; run;

data storage.disagts; set disagts; format monthend yymmdd10.; run;

proc sort data=storage.disagts; by monthend; run;
data storage.disagts; set storage.disagts; disagdiff=stdev-lag(stdev); run;

/*
proc sgplot data=disagts(where=(monthend>'1jan1986'd)) NOWALL; 
series x=monthend y=stdev/ lineattrs=(thickness=2   pattern=shortdash);
run;
*/

%mend;
 
