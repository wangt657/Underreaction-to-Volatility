libname storage '/scratch/ou/wangtong';
 
data work.crspgibbs_raw;
  infile "/scratch/ou/wangtong/crspgibbs.csv" dsd firstobs=2 truncover lrecl=32767;
  length permno year 8 kSample_c $2 c beta varu sdu 8 exchcd shrcd 8 cfacpr 8
         firstDate lastDate $7 nDays nTradeDays 8;
  informat c beta varu sdu best32.;
  input permno year kSample_c $ c beta varu sdu exchcd shrcd cfacpr firstDate $ lastDate $ nDays nTradeDays;
run;

data work.crspgibbs;
  set work.crspgibbs_raw;
  if kSample_c = '**' then kSample = .;
  else kSample = input(kSample_c, best32.);
  drop kSample_c;
run;

proc sql;
create table gibbscomp
as select a.permno, a.year, a.ksample, a.c, b.c as c2
from crspgibbs(where=(year in (2015 2018))) a left join storage.tc_00_23 b 
on a.permno=b.permno
and a.year=b.year
and a.ksample=b.ksample;
quit;

proc corr data=gibbscomp; var c c2; run;

%ivol(1986);

%let repfilter= shrcd in (10 11) and  compme>me20 and filterprc>1; 

%let sfilter = (exchcd in (1 2 3) and shrcd in (10 11));
%let START=31Dec&1985;  
%let END  =31Jan&2024;
%let msfvars = permno date ret prc shrout;
%let msevars = exchcd shrcd;

%crspmerge(s=m,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);


data crsp_m; set crsp_m; lagmonthend=intnx('month',date,-1,'E'); 
monthend=intnx('month',date,0,'E');
me=abs(prc*shrout); 
drop date;
run;

proc sql;
create table crsp_m
as select a.*, b.ivol
from crsp_m a left join storage.ivol b 
on a.permno=b.permno
and a.monthend=b.rankdate;
quit;


 
data tmp; 
set storage.vixbetaallstk;
where &repfilter;
keep permno rankdate vixbetaneg vixbetapos meone;
run;  
 
proc sort data=tmp; by rankdate; run;
proc rank data=tmp groups=5 out=tmp2;
by rankdate;
var vixbetaneg;
ranks vnr;
run;
proc sort data=tmp2; by rankdate vnr; run;
proc rank data=tmp2 groups=5 out=tmp3;
by rankdate vnr;
var vixbetapos;
ranks vpr;
run;

proc sql;
create table tmp3
as select a.*, b.ivol
from tmp3 a left join storage.ivol b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;

proc sql;
create table tmp3
as select a.*, b.ret, b.monthend as retdate
from tmp3 a left join crsp_m b 
on a.permno=b.permno
and a.rankdate=b.lagmonthend;
quit;

data positions;
set tmp3;
where vpr in (0 4);
if vpr=0 then side="S"; else side="L";
weight=meone;
yyyymm=year(retdate)*100+month(retdate);
keep yyyymm permno side weight;
run;


data returns; 
set tmp3; 
where  vpr in (0 4);
yyyymm=year(retdate)*100+month(retdate);
keep yyyymm permno ret;
run;


data crsp_monthly;
set crsp_m; 
nextmonth=intnx('month',monthend,1,'E');
yyyymm=year(nextmonth)*100+month(nextmonth);
keep yyyymm permno me ivol;
run;

%let workpath=/home/ou/wangt657/Underreaction to volatility;

proc export data=positions outfile="&workpath/Python/Output/positions.csv" 
dbms=csv replace; run;


proc export data=returns outfile="&workpath/Python/Output/returns.csv" 
dbms=csv replace; run;


proc export data=crsp_monthly outfile="&workpath/Python/Output/crsp_monthly.csv" 
dbms=csv replace; run;







 