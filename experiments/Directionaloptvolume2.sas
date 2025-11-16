libname storage '/scratch/ou/wangtong';
%include '/home/ou/wangt657/OptionMetrics/expfridays.sas';
%include '/home/ou/wangt657/OptionMetrics/atmiv.sas';
%include '/home/ou/wangt657/OptionMetrics/monthlyoptvol_aggivs.sas';

%atmiv(1996,2021);

%expfridays();
data atmiv; set storage.atmiv;where intck('month',date,exdate) in (1 2); term=intck('month',date,exdate);  run;
data atmiv; set atmiv ; expwkend=intnx('week',exdate,0,'E');run;

proc sql;
create table atmiv 
as select a.*
from atmiv a, expfridays b
where a.expwkend=b.expdate;
quit;

proc sql;
create table atmiv
as select a.*, b.index_flag
from atmiv a left join optionm.securd b
on a.secid=b.secid;
quit;

data atmiv(drop=index_flag); 
set atmiv; 
ivsprd=call_iv-put_iv; 
ivsprd2=call_iv/put_iv; 
where index_flag="0"; 
run;

proc sort data=atmiv nodupkey; by secid date exdate; run;

data dates;
set ff.factors_daily;
where date>'1jan1996'd;
monthend=intnx('month',date,0,'E');
keep date monthend;
run;

proc sort data=dates; by monthend descending date; run;

data dates; set dates; 
retain ind;
by monthend;
if first.monthend then ind=1;
else ind=ind+1;
run;

proc sql;
create table atmiv
as select a.*, b.ind, b.monthend
from atmiv a left join dates b 
on a.date=b.date;
quit;

proc sort data=atmiv; by secid exdate monthend; run;
*(where=(ind<=5));

proc means data=atmiv noprint; by secid exdate monthend term; 
var ivsprd ivsprd2; output out=ivsprd median=ivsprd ivsprd2; run;

proc sql;
create table ivsprd1
as select a.secid, a.monthend, a.ivsprd as ivs1a, a.ivsprd2 as ivs1b, a.ivsprd-b.ivsprd as divs1
from ivsprd(where=(term=1)) a left join ivsprd(where=(term=1)) b 
on a.secid=b.secid
and intck('month',b.monthend,a.monthend)=1
order by a.secid, a.monthend;
quit;

proc sql;
create table ivsprd2
as select a.secid, a.monthend, a.ivsprd as ivs2a, a.ivsprd2 as ivs2b, a.ivsprd-b.ivsprd as divs2
from ivsprd(where=(term=2)) a left join ivsprd(where=(term=2)) b 
on a.secid=b.secid
and intck('month',b.monthend,a.monthend)=1
order by a.secid, a.monthend;
quit;

proc sql;
create table ivsprd3
as select a.secid, a.monthend, a.ivsprd-b.ivsprd as divs3
from ivsprd(where=(term=1)) a left join ivsprd(where=(term=2)) b 
on a.secid=b.secid
and intck('month',b.monthend,a.monthend)=1
order by a.secid, a.monthend;
quit;

data divspread;
merge ivsprd1 ivsprd2 ivsprd3;
by secid monthend;
run;

proc sql;
create table divspreadname
as select distinct a.secid, monthend, b.permno, b.score 
from (select distinct secid, monthend from divspread) a left join storage.oclink b
on a.secid=b.secid
and b.startdate<=a.monthend<=b.enddate;
quit;

proc sql;
create table divspreadname2
as select distinct a.*,  b.permno as permno2, b.score as score2, a.monthend-b.startdate as nlap, 
min(a.monthend-b.startdate) as mnlap
from divspreadname(where=(permno=.)) a left join storage.oclink b
on a.secid=b.secid
and b.startdate<=a.monthend
group by a.secid,a.monthend;
quit;

data divspreadname2;
set divspreadname2;
where permno2^=. and nlap=mnlap;
permno=permno2;
score=score2;
drop permno2 score2 nlap mnlap;
run;

data divspreadname;
set divspreadname(where=(permno^=.))
divspreadname2;
format monthend yymmdd10.;
run;

proc sql;
create table storage.divspread
as select a.*, b.permno, b.score
from divspread a left join divspreadname b 
on a.secid=b.secid
and a.monthend=b.monthend;
quit;


proc sql;
create table tmp
as select a.permno, a.monthend, (a.callvolume-a.putvolume)/a.stksh as cpto,
b.divs1, b.divs2, b.divs3, b.ivs1a, b.ivs1b, b.ivs2a, b.ivs2b
from storage.optvolmonth a left join storage.divspread b 
on a.secid=b.secid
and a.monthend=b.monthend;
quit;


proc sort data=tmp; by monthend; run;

proc reg data=tmp outest=tmp2 noprint;
by monthend;
model cpto=ivs1b;
run;

proc model data=tmp2;			   
  instruments /intonly;
   ivs1b=b0;
  fit ivs1b/ gmm kernel=QS;
  ods output ParameterEstimates=estimates ;
run; 












