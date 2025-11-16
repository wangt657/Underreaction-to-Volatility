libname storage '/scratch/ou/wangtong';
libname mydata '/home/ou/wangt657/data';

%global workpath;
%let workpath=/home/ou/wangt657/Underreaction to volatility;

%let beginyear=1986;
%let endyear=2020;

%include "&workpath/macros/readdata.sas";
%include "&workpath/macros/vixfactor.sas";
%include "&workpath/macros/vixbeta.sas";
%include "&workpath/macros/stockreturns.sas";
%include "&workpath/macros/fundamentals_annual.sas";
%include "/home/ou/wangt657/mymacros/Institutionalholdings.sas";
%include "&workpath/macros/dimsonbeta.sas";
%include "&workpath/macros/mktbetamonth.sas";
%include '/home/ou/wangt657/Daynightreturn/Macros/winsor.sas';

%include '/home/ou/wangt657/Short Volume Daily/Macros/shortint.sas';

*options;


%readdata;
%vixfactor(&beginyear, &endyear);
%vixbeta(&beginyear, &endyear);
%stockreturns(0, 1, &beginyear, &endyear);
%fundamentals_annual(1984);
%dimsonbeta;
%mktbetamonth;

proc sql;
create table storage.iodata
as select distinct a.*,(a.io_total-b.io_total)/b.tso as itoyear, 
(a.tso-b.tso)/b.tso as niyear,
a.ior-b.ior as dioryear
from storage.iodata a left join storage.iodata b 
on a.permno=b.permno
and intck('qtr', b.rdate,a.rdate)=4;
quit;





%shortint(1jan1985, 31Dec2022);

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
create table storage.shortintmonth
as select distinct a.*, a.sir-b.sir as dsir
from shortint a left join shortint b  
on a.permno=b.permno
and intck('month', b.monthend, a.monthend)=12;
quit;




options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;

%let START=01JAN1984;  
%let END  =31DEC2020;
%let sfilter = ;
%let msfvars = permno date ret vol cfacshr;
%let msevars =  shrout ;

%crspmerge(s=m,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

data crsp_m; set crsp_m; 
to=vol/shrout;
drop vol ;
run;

proc sql;
  create table momentum
  as select distinct a.permno, a.rankdate, exp(sum(log(1+b.ret)))-1 as mom, mean(b.to) as to12m
  from storage.vixbeta(keep=permno rankdate) a left join crsp_m(keep=permno date ret to) b
  on a.permno=b.permno
  and 1<=intck('month',b.date,a.rankdate)<=12
  group by a.permno, a.rankdate;
quit;

proc sql;
create table storage.vixbetacrs 
as select distinct a.*, b.mom, b.to12m
from storage.vixbeta a left join momentum b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;

proc sql;
create table storage.vixbetacrs 
as select a.*, b.ret
from storage.vixbetacrs a left join crsp_m(keep=permno ret date) b 
on a.permno=b.permno
and intck('month', a.rankdate, b.date)=1;
quit;

proc sql;
create table tmp 
as select a.*, b.itoyear, b.dioryear, b.niyear
from (select distinct permno, rankdate from storage.vixbeta) a left join storage.iodata b 
on a.permno=b.permno
and intck('month',b.rdate,a.rankdate) in (0 1 2);
quit;

proc sql;
create table storage.vixbetacrs
as select a.*, b.itoyear, b.dioryear, b.niyear
from storage.vixbetacrs a left join tmp b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;

proc sql;
create table storage.vixbetacrs
as select a.*, b.dsir 
from storage.vixbetacrs a left join storage.shortintmonth b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;

proc sort data=storage.optvolmonthshortterm; by permno monthend;run;
proc sort data=storage.optvolmonthmidterm; by permno monthend;run;
data optvolmonth;
merge storage.optvolmonthshortterm(keep=permno monthend callvolume putvolume stksh) 
storage.optvolmonthmidterm(keep=permno monthend callvolume putvolume stksh rename=(callvolume=call2 putvolume=put2));
by permno monthend stksh;
callvolume=sum(callvolume,call2);
putvolume=sum(putvolume,put2);
run;

data tmp; set optvolmonth; 
optto=(callvolume+putvolume)/stksh;
cpto=(callvolume-putvolume)/stksh;
keep permno monthend optto cpto;
run;

proc sql;
  create table optvol
  as select distinct a.permno, a.rankdate, sum(b.optto) as optto12m0, sum(b.cpto) as cpto12m0
  from storage.vixbeta(keep=permno rankdate) a left join tmp b
  on a.permno=b.permno
  and 0<=intck('month',b.monthend,a.rankdate)<=11
  group by a.permno, a.rankdate;
quit;

proc sql;
create table storage.vixbetacrs
as select a.*, b.optto12m0,b.cpto12m0
from storage.vixbetacrs(drop=optto12m0 cpto12m0) a left join optvol b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;

data storage.vixbetacrs; set storage.vixbetacrs;
 if missing(optto12m0) then optto12m=0; else optto12m=optto12m0;
 if missing(cpto12m0) then cpto12m=0; else cpto12m=cpto12m0;
run;

proc sql;
create table storage.vixbetacrs
as select a.*, b.dimbeta, b.ivol
from storage.vixbetacrs a left join storage.dimsonbeta b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;


proc sql;
create table storage.vixbetacrs
as select a.*, b.mktrf as mktbeta, b._edf_+1 as count12m
from storage.vixbetacrs a left join storage.mktbetam b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;


data storage.vixbetacrs;
set storage.vixbetacrs;
if month(rankdate)<=6 then year=year(rankdate)-2;
else year=year(rankdate)-1;
run;

proc sql;
create table storage.vixbetacrs
as select distinct a.*, b.beme, b.gp,  b.inv, b.acc
from storage.vixbetacrs a left join storage.annualfundamentals b 
on a.permno=b.permno
and a.year=year(b.datadate);
quit;


data stockqends;
set crsp_m;
where month(date) in (3 6 9 12);
qend=intnx('month',date,0,'E');
shroutadj=cfacshr*shrout;
keep permno qend shroutadj;
run;

proc sql;
create table tmp 
as select a.*, b.qend, b.shroutadj
from (select distinct permno, rankdate from storage.vixbeta) a left join stockqends b 
on a.permno=b.permno
and intck('month',b.qend,a.rankdate) in (0 1 2);
quit;

proc sql;
create table tmp 
as select a.*, b.qend as lagqend, b.shroutadj as lagshroutadj
from tmp a left join stockqends b 
on a.permno=b.permno
and intck('month',b.qend,a.qend)=12;
quit;

data iodata; set storage.iodata;
rdate=intnx('qtr',rdate,0,'E');
keep permno rdate ior io_total; 
run;

proc sql;
create table tmp
as select a.*, b.io_total, b.ior
from tmp a left join iodata b 
on a.permno=b.permno
and a.qend=b.rdate;
quit;

proc sql;
create table tmp
as select a.*, b.io_total as lagio, b.ior as lagior
from tmp a left join iodata b 
on a.permno=b.permno
and a.lagqend=b.rdate;
quit;

data tmp;  set tmp; 
niyear=(shroutadj-lagshroutadj)/lagshroutadj;
itoyear=sum(io_total,-lagio)/lagshroutadj/1000;
dioryear=sum(ior,-lagior);
run;


proc sql;
create table storage.vixbetacrs
as select distinct a.*, b.niyear as niyear2, b.itoyear as itoyear2, b.dioryear as dioryear2
from storage.vixbetacrs(drop=dioryear2 itoyear2) a left join tmp b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;

proc corr data=storage.vixbetacrs; var niyear niyear2 itoyear itoyear2 dioryear dioryear2; run;
/*
data tmp; set storage.vixbetacrs; where missing(niyear2); run;

data tmp; set storage.vixbetacrs; where missing(niyear); run;
*/


data vixbetacrs; set storage.vixbetacrs; where niyear<1; run;

%winsor(vixbetacrs, vixbetacrswin, rankdate, vixbeta meone beme gp inv acc mktbeta dimbeta ivol
 optto12m cpto12m itoyear dioryear niyear dsir mom to12m
, winsor, 1 99);


%include '/home/ou/wangt657/mymacros/crsreg.sas';

data vixbetacrswin; 
set vixbetacrswin;
*if missing(itoyear) then exni=niyear;
*else exni=niyear-itoyear;
exni=sum(niyear,-itoyear);
logme=log(meone);
logoptto=log(.0001+ optto12m/10);
logto=log(.0001+to12m/10);
run;

proc rank data=vixbetacrswin groups=3 out=vixbetacrswin;
by rankdate;
var optto12m;
ranks optr;
run;
proc rank data=vixbetacrswin groups=3 out=vixbetacrswin;
by rankdate;
var meone;
ranks mer;
run;
proc rank data=vixbetacrswin groups=3 out=vixbetacrswin;
by rankdate;
var dimbeta;
ranks betar;
run;
proc rank data=vixbetacrswin(where=(niyear2>0)) groups=3 out=vixbetacrswinpni;
by rankdate;
var exni;
ranks nir;
run;
 
data vixbetacrswin; 
set vixbetacrswin;
vixbetaopt=vixbeta*logoptto;
*vixbetani=vixbeta*min(niyear, niyear-itoyear);
*exni=min(niyear, niyear-itoyear);
vixbetame=vixbeta*meone;
vixbetamktb=vixbeta*dimbeta;
vixbetato=vixbeta*logto;
vixbetani=vixbeta*nir;
vixbetamom=vixbeta*mom;
vixbetaito=vixbeta*itoyear;
vixbetasir=vixbeta*dsir;
vixbetaivol=vixbeta*ivol;
vixbetaior=vixbeta*dioryear;
run;


data vixbetacrswinpni; 
set vixbetacrswinpni;
vixbetaopt=vixbeta*optr; 
vixbetani=vixbeta*exni;
vixbetame=vixbeta*logme;
vixbetamktb=vixbeta*betar;
vixbetato=vixbeta*to12m;
vixbetamom=vixbeta*mom;
vixbetaito=vixbeta*itoyear;
vixbetasir=vixbeta*dsir;
vixbetaivol=vixbeta*ivol;
vixbetaior=vixbeta*dioryear;
run;

*vixbetani exni;

 %crsreg(vixbetacrswinpni, ret, rankdate, vixbeta vixbetame vixbetani logme dimbeta ivol mom logto exni,
 vixbetacrs, 4, 1 2 3 0, meone,  niyear<1 and meone^=. and exchcd^=3 and filterprc>5, 3, 
 enddate='1dec2020'd, begindate='1jan1986'd, nedf=292, showstar=0, digit=4, weighted=1, weightvar=meone);


/*
data tmp;
set vixbetacrswin;
where rankdate=9861;
format rankdate yymmdd10.;
run;
*/






