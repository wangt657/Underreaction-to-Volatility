libname storage '/scratch/ou/wangtong';
%global workpath;
%let workpath=/home/ou/wangt657/Underreaction to volatility;

libname mydata '/home/ou/wangt657/data';

%include "&workpath/experiments/vixbeta_qtrly.sas";

%include "&workpath/macros/fundamentals_annual.sas";

%include "/home/ou/wangt657/mymacros/Institutionalholdings.sas";

%include '/home/ou/wangt657/Short Volume Daily/Macros/shortint.sas';


%vixbeta_qtrly(1986,2020);

%fundamentals_annual(1984);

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

proc means data=shortint noprint; by permno monthend; var sir; output out=shortintmonth mean=sir; run;
proc means data=shortint noprint; by permno qend; var sir; output out=shortintquarter mean=sir; run;



proc sql;
create table shortintmonth
as select distinct a.*, a.sir-mean(b.sir) as abnsir
from shortintmonth a left join shortintmonth b 
on a.permno=b.permno
and 1<=intck('month', b.monthend, a.monthend)<=12
group by a.permno, a.monthend;
quit;

proc sql;
create table shortintquarter
as select distinct a.*, a.sir-mean(b.sir) as abnsir
from shortintquarter a left join shortintquarter b 
on a.permno=b.permno
and 1<=intck('qtr', b.qend, a.qend)<=4
group by a.permno, a.qend;
quit;




options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;

%let START=01JAN1985;  
%let END  =31DEC2020;
%let sfilter = (exchcd in (1 2 3) and shrcd in (10,11));
%let msfvars = permno date ret prc vol;
%let msevars = exchcd shrcd shrout;

%crspmerge(s=m,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

data crsp_m; set crsp_m; qend=intnx('qtr',date,0,'E'); to=vol/shrout;run;
proc sort data=crsp_m; by permno qend; run;
proc means data=crsp_m noprint; by permno qend; var to; output out=crsp_q sum=to; run;

proc sql;
create table crsp_q
as select distinct a.*, a.to-mean(b.to) as abnto
from crsp_q a left join crsp_q b 
on a.permno=b.permno
and intck('month',b.qend,a.qend) in (1 2 3 4)
group by a.permno, a.qend;
quit;

proc sql;
create table storage.vixbeta_qtr2
as select a.*, b.ret
from storage.vixbeta_qtr a left join crsp_m(keep=permno ret date) b 
on a.permno=b.permno
and intck('month', a.rankdate, b.date)=1;
quit;

proc sql;
create table storage.vixbeta_qtr2
as select distinct a.*, exp(sum(log(1+b.ret)))-1 as retq
from storage.vixbeta_qtr2 a left join crsp_m(keep=permno ret date) b 
on a.permno=b.permno
and intck('month', a.rankdate, b.date) in (1 2 3)
group by a.permno, a.rankdate;
quit;

proc sql;
create table storage.vixbeta_qtr2
as select distinct a.*, exp(sum(log(1+b.ret)))-1 as retqlag
from storage.vixbeta_qtr2 a left join crsp_m(keep=permno ret date) b 
on a.permno=b.permno
and intck('month', a.rankdate, b.date) in (-1 -2 0)
group by a.permno, a.rankdate;
quit;

proc sql;
create table storage.vixbeta_qtr2
as select distinct a.*, exp(sum(log(1+b.ret)))-1 as retq2
from storage.vixbeta_qtr2 a left join crsp_m(keep=permno ret date) b 
on a.permno=b.permno
and intck('month', a.rankdate, b.date) in (1 2 3 4 5 6)
group by a.permno, a.rankdate;
quit;



proc sql;
create table storage.iodata
as select a.*, b.shares_adj, b.shares_adj_eq, a.io_total-b.shares_adj as nonmfshares
from storage.iodata a left join storage.mfholdings2 b 
on a.permno=b.permno
and a.rdate=b.rdate;
quit;

/*, 
(a.shares_adj-b.shares_adj)/a.tso as mfto, (a.shares_adj_eq-b.shares_adj_eq)/a.tso as mfto2,
(a.shares_adj-b.shares_adj)/b.shares_adj as mfto3,
(a.nonmfshares-b.nonmfshares)/b.nonmfshares as nmfto,
(a.nonmfshares-b.nonmfshares)/a.tso as nmfto2*/

proc sql;
create table storage.iodata
as select distinct a.*,(a.io_total-b.io_total)/b.tso as ito2, 
(a.io_total-b.io_total)/b.io_total as ito,
(a.tso-b.tso)/b.tso as ni,
a.ior-b.ior as ito3, 
b.io_total as lagio
from storage.iodata a left join storage.iodata b 
on a.permno=b.permno
and intck('qtr', b.rdate,a.rdate)=1;
quit;

/*(a.shares_adj-mean(b.shares_adj))/a.tso as abmf,
(a.shares_adj_eq-mean(b.shares_adj_eq))/a.tso as abmf2,
(a.shares_adj-median(b.shares_adj))/a.tso as abmf3,
(a.nonmfshares-mean(b.nonmfshares))/a.tso as abnio3 ,*/
*shares_adj shares_adj_eq nonmfshares;

proc sql;
create table storage.iodata
as select distinct a.*, count(b.rdate) as nq,
 (a.io_total-mean(b.io_total))/a.tso as abnio, 
  (a.io_total-mean(b.io_total))/mean(b.io_total) as abnio2, 
a.ior-mean(b.ior) as abnio4,
a.ior-median(b.ior) as abnio5
from storage.iodata a left join storage.iodata(keep=permno rdate io_total ior ) b 
on a.permno=b.permno
and 1<=intck('qtr', b.rdate,a.rdate)<=4
group by a.permno, a.rdate;
quit;


proc sql;
create table storage.iodata
as select distinct a.*,(a.io_total-b.io_total)/b.tso as itoyear, 
(a.tso-b.tso)/b.tso as niyear,
a.ior-b.ior as dioryear
from storage.iodata a left join storage.iodata b 
on a.permno=b.permno
and intck('qtr', b.rdate,a.rdate)=4;
quit;

proc sort data=storage.iodata; by rdate; run;

*b.mfto, b.mfto2, b.abmf, b.abmf2, b.abnio3, b.mfto3, b.nmfto, b.nmfto2, b.abmf3,;
proc sql;
create table storage.vixbeta_qtr2
as select distinct a.*, b.ioc_hhi, b.dbreadth, b.numowners, b.ito, b.ito2,
 b.ior, b.abnio, b.ni, b.nq, b.lagio,  
 b.abnio2, b.abnio4, b.abnio5, b.ito3
from storage.vixbeta_qtr2 a left join storage.iodata b 
on a.permno=b.permno
and a.rankdate=b.rdate;
quit;

proc sql;
create table storage.vixbeta_qtr2
as select distinct a.*, b.itoyear,
  b.niyear, b.dioryear
from storage.vixbeta_qtr2 a left join storage.iodata b 
on a.permno=b.permno
and a.rankdate=b.rdate;
quit;

proc sql;
create table storage.vixbeta_qtr2
as select a.*,b.abnto
from storage.vixbeta_qtr2  a left join crsp_q b 
on a.permno=b.permno
and a.rankdate=b.qend;
quit;


data storage.vixbeta_qtr2;
set storage.vixbeta_qtr2;
if month(rankdate)<=6 then year=year(rankdate)-2;
else year=year(rankdate)-1;
abexmf=abnio-abmf;
run;

proc sql;
create table storage.vixbeta_qtr2
as select a.*, b.beme, b.gp
from storage.vixbeta_qtr2 a left join storage.annualfundamentals b 
on a.permno=b.permno
and a.year=year(b.datadate);
quit;

proc sql;
  create table momentum
  as select distinct a.permno, a.rankdate, exp(sum(log(1+b.ret)))-1 as mom
  from storage.vixbeta_qtr2(keep=permno rankdate) a left join crsp_m(keep=permno date ret) b
  on a.permno=b.permno
  and 3<=intck('month',b.date,a.rankdate)<=14
  group by a.permno, a.rankdate;
quit;

proc sql;
create table storage.vixbeta_qtr2
as select a.* , b.mom , log(a.meone) as size
from storage.vixbeta_qtr2 a left join momentum b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;

proc sql;
create table storage.vixbeta_qtr2
as select a.*, b.abnsir
from storage.vixbeta_qtr2 a left join shortintquarter b 
on a.permno=b.permno
and a.rankdate=b.qend;
quit;


%include "&workpath/macros/portfolio_indepsorts.sas";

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




data vixbeta_qtr; 
set storage.vixbeta_qtr2(where=(exchcd^=3 and filterprc>5  
and not missing(meone) ));
me=meone;
netito=ito2-ni;
netitoyear=itoyear-niyear;
run;

proc sort data=vixbeta_qtr; by rankdate; run;
proc rank data=vixbeta_qtr groups=5 out=vixbeta_qtr;
by rankdate;
var meone;
ranks mer;
run;

proc rank data=vixbeta_qtr groups=5 out=vixbeta_qtr;
by rankdate;
var beme;
ranks bmr;
run;
*beme;
proc rank data=vixbeta_qtr groups=5 out=vixbeta_qtr;
by rankdate;
var mom;
ranks momr;
run;

proc sort data=vixbeta_qtr; by rankdate mer  momr bmr; run;

proc rank data=vixbeta_qtr groups=6 out=vixbeta_qtr;
by rankdate mer  momr bmr;
var abnsir;
ranks mfrank;
run;

proc rank data=vixbeta_qtr groups=6 out=vixbeta_qtr;
by rankdate mer  momr  bmr;
var abnio;
ranks iorank;
run;


%portfolio_indepsorts(vixbeta_qtr, retq, 100, 5, rankdate, storage.vixbetayret, 
dioryear, vixbeta, 3, '1jan1986'd, '31dec2020'd, 1, raw,
factordata=ffmommonthly, factordate=monthend, layout=h,
factorlist=mktrf smb umd hml, nf=4 , presortlevel=double, prevar2=meone);



************************* Order Imbalances *******************************;


%include "&workpath/macros/portfolio_indepsorts.sas";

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



data oibdata1 oibdata2 oibdata3;
set storage.oibimpact;
where not missing(permno);
if period=1 then output oibdata1;
if period=2 then output oibdata2;
if period=3 then output oibdata3;
run;


data storage.oibdata; 
merge oibdata1 
oibdata2(rename=(sum_ibuysize=bm2 sum_isellsize=sm2)) 
oibdata3(rename=(sum_ibuysize=bd sum_isellsize=sd));
by permno date ;
buysize=sum(sum_ibuysize,bm2,bd);
sellsize=sum(sum_isellsize,sm2,sd);
mend=intnx('month',date,0,'E');
qend=intnx('qtr',date,0,'E');
keep permno date buysize sellsize mend qend;
run; 



options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;

%let START=01JAN1993;  
%let END  =31DEC2020;
%let sfilter = (exchcd in (1 2 3) and shrcd in (10,11));
%let msfvars = permno date cfacshr;
%let msevars = exchcd shrcd shrout;

%crspmerge(s=d,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

proc sql;
create table storage.oibdata
as select a.*, (a.buysize-a.sellsize)*b.cfacshr as nettrade, (a.buysize-a.sellsize)/b.shrout as sto, 
(a.buysize-a.sellsize)/(a.buysize+a.sellsize) as oib
from storage.oibdata a left join crsp_d b 
on a.permno=b.permno
and a.date=b.date;
quit;


proc sort data=storage.oibdata; by permno mend; run;
proc means data=storage.oibdata noprint; by permno mend; var nettrade sto; output out=oibmonth sum=nettrade sto; run;
proc means data=storage.oibdata noprint; by permno mend; var oib; output out=oibmonth2 mean=oib; run;

proc means data=storage.oibdata noprint; by permno qend; var nettrade; output out=oibquarter sum=nettrade; run;

data crsp_d; set crsp_d; mend=intnx('month',date,0,'E'); shrout=shrout*cfacshr; run;
proc sort data=crsp_d; by permno mend descending date; run;
proc sort data=crsp_d out=crsp_ld nodupkey; by permno mend; run;

proc sql;
create table oibmonth 
as select a.permno, a.mend, a.nettrade/b.shrout as nettrade
from oibmonth a left join crsp_ld b 
on a.permno=b.permno
and a.mend=b.mend;
quit;

proc sql;
create table oibquarter 
as select a.permno, a.qend, a.nettrade/b.shrout as nettrade
from oibquarter a left join crsp_ld b 
on a.permno=b.permno
and a.qend=b.mend;
quit;

data oibquarter; set oibquarter; if missing(nettrade) then nettrade=0; run;
data oibmonth; set oibmonth; if missing(nettrade) then nettrade=0; run;

proc sql;
create table storage.vixbeta_qtr2
as select a.*, b.nettrade
from storage.vixbeta_qtr2 a left join oibquarter b 
on a.permno=b.permno
and a.rankdate=b.qend;
quit;

proc sql;
create table storage.vixbeta_qtr2
as select a.*, b.vixbeta as stobeta
from storage.vixbeta_qtr2 a left join storage.vixbeta_sto_qtr b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;


data vixbeta_qtr; 
set storage.vixbeta_qtr2(where=(exchcd^=3 and filterprc>5 and not missing(nettrade)  
and not missing(meone) and not missing(beme) and not missing(mom)));
me=meone;
run;

proc sort data=vixbeta_qtr; by rankdate; run;
proc rank data=vixbeta_qtr groups=5 out=vixbeta_qtr;
by rankdate;
var meone;
ranks mer;
run;

proc rank data=vixbeta_qtr groups=5 out=vixbeta_qtr;
by rankdate;
var beme;
ranks bmr;
run;

proc rank data=vixbeta_qtr groups=5 out=vixbeta_qtr;
by rankdate;
var mom;
ranks momr;
run;

proc sort data=vixbeta_qtr; by rankdate mer bmr momr; run;

proc rank data=vixbeta_qtr groups=6 out=vixbeta_qtr;
by rankdate mer bmr momr;
var ito2;
ranks tdrank;
run;

%portfolio_indepsorts(vixbeta_qtr, nettrade, 100, 5, rankdate, storage.vixbetayret, 
tdrank, vixbeta, 3, '1jan1993'd, '31dec2020'd, 1, raw,
factordata=ffmommonthly, factordate=monthend, layout=h,
factorlist=mktrf smb umd hml, nf=4);


********************* Dispersion ****************************;

proc sql;
create table storage.holdings 
as select distinct a.*, abs(a.shares_adj-b.shares_adj) as sharechange
from storage.holdings a left join storage.holdings b 
on a.permno=b.permno
and a.mgrno=b.mgrno
and intck('qtr',b.rdate,a.rdate)=1;
quit;
 
proc sort data=storage.holdings; by permno rdate; run;

proc means data=storage.holdings noprint; by permno rdate; var sharechange; output out=dispersion mean=sharechange; run;

proc sql;
create table storage.iodata
as select a.*, b.sharechange/a.tso as disp
from storage.iodata a left join dispersion b 
on a.permno=b.permno
and a.rdate=b.rdate;
quit;

proc sql;
create table storage.vixbeta_qtr2
as select distinct a.*, b.disp
from storage.vixbeta_qtr2 a left join storage.iodata b 
on a.permno=b.permno
and a.rankdate=b.rdate;
quit;


data vixbeta_qtr; 
set storage.vixbeta_qtr2(where=(exchcd^=3 and filterprc>5 and not missing(disp)  
and not missing(meone) and not missing(beme) and not missing(mom)));
me=meone;
run;

proc sort data=vixbeta_qtr; by rankdate; run;
proc rank data=vixbeta_qtr groups=5 out=vixbeta_qtr;
by rankdate;
var meone;
ranks mer;
run;

proc rank data=vixbeta_qtr groups=5 out=vixbeta_qtr;
by rankdate;
var beme;
ranks bmr;
run;

proc rank data=vixbeta_qtr groups=5 out=vixbeta_qtr;
by rankdate;
var mom;
ranks momr;
run;

proc sort data=vixbeta_qtr; by rankdate mer bmr momr; run;

proc rank data=vixbeta_qtr groups=6 out=vixbeta_qtr;
by rankdate mer bmr momr;
var disp;
ranks tdrank;
run;

%portfolio_indepsorts(vixbeta_qtr, retq, 100, 5, rankdate, storage.vixbetayret, 
tdrank, vixbeta, 3, '1jan1986'd, '31dec2020'd, 1, raw,
factordata=ffmommonthly, factordate=monthend, layout=h,
factorlist=mktrf smb umd hml, nf=4);


***************************** Monthly ***********************************;



options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;

%let START=01JAN1985;  
%let END  =31DEC2020;
%let sfilter = (exchcd in (1 2 3) and shrcd in (10,11));
%let msfvars = permno date ret prc vol;
%let msevars = exchcd shrcd shrout;

%crspmerge(s=m,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

data crsp_m; set crsp_m; to=vol/shrout; run;

proc sql;
create table crsp_m
as select distinct a.*, a.to-mean(b.to) as abnto
from crsp_m a left join crsp_m b 
on a.permno=b.permno
and 1<=intck('month',b.date,a.date)<=12
group by a.permno, a.date;
quit;

proc sql;
  create table momentum
  as select distinct a.permno, a.date, exp(sum(log(1+b.ret)))-1 as mom
  from crsp_m(keep=permno date) a left join crsp_m(keep=permno date ret) b
  on a.permno=b.permno
  and 1<=intck('month',b.date,a.date)<=12
  group by a.permno, a.date;
quit;

proc sql;
create table storage.vixbeta
as select a.*, b.abnto, b.to
from storage.vixbeta a left join crsp_m b 
on a.permno=b.permno
and intck('month',b.date,a.rankdate)=0;
quit;
proc sql;
create table storage.vixbeta
as select a.*, b.mom
from storage.vixbeta a left join momentum b 
on a.permno=b.permno
and intck('month',b.date,a.rankdate)=0;
quit;
proc sql;
create table storage.vixbeta
as select a.*, b.abnsir
from storage.vixbeta a left join shortintmonth b 
on a.permno=b.permno
and intck('month',b.monthend,a.rankdate)=0;
quit;

proc sql;
create table storage.vixbetawithret
as select a.*, b.ret
from storage.vixbeta a left join crsp_m b 
on a.permno=b.permno
and intck('month',a.rankdate,b.date)=1;
quit;

proc sql;
create table storage.vixbetawithret
as select a.*, b.ret as retlag
from storage.vixbetawithret a left join crsp_m b 
on a.permno=b.permno
and intck('month',a.rankdate,b.date)=0;
quit;

proc sql;
create table storage.vixbetawithret
as select distinct a.*, b.nettrade, b.sto
from storage.vixbetawithret a left join oibmonth b 
on a.permno=b.permno
and a.rankdate=b.mend;
quit;
proc sql;
create table storage.vixbetawithret
as select distinct a.*, b.oib
from storage.vixbetawithret a left join oibmonth2 b 
on a.permno=b.permno
and a.rankdate=b.mend;
quit;

proc sql;
create table storage.vixbetawithret
as select a.*, b.ito2, b.abnio, b.abnio4
from storage.vixbetawithret a left join storage.iodata b 
on a.permno=b.permno
and intck('month',b.rdate,a.rankdate) in (0 1 2);
quit;


data storage.vixbetawithret; set storage.vixbetawithret; lagto=to-abnto; run;

%include "&workpath/macros/portfolio_indepsorts.sas";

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


data vixbeta; 
set storage.vixbetawithret(where=(exchcd^=3 and filterprc>5  
and not missing(meone) and not missing(mom)));
me=meone;
run;


proc sort data=vixbeta; by rankdate; run;
proc rank data=vixbeta groups=5 out=vixbeta;
by rankdate;
var abnsir;
ranks sirr;
run;

proc rank data=vixbeta groups=5 out=vixbeta;
by rankdate;
var mom;
ranks momr;
run;

proc rank data=vixbeta groups=5 out=vixbeta;
by rankdate;
var me;
ranks mer;
run;


proc sort data=vixbeta; by rankdate sirr momr mer; run;

proc rank data=vixbeta groups=6 out=vixbeta;
by rankdate sirr momr mer;
var abnio4;
ranks iorank;
run;


%portfolio_indepsorts(vixbeta, ret, 100, 5, rankdate, storage.vixbetayret, 
iorank, vixbeta, 3, '1jan1986'd, '31dec2020'd, 1, alpha,
factordata=ffmommonthly, factordate=monthend, layout=h,
factorlist=mktrf smb umd hml, nf=4, nmin=50);


%include "&workpath/macros/portrettable.sas";
%include "&workpath/macros/portreturn.sas";
%include "&workpath/macros/portchar.sas";
%include "&workpath/macros/postform_portbeta.sas";


proc sort data=storage.vixbeta; by rankdate; run;
proc rank data=storage.vixbeta groups=3 out=storage.vixbetalg;
by rankdate;
var meone;
ranks mer;
run;


%portrettable(vixbeta, vixbetalg, storage.vixout, ng=5, keepportret=1, portretname=vixportm, 
begindate='1Jan1986'd,enddate='31Dec2020'd, datafilter=filterprc>5 and exchcd^=3 and mer=2,  
betalist=vixbeta mktbeta ,longterm=6, charnw=1);

proc sql;
create table storage.vixportm1
as select a.*, b.sent_orth
from storage.vixportm1 a left join mydata.bwsent b 
on a.rankdate=b.monthenddate;
quit;

data vix; set cboe.cboe; monthend=intnx('month',date,0,'E'); run;
proc sort data=vix nodupkey; by monthend descending date ;run;
proc sort data=vix nodupkey; by monthend ;run;
data vix; set vix;
 dvix=vxo-lag(vxo); 
 if dvix>0 then dvixpos=dvix; else dvixpos=0; 
run;

proc sql;
create table storage.vixportm1
as select a.*, b.vxo, b.dvix, dvixpos
from storage.vixportm1 a left join vix b 
on a.rankdate=b.monthend;
quit;


proc model data=storage.vixportm1(where=(port="port5_1"));
   instruments dvix vxo dvixpos sent_orth;
   ret=b0+b1*dvix+b2*vxo+b3*dvixpos+b4*sent_orth;
   fit ret/ gmm kernel=qs vardef=n;
   ods output ParameterEstimates=estimates;
run; 


