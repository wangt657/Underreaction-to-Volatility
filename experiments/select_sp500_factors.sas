options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;
%crspmerge(s=d,start=1jan1986,end=31Dec2022,sfvars=permno date ret prc,
sevars=exchcd shrcd shrout ticker);

data crsp_d; set crsp_d; monthend=intnx('month',date,0,'E'); me=abs(prc*shrout); run;


options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;
%crspmerge(s=m,start=1jan1986,end=31Dec2022,sfvars=permno permco date prc ret,
sevars=exchcd shrcd shrout);

data crsp_m2; set crsp_m; where month(date)=5 and exchcd in (1 2 3 4 10 13 16 17) and shrcd in (10 11); me=abs(prc*shrout);  
 drop exchcd shrcd; run;


proc sort data=crsp_m2; by permco date; run;
proc means data=crsp_m2 noprint; var me; by permco date; output out=crsp_m2 sum=me; run;

proc sort data=crsp_m2;
    by date descending me;
run;

data crsp_m2;
    set crsp_m2;
    by date descending me;
    if first.date then count = 0;
    count + 1;
    if count<=3000;
    year=year(date);
run;

data crsp_m; set crsp_m; 
monthend=intnx('month',date,0,'E');
lagmonthend=intnx('month',date,-1,'E');
year=year(intnx('month',date,-6,'E')); run;


proc sql;
create table crsp_m
as select a.*,  b.count
from crsp_m a left join crsp_m2 b 
on a.permco=b.permco
and a.year=b.year;
quit;


proc sql;
create table crsp_m
as select a.*, b.permno as permsp
from crsp_m a left join crsp.dsp500list_v2 b 
on a.permno=b.permno
and b.mbrstartdt<=a.date<=b.mbrenddt;
quit;

proc sql;
create table crsp_m
as select a.*, abs(b.prc*b.shrout) as lagme
from crsp_m a left join crsp_m b 
on a.permno=b.permno
and a.lagmonthend=b.monthend;
quit;

data crsp_m; set crsp_m; where not missing(permsp) or not missing(count);
if not missing(permsp) then index=1; 
else if count<=1000 then index=2;
else index=3; 
run;

proc sql;
create table crsp_d2
as select a.permno, a.monthend, a.index, b.ret, b.date, b.me/(1+b.ret) as dme
from crsp_m a left join crsp_d(where=(ret>=-1)) b 
on a.permno=b.permno
and a.monthend=b.monthend;
quit;

/*
proc sort data=crsp_d2; by permno monthend date; run;

data crsp_d3; set crsp_d2; retain mecum lagret;
by permno monthend;
if first.permno or first.monthend then do; mecum=mendme; lagret=ret; end;
else do; mecum=mecum*(1+lagret); lagret=ret; end;
run;
*/

libname storage '/scratch/ou/wangtong';
proc sort data=crsp_m; by date index; run;
proc means data=crsp_m(where=(not missing(lagme) and ret>=-1)) noprint;  by date index; var ret; weight lagme; output out=storage.monthlyindex mean=ret; run;

proc sort data=crsp_d2; by date index; run;
proc means data=crsp_d2(where=(not missing(dme))) noprint;  by date index; var ret; weight dme; output out=storage.dailyindex mean=ret; run;

proc sql;
create table tmp
as select * 
from (select intnx('month',date,0,'E') as monthend, index, date, ret from storage.dailyindex ) 
group by index, monthend
having date=max(date);
quit;

proc sql;
create table storage.monthlyindex
as select a.*, b.ret as ldret
from storage.monthlyindex a left join tmp b
on a.index=b.index
and intck('month',a.date,b.date)=0;
quit;

/*
proc means data=crsp_d3 noprint;  by date index; var ret; output out=storage.dailyindexew mean=ret; run;
proc means data=crsp_d3(where=(not missing(mecum))) noprint;  by date index; var ret; weight mecum; output out=storage.dailyindex1 mean=ret; run;
*/

data vix;
set cboe.cboe;
monthend=intnx('month',date,0,'E');
keep date monthend vix;
run;

proc sort data=vix nodupkey; by date; run;
data vix; set vix; dvix=vix-lag(vix); run;

proc sql;
create table vix as select *, max(date) as mdate from vix group by monthend; quit;

proc means data=vix(where=(date^=mdate)) noprint; var dvix; by monthend; output out=vixm sum=dvix; run; 

proc sql;
create table vixm
as select a.*, (1+b.ret)/(1+b.ldret)-1 as lagret, b.index
from vixm a left join storage.monthlyindex b 
on intck('month',a.monthend,b.date)=0;
quit;

proc sql;
create table vixm
as select a.*, b.ret 
from vixm a left join storage.monthlyindex b 
 on a.index=b.index
 and intck('month',a.monthend,b.date)=1;
 quit;


data vixm; set vixm; if dvix>0 then dvixpos=dvix; else dvixpos=0; run;
proc sort data=vixm; by index; run;

proc model data=vixm(where=(not missing(index) and monthend>'1jan2001'd));
   by index;
   instruments dvix dvixpos lagret;
   ret=b0+b1*dvix+b2*dvixpos+b3*lagret; 
   fit ret/ gmm kernel=(bart,2,0) vardef=n;
   ods output ParameterEstimates=estimates;
run; 
 
 
data tmp; set crsp_d; where ticker="SPY"; run; 

