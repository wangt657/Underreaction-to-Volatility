options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;

%let START=01JAN1984;  
%let END  =31DEC2020;
%let sfilter = ;
%let msfvars = permno date  ret ;
%let msevars = exchcd shrcd  ;

%crspmerge(s=m,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

proc sql;
create table regdata
as select a.permno,a.date as form_date, intnx('month',b.date,0,'E') as date, b.ret
from crsp_m(where=(exchcd in (1 2 3) and shrcd in (10,11))) a left join crsp_m b 
on a.permno=b.permno
and 0<=intck('month',b.date,a.date)<=11;
quit;

proc sql;
create table regdata
as select a.*, b.mktrf
from regdata a left join (select mktrf, intnx('month',date,0,'E') as date from ff.factors_monthly where date>'1jan1983'd) b 
on a.date=b.date
order by a.permno,a.form_date;
quit;

proc reg data=regdata(where=(not missing(ret))) edf noprint outest=monthbetas; 
by permno form_date;
model ret=mktrf;
run;

proc means data=regdata(where=(not missing(ret))) noprint; by permno form_date; var ret; output out=tmp var=variance; run;

proc sql;
create table monthbetas 
as select a.*, b.variance
from monthbetas a left join tmp b 
on a.permno=b.permno
and a.form_date=b.form_date;
quit;


data storage.monthbetas;
set monthbetas;
form_date=intnx('month',Form_date,0,'E');
run;




