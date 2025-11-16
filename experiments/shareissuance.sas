libname storage '/scratch/ou/wangtong';
%global workpath;
%let workpath=/home/ou/wangt657/Underreaction to volatility;

libname mydata '/home/ou/wangt657/data';

%include '/home/ou/wangt657/Short Volume Daily/Macros/shortint.sas';

%include '/home/ou/wangt657/mymacros/suefinal.sas';

%suefinal;

%shortint(1jan1986, 31Dec2022);

data storage.shortint;
set storage.shortint;
where  day(date)<20;
*where day(date)<20;
run;

proc sql;
create table dates 
as select distinct date from storage.shortint;
quit;

proc sql;
create table dates 
as select a.date, b.date as tdate
from dates a left join crsp.dsi b 
on b.date<=a.date
group by a.date
having b.date=max(b.date);
quit;

proc sql;
create table storage.shortint
as select a.*, b.tdate
from storage.shortint a left join dates b 
on a.date=b.date;
quit;

options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;
%let sfilter = (shrcd in (10,11) and exchcd in (1 2 3));

%crspmerge(s=d,start=1jan1986,end=31Dec2022,sfvars=permno date,
sevars=exchcd shrcd shrout, filters=&sfilter);

proc sql;
create table shortint
as select a.*,  a.shortint/b.shrout as sir
from storage.shortint a left join crsp_d b 
on a.permno=b.permno
and a.tdate=b.date;
quit;


data shortint; set shortint; 
monthend=intnx('month',date,0,'E');
qend=intnx('qtr',date,0,'E');
run;

proc sort data=shortint; by permno date; run;
proc sort data=shortint nodupkey; by permno monthend; run;


proc sql;
create table shortintmonth
as select distinct a.*, a.sir-mean(b.sir) as abnsir
from shortint a left join shortint b 
on a.permno=b.permno
and 1<=intck('month', b.monthend, a.monthend)<=12
group by a.permno, a.monthend;
quit;

proc sql;
create table shortintmonth
as select distinct a.*, a.sir-b.sir as dsir
from shortintmonth a left join shortintmonth b 
on a.permno=b.permno
and intck('month', b.monthend, a.monthend)=12;
quit;




options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;

%let START=01JAN1981;  
%let END  =31DEC2020;
%let sfilter = (exchcd in (1 2 3) and shrcd in (10,11));
%let msfvars = permno date  cfacshr ret vol;
%let msevars = exchcd shrcd shrout ;

%crspmerge(s=m,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

data crsp_m; set crsp_m; 
shrout2=shrout*cfacshr;
to=vol/shrout;
run;

proc sql;
create table crsp_m
as select a.*, a.shrout2/b.shrout2-1 as ni1m
from crsp_m a left join crsp_m b 
on a.permno=b.permno
and intck('month',b.date,a.date)=1;
quit;

proc sql;
create table crsp_m
as select a.*, a.shrout2/b.shrout2-1 as ni6m
from crsp_m a left join crsp_m b 
on a.permno=b.permno
and intck('month',b.date,a.date)=6;
quit;

proc sql;
create table crsp_m
as select a.*, a.shrout2/b.shrout2-1 as ni12m
from crsp_m a left join crsp_m b 
on a.permno=b.permno
and intck('month',b.date,a.date)=12;
quit;

data crsp_m; set crsp_m; 
monthend=intnx('month',date,0,'E');
monthendnext=intnx('month',date,1,'E'); 
run;

data crsp_q; set crsp_m; where month(date) in (3 6 9 12); run;

proc sql;
  create table momentum
  as select distinct a.permno, a.rankdate, exp(sum(log(1+b.ret)))-1 as mom, max(b.ret) as maxmret, mean(b.to) as tobase
  from storage.vixbeta(keep=permno rankdate) a left join crsp_m(keep=permno date ret to) b
  on a.permno=b.permno
  and 1<=intck('month',b.date,a.rankdate)<=12
  group by a.permno, a.rankdate;
quit;

proc sql;
  create table momentum2
  as select distinct a.permno, a.rankdate, exp(sum(log(1+b.ret)))-1 as mom
  from storage.vixbeta(keep=permno rankdate) a left join crsp_m(keep=permno date ret to) b
  on a.permno=b.permno
  and 1<=intck('month',b.date,a.rankdate)<=11
  group by a.permno, a.rankdate;
quit;


proc sql;
  create table momentum5y
  as select distinct a.permno, a.rankdate, exp(sum(log(1+b.ret)))-1 as mom, count(b.date) as n5y
  from storage.vixbeta(keep=permno rankdate) a left join crsp_m(keep=permno date ret ) b
  on a.permno=b.permno
  and 1<=intck('month',b.date,a.rankdate)<=60
  group by a.permno, a.rankdate;
quit;

proc sql;
  create table qtrvars
  as select distinct a.permno, a.rankdate, mean(b.to) as toqtr
  from storage.vixbeta(keep=permno rankdate) a left join crsp_m(keep=permno date to) b
  on a.permno=b.permno
  and 0<=intck('month',b.date,a.rankdate)<=2
  group by a.permno, a.rankdate;
quit;

proc sql;
create table storage.vixbeta2
as select a.*,  b.ni12m 
from storage.vixbeta a left join crsp_m b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;

proc sql;
create table storage.vixbeta2 
as select a.*, b.ret
from storage.vixbeta2 a left join crsp_m(keep=permno ret date) b 
on a.permno=b.permno
and intck('month', a.rankdate, b.date)=1;
quit;

proc sql;
create table storage.vixbeta2 
as select a.*, b.ret as ret1m, b.to
from storage.vixbeta2 a left join crsp_m b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;

proc sql;
create table storage.vixbeta2 
as select distinct a.*, b.mom, a.to/b.tobase as abnto, a.to-b.tobase as abnto2, b.tobase, b.maxmret
from storage.vixbeta2 a left join momentum b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;


proc sql;
create table storage.vixbeta2 
as select distinct a.*, b.mom as momnoskip, b.tobase as tobasenoskip
from storage.vixbeta2 a left join momentum b 
on a.permno=b.permno
and intck('month', a.rankdate, b.rankdate)=1;
quit;


proc sql;
create table storage.vixbeta2 
as select a.*, b.toqtr
from storage.vixbeta2 a left join qtrvars b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;

proc sql;
create table storage.vixbeta2
as select a.*, b.ni12m as ni12m2
from storage.vixbeta2 a left join crsp_m b 
on a.permno=b.permno
and a.rankdate=b.monthendnext;
quit;

proc sql;
create table storage.vixbeta2
as select a.*, b.mom as mom5y, b.n5y
from storage.vixbeta2 a left join momentum5y b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;

proc sql;
create table tmp
as select distinct a.*, b.ni12m as ni12mq
from (select distinct permno, rankdate from storage.vixbeta2) a left join crsp_q b 
on a.permno=b.permno
and intck('month',b.monthend,a.rankdate) in (0 1 2);
quit;

proc sql;
create table storage.vixbeta2
as select a.*, b.ni12mq
from storage.vixbeta2 a left join tmp b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;


proc sql;
create table tmp 
as select a.*, b.itoyear, b.dioryear, b.niyear
from (select distinct permno, rankdate from storage.vixbeta2) a left join storage.iodata b 
on a.permno=b.permno
and intck('month',b.rdate,a.rankdate) in (0 1 2);
quit;


proc sql;
create table storage.vixbeta2
as select a.*, b.itoyear, b.dioryear, b.niyear
from storage.vixbeta2 a left join tmp b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;


proc sql;
create table storage.vixbeta2
as select a.*, b.abnsir, b.dsir 
from storage.vixbeta2 a left join shortintmonth b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;


proc sort data= storage.vixbeta2 nodupkey; by permno rankdate; run;

proc sql;
create table storage.vixbeta2
as select a.*, (b.callvolume+b.putvolume)/b.stksh as optto
from storage.vixbeta2 a left join storage.optvolmonth b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;

data tmp; set storage.optvolmonth; 
optto=(callvolume+putvolume)/stksh;
cpto=(callvolume-putvolume)/stksh;
keep permno monthend optto cpto;
run;

proc sql;
  create table optvol
  as select distinct a.permno, a.rankdate, sum(b.optto) as opttoy, sum(b.cpto) as cptoy
  from storage.vixbeta(keep=permno rankdate) a left join tmp b
  on a.permno=b.permno
  and 0<=intck('month',b.monthend,a.rankdate)<=11
  group by a.permno, a.rankdate;
quit;

proc sql;
create table storage.vixbeta2
as select a.*, b.opttoy,b.cptoy
from storage.vixbeta2 a left join optvol b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;

data storage.vixbeta2; set storage.vixbeta2;
 if missing(optto) then optto2=0; else optto2=optto;
 if missing(opttoy) then opttoy2=0; else opttoy2=opttoy;
 if missing(cptoy) then cptoy2=0; else cptoy2=cptoy;
 run;

proc sql;
create table storage.vixbeta2
as select a.*, b.dimbeta, b.ivol
from storage.vixbeta2 a left join storage.dimsonbeta b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;

proc sql;
create table storage.vixbeta2
as select a.*, b.mfbeta, b._freq_ as betan, b.wvol, b.d as mfd, b.actived
from storage.vixbeta2 a left join storage.holdbeta b 
on a.permno=b.permno
and intck('month',b.monthend,a.rankdate) in (0 1 2);
quit;

proc sort data= storage.vixbeta2 nodupkey; by permno rankdate; run;

proc sql;
create table storage.vixbeta2
as select a.*, a.betan-b.betan as mfdiff
from storage.vixbeta2 a left join storage.vixbeta2 b 
on a.permno=b.permno
and intck('month',b.rankdate,a.rankdate)=12;
quit;


data storage.vixbeta2;
set storage.vixbeta2;
if month(rankdate)<=6 then year=year(rankdate)-2;
else year=year(rankdate)-1;
run;

proc sql;
create table storage.vixbeta2
as select distinct a.*, b.beme, b.gp, b.op, b.inv, b.lev, b.acc, b.fin, b.ni
from storage.vixbeta2(drop=lev) a left join storage.annualfundamentals b 
on a.permno=b.permno
and a.year=year(b.datadate);
quit;


data suetmp;
 set storage.sue_final;
 where rdq1>'1jan1985'd;
 monthend=intnx('month',rdq1,0,'E');
keep permno monthend numest disp;
run;
proc sort data=suetmp nodupkey; by permno monthend; run;
proc sql;
create table storage.vixbeta2
as select distinct a.*, b.numest, b.disp
from storage.vixbeta2 a left join suetmp b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;

proc sql;
  create table flow
  as select distinct a.permno, a.rankdate, sum(b.stockflow)*1000 as mfflow
  from storage.vixbeta(keep=permno rankdate) a left join storage.stockflowsum(keep=permno qend stockflow) b
  on a.permno=b.permno
  and 0<=intck('month',b.qend,a.rankdate)<=12
  group by a.permno, a.rankdate;
quit;

proc sql;
create table storage.vixbeta2
as select a.*, b.mfflow
from storage.vixbeta2(drop=mfflow) a left join flow b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;


data ffmommonthly;
set ff.factors_monthly;
keep  mktrf smb umd hml rf monthend;
where date>'1jan1986'd;
monthend=intnx('month',dateff,-1,'E');
run;
proc sql;
create table ffmommonthly 
as select a.*, b.rmw, b.cma
from ffmommonthly a left join storage.ff5f b 
on a.monthend=b.monthend;
quit;


%include "&workpath/macros/portfolio_indepsorts.sas";

data vixbeta2; 
set storage.vixbetacrs(where=(exchcd^=3 and 
filterprc>5 and not missing(meone) ));
me=meone;
*netito=min(niyear, niyear-itoyear);

netito= sum(niyear2,-itoyear2);
netito2=itoyear-dioryear;
mfpct=mfd/me;
activepct=actived/me;
if missing(numest) then numest=0;
if missing(mfflow) then mfflow=0;
mfflow=mfflow/meone;
if dsir=. then dsir=0;
run;

proc sort data=vixbeta2; by rankdate; run;
proc rank data=vixbeta2 groups=10 out=vixbeta2;
by rankdate;
var mom;
ranks momr;
run;
proc rank data=vixbeta2 groups=10 out=vixbeta2;
by rankdate;
var tobase;
ranks tor;
run;

data vixbeta2; set vixbeta2; 
att=momr*tor;
run;

proc sort data=vixbeta2; by rankdate invr finr; run;

proc rank data=vixbeta2 groups=6 out=vixbeta2;
by rankdate invr finr;
var ni;
ranks rankr;
run;

/*
data vixbeta2nni; set vixbeta2; where ni12m2<0;
rankr=-1;
run;

data vixbeta2; set vixbeta2pni vixbeta2nni; run;
*/


%portfolio_indepsorts(vixbeta2, ret, 100, 5, rankdate, storage.vixbetayret, 
netito, vixbeta, 3, '1jan1986'd, '31dec2020'd, 1, alpha,
factordata=ffmommonthly, factordate=monthend, layout=h,
factorlist=mktrf smb umd hml, nf=4, presortlevel=double, prevar2=meone, nmin=30);

%portfolio_indepsorts(vixbeta2, ret, 100, 5, rankdate, storage.vixbetayret, 
cptoy2, vixbeta, 3, '1jan1996'd, '31dec2020'd, 1, alpha,
factordata=ffmommonthly, factordate=monthend, layout=h,
factorlist=mktrf smb umd hml, nf=4, presortlevel=double, prevar2=meone);

*, presortlevel=double, prevar2=meone;
*, presortlevel=double, prevar2=meone, npre2=6;

%portrettable(vixbeta, vixbeta2, storage.vixout, ng=5, keepportret=1, portretname=vixportm, 
begindate='1Jan1986'd,enddate='31Dec2020'd, datafilter=filterprc>5 and exchcd^=3 and niyear<0,  
betalist=vixbeta  mktbeta ,longterm=6, charnw=1);



