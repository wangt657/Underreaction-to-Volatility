libname storage '/scratch/ou/wangtong';
%global workpath;
%let workpath=/home/ou/wangt657/Underreaction to volatility;

libname mydata '/home/ou/wangt657/data';

%include "&workpath/experiments/vixbeta_qtrly.sas";

%include "&workpath/macros/fundamentals_annual.sas";

%include "/home/ou/wangt657/mymacros/Institutionalholdings.sas";

proc sql;
create table storage.iodata
as select a.*, b.shares_adj, b.shares_adj_eq
from storage.iodata a left join storage.mfholdings2 b 
on a.permno=b.permno
and a.rdate=b.rdate;
quit;

* (a.io_total-b.io_total)/b.tso;

data intraday;
set storage.dninputdataall;
where dayspread<.1 and nightspread<.1 and -.05<qdiff<.05 and maxerr<1.05;
keep permno date qdayret qnightret qend mend;
qend=intnx('qtr',date,0,'E');
mend=intnx('qtr',date,0,'E');
run;

proc sql;
create table intradayq
as select distinct permno, qend, exp(sum(log(1+qdayret)))-1 as dayret, exp(sum(log(1+qnightret)))-1 as nightret
from intraday
group by permno, qend;
quit;

proc sql;
create table intradaym
as select distinct permno, mend, exp(sum(log(1+qdayret)))-1 as dayret, exp(sum(log(1+qnightret)))-1 as nightret
from intraday
group by permno, mend;
quit;


data oibdata1 oibdata2 oibdata3;
set storage.oibimpact;
where not missing(permno);
if period=1 then output oibdata1;
if period=2 then output oibdata2;
if period=3 then output oibdata3;
run;


data oibdata; 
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

%let START=01JAN1985;  
%let END  =31DEC2020;
%let sfilter = (exchcd in (1 2 3) and shrcd in (10,11));
%let msfvars = permno date cfacshr;
%let msevars = exchcd shrcd shrout;

%crspmerge(s=d,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

proc sql;
create table oibdata
as select a.*, (a.buysize-a.sellsize)*b.cfacshr as nettrade
from oibdata a left join crsp_d b 
on a.permno=b.permno
and a.date=b.date;
quit;


proc sort data=oibdata; by permno mend; run;
proc means data=oibdata noprint; by permno mend; var nettrade; output out=oibmonth sum=nettrade; run;
proc means data=oibdata noprint; by permno qend; var nettrade; output out=oibquarter sum=nettrade; run;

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
create table storage.iodata
as select distinct a.*,(a.io_total-b.io_total)/a.tso as ito2, (a.io_total-b.io_total)/b.io_total as ito, 
(a.tso-b.tso)/b.tso as ni, a.iod-b.iod as diod, b.io_total as lagio, 
(a.shares_adj-b.shares_adj)/a.tso as mfto, (a.shares_adj_eq-b.shares_adj_eq)/a.tso as mfto2
from storage.iodata a left join storage.iodata b 
on a.permno=b.permno
and intck('qtr', b.rdate,a.rdate)=1;
quit;

proc sql;
create table storage.iodata
as select distinct a.*, a.io_total/mean(b.io_total) as abnio, count(b.rdate) as nq,
mean(b.ior) as lagior, (a.io_total-mean(b.io_total))/a.tso as abnio2, 
(a.shares_adj-mean(b.shares_adj))/a.tso as abmf,
(a.shares_adj_eq-mean(b.shares_adj_eq))/a.tso as abmf2 
from storage.iodata a left join storage.iodata(keep=permno rdate io_total ior shares_adj shares_adj_eq) b 
on a.permno=b.permno
and 1<=intck('qtr', b.rdate,a.rdate)<=8
group by a.permno, a.rdate;
quit;

proc sort data=storage.iodata; by rdate; run;


%vixbeta_qtrly(1986,2020);

%fundamentals_annual(1984);


options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;

%let START=01JAN1985;  
%let END  =31DEC2020;
%let sfilter = (exchcd in (1 2 3) and shrcd in (10,11));
%let msfvars = permno date ret prc vol;
%let msevars = exchcd shrcd shrout;

%crspmerge(s=m,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);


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
as select distinct a.*, exp(sum(log(1+b.ret)))-1 as ret2q
from storage.vixbeta_qtr2 a left join crsp_m(keep=permno ret date) b 
on a.permno=b.permno
and intck('month', a.rankdate, b.date) in (1 2 3 4 5 6)
group by a.permno, a.rankdate;
quit;

proc sql;
create table storage.vixbeta_qtr2
as select distinct a.*, sum(b.vol/b.shrout) as to, exp(sum(log(1+b.ret)))-1 as retqlag
from storage.vixbeta_qtr2 a left join crsp_m(keep=permno ret date vol shrout) b 
on a.permno=b.permno
and intck('month', a.rankdate, b.date) in (-2 -1 0)
group by a.permno, a.rankdate;
quit;

data misp;
set mydata.stambaughmisp;
where monthenddate>'1jan1985'd;
qend=intnx('qtr',monthenddate,0,'E');
format qend yymmdd10.;
run;

proc sort data=misp; by permno qend; run;
proc means data=misp noprint; by permno qend; var misp; output out=mispq mean=misp; run;

proc sql;
create table storage.vixbeta_qtr2
as select a.*, b.misp 
from storage.vixbeta_qtr2 a left join mispq b 
on a.permno=b.permno
and a.rankdate=b.qend;
quit;


proc sql;
create table storage.vixbeta_qtr2
as select distinct a.*, b.ioc_hhi, b.dbreadth, b.numowners, b.ito, b.ito2,
b.diod, b.ni, b.lagio, b.ior, b.abnio, b.nq, b.lagior,  b.abnio2, mfto, mfto2, abmf, abmf2
from storage.vixbeta_qtr2(drop=abnio2) a left join storage.iodata b 
on a.permno=b.permno
and a.rankdate=b.rdate;
quit;

data storage.vixbeta_qtr2; set storage.vixbeta_qtr2; 
dbreadthnum=dbreadth*numowners; 
absdbn=abs(dbreadth*numowners); 
absdb=abs(dbreadth);
itonorm=ito/to;
run;

proc sql;
create table storage.vixbeta_qtr2
as select a.*, b.dshares/a.lagio as itodiverse
from storage.vixbeta_qtr2 a left join storage.tradesdiverse b 
on a.permno=b.permno
and a.rankdate=b.rdate;
quit;

proc sql;
create table storage.vixbeta_qtr2
as select a.*, b.dshares/a.lagio as itoundiverse
from storage.vixbeta_qtr2 a left join storage.tradesundiverse b 
on a.permno=b.permno
and a.rankdate=b.rdate;
quit;

proc sql;
create table storage.vixbeta_qtr2
as select distinct a.*, b.dshares/a.lagio as itocheck, 
b.dsharesmean/a.lagio as itomean, 
b.dsharesmed/a.lagio as itomed, (b.dsharesskew*(b.dsharessd**3))**(1/3)/a.lagio as dsharesskew,
b.dsharesmean/b.dsharessd/a.lagio as ito2,
b.dshares/b.dsharessd/a.lagio as ito3,
b.dsharessd/a.lagio as ito4
from storage.vixbeta_qtr2 a left join storage.alltrades b 
on a.permno=b.permno
and a.rankdate=b.rdate;
quit;

proc sql;
create table storage.vixbeta_qtr2
as select distinct a.*, b.dshares/a.lagio as itolarge 
from storage.vixbeta_qtr2 a left join storage.largetrades b 
on a.permno=b.permno
and a.rankdate=b.rdate;
quit;
proc sql;
create table storage.vixbeta_qtr2
as select distinct a.*, b.dshares/a.lagio as itosmall 
from storage.vixbeta_qtr2 a left join storage.smalltrades b 
on a.permno=b.permno
and a.rankdate=b.rdate;
quit;


data storage.vixbeta_qtr2;
set storage.vixbeta_qtr2;
if month(rankdate)<=6 then year=year(rankdate)-2;
else year=year(rankdate)-1;
run;

proc sql;
create table storage.vixbeta_qtr2
as select a.*, b.beme , b.gp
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
as select a.*, b.dimbeta
from storage.vixbeta_qtr2 a left join storage.dimsonbeta b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;


  
%include '/home/ou/wangt657/Daynightreturn/Macros/winsor.sas';

%winsor(storage.vixbeta_qtr2, vixbetawin, rankdate, mom size beme
, winsor, 1 99);


%winsor(storage.vixbeta_qtr2, vixbetawin, rankdate, ito dimbeta vixbeta
, winsor, 1 99);

proc reg data=vixbetawin(where=(not missing (ito) )) noprint;
     by rankdate;
      model abnio=mom;	
	  output out=itores
	  r=itores predicted=itopred;
run;

proc reg data=vixbetawin(where=(not missing (ito) )) noprint outest=betatrade;
     by rankdate;
      model ito=dimbeta;
run;

proc sgplot data=betatrade; 
series x=rankdate y=dimbeta;
run;

proc sql;
create table storage.vixbeta_qtr2
as select a.*, b.dimbeta as itobetacorr
from storage.vixbeta_qtr2 a left join betatrade b 
on a.rankdate=b.rankdate;
quit;

proc sql;
create table storage.vixbeta_qtr2
as select a.*, b.itores , b.itopred, b.itores+b.itopred as itorep
from storage.vixbeta_qtr2 a left join itores b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;


proc sql;
create table storage.vixbeta_qtr2
as select a.*, b.stom, b.stoday, b.noibm, b.noibday, b.netmadj, b.netdayadj
from storage.vixbeta_qtr2 a left join storage.dnoibq b 
on a.permno=b.permno
and a.rankdate=b.qend;
quit;

proc sql;
create table storage.vixbeta_qtr2
as select a.*, b.stoday as stodayp, b.netdayadj as netdayadjp
from storage.vixbeta_qtr2 a left join storage.dnoibqp b 
on a.permno=b.permno
and a.rankdate=b.qend;
quit;
proc sql;
create table storage.vixbeta_qtr2
as select a.*, b.stoday as stodayn, b.netdayadj as netdayadjn
from storage.vixbeta_qtr2 a left join storage.dnoibqn b 
on a.permno=b.permno
and a.rankdate=b.qend;
quit;

data storage.vixbeta_qtr2; 
set storage.vixbeta_qtr2;
netm=netmadj/lagio;
netday=netdayadj/lagio;
netdayp=netdayadjp/lagio;
netdayn=netdayadjn/lagio;
run;



%include '/home/ou/wangt657/Short Volume Daily/Macros/shortint.sas';

%shortint(1jan1986, 31Dec2022);

data storage.shortint;
set storage.shortint;
*where date>'1oct2007'd or (date<'1oct2007'd and day(date)<20);
where day(date)<20;
run;

options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;
%let sfilter = (shrcd in (10,11) and exchcd in (1 2 3));

%crspmerge(s=d,start=1jan1986,end=31Dec2022,sfvars=permno date cfacshr vol prc ,
sevars=exchcd shrcd shrout facshr, filters=&sfilter);

data crsp_d; set crsp_d; voladj=vol*cfacshr; me=abs(prc*shrout); prc=abs(prc); run;

proc sql;
create table shortint
as select a.*,  a.shortint*b.cfacshr as shortintadj, b.exchcd, b.shrcd, a.shortint/b.shrout as sir, b.voladj, 
b.shrout*b.cfacshr as tso
from storage.shortint a left join crsp_d b 
on a.permno=b.permno
and a.date=b.date;
quit;


data shortint; set shortint; 
qtrend=intnx('qtr',date,0,'E');
monthenddate=intnx('month',date,0,'E');
run;

proc sort data=shortint; by permno qtrend ; run;
proc means data=shortint noprint; by permno qtrend; var sir shortintadj; output out=shortintq mean=sir shortintadj; run;
/*
proc sql;
create table shortint
as select a.*, a.sir-b.sir as dsir
from shortint a left join shortint b 
on a.permno=b.permno
and intck('qtr',b.qtrend,a.qtrend)=1;
quit;*/

proc sql;
create table storage.vixbeta_qtr2
as select a.*, b.sir, b.shortintadj
from storage.vixbeta_qtr2 a left join shortintq  b 
on a.permno=b.permno
and a.rankdate=b.qtrend;
quit;

proc sql;
create table storage.vixbeta_qtr2
as select distinct a.*, a.sir/(mean(b.sir)+.001) as abnsir, mean(b.sir) as lagsir, 
a.shortintadj/(mean(b.shortintadj)+100) as abnshortint
from storage.vixbeta_qtr2(drop=abnsir) a left join shortintq  b 
on a.permno=b.permno
and intck('qtr',b.qtrend,a.rankdate) in (1 2 3 4)
group by a.permno, a.rankdate;
quit;

proc sql;
create table storage.vixbeta_qtr2
as select distinct a.*, b.nettrade
from storage.vixbeta_qtr2(drop=nettrade) a left join oibquarter b 
on a.permno=b.permno
and a.rankdate=b.qend;
quit;


proc sort data=storage.vixbeta_qtr2; by rankdate; run;
proc rank data=storage.vixbeta_qtr2(where=(exchcd^=3 and not missing(meone) and not missing(abnio) and lagior>.05)) groups=5 out=vixbeta; 
by rankdate;
var meone;
ranks mer;
run;

proc sort data=vixbeta; by rankdate mer; run;

proc rank data=vixbeta groups=3 out=vixbeta; 
by rankdate mer;
var abnio;
ranks dbr;
run;
*(where=(dbr=0));
proc rank data=vixbeta groups=5 out=vixbeta; 
by rankdate mer;
var lagior;
ranks vixr;
run;

proc sort data=vixbeta; by rankdate vixr; run;
proc means data=vixbeta(where=(not missing(meone))) noprint; by rankdate vixr; var sir abnsir abnio lagsir lagior ior abnshortint;
 weight meone; output out=vixport mean=sir abnsir abnio  lagsir  lagior ior  abnshortint; run;
	   
	
data vixport;
set vixport;
rankp=compress('port'||put(vixr+1,3.0));
run;

proc transpose data=vixport out=ewretdat;
   by rankdate;
   id rankp;
   var sir abnsir abnio  lagsir  lagior ior  abnshortint;
run;	

data ewretdat;set ewretdat; port5_1=port5-port1;run;
proc sort data=ewretdat; by _name_; run;

	
proc model data=ewretdat;
    by _name_;
   instruments /intonly;
   port5_1=b0;
   fit port5_1/ gmm kernel=qs vardef=n;
   ods output ParameterEstimates=estimates;
run; 	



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

data vixbeta_qtr; 
set storage.vixbeta_qtr2(where=(exchcd^=3 and filterprc>5 and not missing(mfto)  
and not missing(meone) and not missing(beme) and not missing(mom)));
me=meone;
retdif=retposv-retnegv;
vixbetaasym=vixbetapos-vixbetaasym;
run;

/*
proc sort data=vixbeta_qtr; by rankdate; run;
proc rank data=vixbeta_qtr groups=2 out=vixbeta_qtr(where=(betar=1)); 
by rankdate;
var dimbeta;
ranks betar;
run;*/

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
var mfto2;
ranks iorank;
run;

proc sql;
create table vixbeta_qtr
as select a.*, b.dayret, b.nightret
from vixbeta_qtr a left join intradayq b 
on a.permno=b.permno
and a.rankdate=b.qend;
quit;


libname mydata '/home/ou/wangt657/data';
data bwsent;
set mydata.bwsent;
where month(monthenddate) in (3 6 9 12);
run;
proc sort data=bwsent; by monthenddate; run;
data bwsent; set bwsent; dsent=sent_orth-lag(sent_orth); run;


proc rank data=bwsent(where=(monthenddate>'1jan1986'd)) out=bwsent2 groups=2;
var sent;
ranks sentr;
run;


proc sql;
create table vixbeta_qtr
as select a.*, b.dsent
from vixbeta_qtr a left join bwsent b 
on a.rankdate=b.monthenddate;
quit;
proc sql;
create table vixbeta_qtr
as select a.*, b.sentr
from vixbeta_qtr(drop=sentr) a left join bwsent2 b 
on a.rankdate=b.monthenddate;
quit;

proc sort data=vixbeta_qtr; by rankdate; run;
proc corr data=vixbeta_qtr noprint out=tmpcorr; by rankdate; var iorank dimbeta; run;
data tmpcorr; set tmpcorr; where _type_="CORR" and _name_="iorank"; run;
proc sql;
create table vixbeta_qtr 
as select a.*, b.dimbeta as betacorr
from vixbeta_qtr a left join tmpcorr b 
on a.rankdate=b.rankdate;
quit;

data vixbeta_qtr2; set vixbeta_qtr; where sentr=0; run;

%portfolio_indepsorts(vixbeta_qtr, retq, 100, 5, rankdate, storage.vixbetayret, 
iorank, vixbeta, 3, '1jan1986'd, '31dec2020'd, 1, raw,
factordata=ffmommonthly, factordate=monthend, layout=h,
factorlist=mktrf smb umd hml, nf=4);


*,presortlevel=double, prevar2=me;

%portrettable(vixbeta, vixbeta_qtr2, storage.vixoutres, ng=5, keepportret=1, portretname=vixportm, 
begindate='1Jan1986'd,enddate='31Dec2020'd, datafilter=filterprc>5 and exchcd^=3,  
betalist=vixbeta ,longterm=6, charnw=1);

proc sql;
create table storage.vixportm1
as select a.*, b.vixbeta as itobeta
from storage.vixportm1 a left join betatrade b 
on a.rankdate=b.rankdate;
quit;

proc sort data=storage.vixportm1; by port; run;

proc model data=storage.vixportm1;
    by port;
    instruments itobeta;
    ret=b0+b1*itobeta;
   fit ret/ gmm kernel=qs vardef=n;
   ods output ParameterEstimates=estimates;
run; 

proc sort data=betatrade; by rankdate; run;
data betatrade; set betatrade; lagdimbeta=lag(dimbeta);run;
proc model data=betatrade;
   instruments lagdimbeta;
  dimbeta=b0+b1*lagdimbeta;
   fit dimbeta/ gmm kernel=qs vardef=n;
   ods output ParameterEstimates=estimates;
run; 

proc sql;
create table storage.vixbeta2 
as select a.*,  b.ioc_hhi, b.dbreadth, b.numowners, b.ito, b.diod, b.ni, b.lagio, b.abnio, b.abnior
from storage.vixbeta a left join storage.iodata b 
on a.permno=b.permno
and intck('month',b.rdate,a.rankdate) in (0 1 2);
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
as select a.*, b.dimbeta
from storage.vixbeta2 a left join storage.dimsonbeta b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;

proc sql;
create table storage.vixbeta2 
as select a.*, b.sir, b.shortintadj, b.tso
from storage.vixbeta2 a left join shortint b 
on a.permno=b.permno
and a.rankdate=b.monthenddate;
quit;

proc sql;
create table tmp
as select distinct a.permno,a.rankdate, mean(b.sir) as lagsir, mean(b.shortintadj) as lagshortint
from (select permno ,rankdate from storage.vixbeta2) a left join shortint b
on a.permno=b.permno
and 1<=intck('month',b.date,a.rankdate)<=12
group by a.permno,a.rankdate;
quit;

proc sql;
create table storage.vixbeta2 
as select a.*, a.sir-b.lagsir as abnsir, a.shortintadj/(b.lagshortint+100) as abnshort,
(a.shortintadj-b.lagshortint)/a.tso as abnshort2
from storage.vixbeta2 a left join tmp b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;

data storage.vixbeta2;
set storage.vixbeta2;
if month(rankdate)<=6 then year=year(rankdate)-2;
else year=year(rankdate)-1;
run;

proc sql;
create table storage.vixbeta2
as select a.*, b.beme , b.gp
from storage.vixbeta2 a left join storage.annualfundamentals b 
on a.permno=b.permno
and a.year=year(b.datadate);
quit;

proc sql;
  create table momentum
  as select distinct a.permno, a.rankdate, exp(sum(log(1+b.ret)))-1 as mom
  from storage.vixbeta2(keep=permno rankdate) a left join crsp_m(keep=permno date ret) b
  on a.permno=b.permno
  and 1<=intck('month',b.date,a.rankdate)<=12
  group by a.permno, a.rankdate;
quit;


proc sql;
create table storage.vixbeta2
as select a.* , b.mom , log(a.meone) as size
from storage.vixbeta2 a left join momentum b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;
  
proc sql;
create table storage.vixbeta2
as select a.*, b.dayret, b.nightret, (1+b.dayret)*(1+b.nightret)-1 as contempret
from storage.vixbeta2 a left join intradaym b 
on a.permno=b.permno 
and a.rankdate=b.mend;
quit;

proc sql;
create table storage.vixbeta2
as select a.*, b.nettrade
from storage.vixbeta2 a left join oibmonth b 
on a.permno=b.permno
and a.rankdate=b.mend;
quit;


data bwsent;
set mydata.bwsent;
run;
proc sort data=bwsent; by monthenddate; run;

proc rank data=bwsent(where=(monthenddate>'1jan1986'd)) out=bwsent2 groups=2;
var sent_orth;
ranks sentr;
run;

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
set storage.vixbeta2(where=(exchcd^=3 and not missing(abnsir) and filterprc>5 and not missing(meone) and not missing(beme) and not missing(mom) ));
me=meone;
run;

proc sort data=vixbeta2; by rankdate; run;
proc rank data=vixbeta2 groups=5 out=vixbeta2;
by rankdate;
var meone;
ranks mer;
run;

proc rank data=vixbeta2 groups=5 out=vixbeta2;
by rankdate;
var contempret;
ranks bmr;
run;

proc rank data=vixbeta2 groups=5 out=vixbeta2;
by rankdate;
var mom;
ranks momr;
run;

proc sort data=vixbeta2; by rankdate mer bmr momr; run;

proc rank data=vixbeta2 groups=6 out=vixbeta2;
by rankdate mer bmr momr;
var nettrade;
ranks shortr;
run;

proc sql;
create table vixbeta2 
as select a.*, sentr
from vixbeta2(drop=sentr) a left join bwsent2 b 
on a.rankdate=b.monthenddate;
quit;

data vixbeta3; set vixbeta2; where sentr=1; run;

%portfolio_indepsorts(vixbeta2, ret, 100, 5, rankdate, storage.vixbetayret, 
shortr, vixbeta, 3, '1jan1993'd, '31dec2020'd, 1, raw,
factordata=ffmommonthly, factordate=monthend, layout=h,
factorlist=mktrf smb umd hml, nf=4);




*,presortlevel=double, prevar2=me；

