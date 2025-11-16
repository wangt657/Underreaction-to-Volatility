libname storage '/scratch/ou/wangtong';
%global workpath;
%let workpath=/home/ou/wangt657/Underreaction to volatility;

libname mydata '/home/ou/wangt657/data';

%include '/home/ou/wangt657/Short Volume Daily/Macros/shortint.sas';
%include '/home/ou/wangt657/mymacros/suefinal.sas';
%include "&workpath/macros/ivol.sas";


%include "/home/ou/wangt657/mymacros/Institutionalholdings.sas";

%ivol(1985);

proc sql;
create table storage.iodata
as select distinct a.*,(a.io_total-b.io_total)/b.tso as itoyear, 
(a.tso-b.tso)/b.tso as niyear,
a.ior-b.ior as dioryear
from storage.iodata a left join storage.iodata b 
on a.permno=b.permno
and intck('qtr', b.rdate,a.rdate)=4;
quit;



data tmp1; 
set storage.optvolmonthshorttermotm;
putvolumed=-putvolumed;
keep stksh secid permno callvolume putvolume callvolumeg putvolumeg callvolumed putvolumed monthend score;
run;
data tmp2; 
set storage.optvolmonthmidtermotm;
putvolumed=-putvolumed;
keep stksh secid permno callvolume putvolume callvolumeg putvolumeg callvolumed putvolumed monthend score;
run;
data tmp3; 
set storage.optvolmonthlongtermotm;
putvolumed=-putvolumed;
keep stksh secid permno callvolume putvolume callvolumeg putvolumeg callvolumed putvolumed monthend score;
run;

proc sort data=tmp1; by secid monthend; run;
proc sort data=tmp2; by secid monthend; run;
proc sort data=tmp3; by secid monthend; run;

data optvolmonth;
merge tmp1(rename=(callvolume=callshort putvolume=putshort score=scoreshort callvolumeg=callvolumegshort putvolumeg=putvolumegshort callvolumed=callvolumedshort putvolumed=putvolumedshort)) 
tmp2(rename=(callvolume=callmid putvolume=putmid stksh=stkmid score=scoremid callvolumeg=callvolumegmid putvolumeg=putvolumegmid callvolumed=callvolumedmid putvolumed=putvolumedmid))
tmp3(rename=(callvolume=calllong putvolume=putlong stksh=stklong score=scorelong callvolumeg=callvolumeglong putvolumeg=putvolumeglong callvolumed=callvolumedlong putvolumed=putvolumedlong)); 
by secid monthend;
callvolume=sum(callshort);
putvolume=sum(putshort);

callvolumeg=sum(callvolumegshort, callvolumegmid, callvolumeglong);
putvolumeg=sum(putvolumegshort, putvolumegmid, putvolumeglong);

callvolumed=sum(callvolumedshort, callvolumedmid, callvolumedlong);
putvolumed=sum(putvolumedshort, putvolumedmid, putvolumedlong);

score=mean(scoreshort, scoremid, scorelong);
if missing(stksh) then stksh=stkmid;
keep permno monthend callvolume putvolume callvolumeg putvolumeg callvolumed putvolumed stksh score;
run;



data fundqdates;
set comp.fundq;
where year(datadate)>=1984;
datadate=intnx('month',datadate,0,'E');
keep gvkey datadate;
run;


proc sql;
  create table fundqdates as
  select a.*, b.lpermno as permno, b.linkprim
  from fundqdates as a, crsp.ccmxpf_linktable as b
  where a.gvkey=b.gvkey
  and substr(b.linktype,1,1)='L' and linkprim in ('P','C')
  and (intnx('month',intnx('year',a.datadate,0,'E'),6,'E') >= b.linkdt)
  and (b.linkenddt >= intnx('month',intnx('year',a.datadate,0,'E'),6,'E')
  or missing(b.linkenddt))
  order by a.datadate, permno, b.linkprim desc;
quit;




%suefinal;

%shortint(1jan1984, 31Dec2022);

data storage.shortint;
set storage.shortint;
where  day(date)<20;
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

%crspmerge(s=d,start=1jan1984,end=31Dec2022,sfvars=permno date,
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
%let END  =31DEC2022;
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
  as select distinct a.permno, a.rankdate, exp(sum(log(1+b.ret)))-1 as mom, max(b.ret) as maxmret, mean(b.to) as to12m, 
  intnx('month',rankdate,-1,'E') as lagrankdate
  from storage.vixbeta(keep=permno rankdate) a left join crsp_m(keep=permno date ret to) b
  on a.permno=b.permno
  and 1<=intck('month',b.date,a.rankdate)<=12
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
as select a.*, b.ret as holdret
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
as select distinct a.*, b.mom
from storage.vixbeta2 a left join momentum b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;


proc sql;
create table storage.vixbeta2 
as select distinct a.*, b.to12m, b.maxmret
from storage.vixbeta2 a left join momentum b 
on a.permno=b.permno
and a.rankdate=b.lagrankdate;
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
as select a.*, b.itoyear, b.niyear, b.dioryear, intnx('month',b.rdate,0,'E') as rdate
from (select distinct permno, rankdate from storage.vixbeta2) a left join storage.iodata b 
on a.permno=b.permno
and intck('month',b.rdate,a.rankdate) in (0 1 2);
quit;


proc sql;
create table storage.vixbeta2
as select distinct a.*, b.itoyear, b.dioryear, b.niyear, b.rdate
from storage.vixbeta2 a left join tmp b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;


proc sql;
create table storage.vixbeta2
as select a.*, b.datadate
from storage.vixbeta2 a left join fundqdates b 
on a.permno=b.permno
and a.rdate=b.datadate;
quit;


proc sql;
create table storage.vixbeta2
as select a.*, b.abnsir, b.dsir as dsiryear
from storage.vixbeta2 a left join shortintmonth b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;

proc sort data= storage.vixbeta2 nodupkey; by permno rankdate; run;



%let optdataname=optvolmonth;

proc sql;
create table storage.vixbeta2
as select distinct a.*, (b.putvolume+b.callvolume)/b.stksh as optto
from storage.vixbeta2 a left join
 &optdataname b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;
*(where=(callvolume/stksh/10<5 and putvolume/stksh/10<5));

data tmp; set &optdataname; 
where score<=2 ;*and callvolume/stksh/10<5 and putvolume/stksh/10<5;
optto=sum(callvolume,putvolume)/stksh;
cpto=sum(callvolume,-putvolume)/stksh;
opttog=sum(callvolumeg,putvolumeg)/stksh;
opttod=sum(callvolumed,putvolumed)/stksh;
cto=callvolume/stksh;
pto=putvolume/stksh;

keep permno monthend optto cpto opttod opttog cto pto;
run;

proc sql;
  create table optvol
  as select distinct a.permno, a.rankdate, sum(b.optto) as opttoy, sum(b.cto) as ctoy, sum(b.pto) as ptoy, sum(b.cpto) as cptoy, sum(opttog) as opttog, sum(opttod) as opttod
  from storage.vixbeta(keep=permno rankdate) a left join tmp b
  on a.permno=b.permno
  and 0<=intck('month',b.monthend,a.rankdate)<=11
  group by a.permno, a.rankdate;
quit;

proc sql;
create table storage.vixbeta2
as select distinct a.*, b.opttoy,b.cptoy, b.opttog, b.opttod, b.ctoy, b.ptoy
from storage.vixbeta2(drop=opttoy cptoy opttog opttod ctoy ptoy) a left join optvol b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;

data storage.vixbeta2; set storage.vixbeta2;
 if missing(optto) then optto2=0; else optto2=optto;
 if missing(opttoy) then opttoy2=0; else opttoy2=opttoy;
 if missing(cptoy) then cptoy2=0; else cptoy2=cptoy;
 if missing(ctoy) then ctoy2=0; else ctoy2=ctoy;
 if missing(ptoy) then ptoy2=0; else ptoy2=ptoy;
 if missing(opttog) then opttog2=0; else opttog2=opttog;
  if missing(opttod) then opttod2=0; else opttod2=opttod;
  if missing(dsiryear) then dsiryear2=0; else dsiryear2=dsiryear;
run;

data storage.beta_welch;
set storage.beta_welch;
futdate=intnx('month',date,12,'E');
run;

proc sql;
create table storage.vixbeta2 
as select a.*, b._bswa32 as beta
from storage.vixbeta2 a left join storage.beta_welch b
on a.permno=b.permno
and a.rankdate=b.date;
quit;

proc sql;
create table storage.vixbeta2 
as select a.*, b._bswa32 as betalag
from storage.vixbeta2 a left join storage.beta_welch b
on a.permno=b.permno
and a.rankdate=b.futdate;
quit;

data storage.vixbeta2; set storage.vixbeta2; if missing(beta) then beta=betalag; run;

data tmp; 
set storage.vixbeta2; 
keep permno rankdate year;
if month(rankdate)<=6 then year=year(rankdate)-2; else year=year(rankdate)-1;
run;

proc sql;
create table tmp
as select a.*, b.rd, b.at, b.beme, b.gp,  b.inv, b.acc
from tmp a left join storage.annualfundamentals b 
on a.permno=b.permno
and a.year=b.fyear;
quit;

proc sql;
create table storage.vixbeta2
as select a.*, b.rd, b.at, b.beme, b.gp,  b.inv, b.acc
from storage.vixbeta2 a left join tmp b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;

proc sql;
create table storage.vixbeta2 
as select a.*, b.ivol
from storage.vixbeta2 a left join storage.ivol b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;


options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;

%let START=01JAN1911;  
%let END  =31DEC2022;
%let sfilter = ;
%let msfvars = permno date ;
%let msevars = ;

%crspmerge(s=m,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

proc sort data=crsp_m; by permno; run;
proc means data=crsp_m noprint; by permno; var date; output out=tmp min=firstdate; run;

proc sql;
create table storage.vixbeta2 
as select a.*, a.rankdate-b.firstdate as age
from storage.vixbeta2 a left join tmp b 
on a.permno=b.permno;
quit;

/*
proc sql;
create table storage.vixbeta2 
as select a.*, 1/b.variance as sysrisk
from storage.vixbeta2 a left join storage.monthbetas b
on a.permno=b.permno
and a.rankdate=b.form_date;
quit;
 */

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

data ffmommonthly; set ffmommonthly; format monthend yymmdd10.; run;


%include "&workpath/macros/portfolio_indepsorts.sas";

data vixbeta2; 
set storage.vixbeta2(where=(exchcd^=3 and 
filterprc>5 and not missing(meone) and not missing(beta) and at>0 and datadate>'1jan1996'd));
ret=holdret;
me=meone;
if niyear>0 then netito=max(min(niyear, niyear-itoyear),0);
else netito=min(max(niyear, niyear-itoyear),0);
*netito=max(min(niyear, niyear-itoyear),0);
*netito= sum(niyear2,-itoyear2);
netito2=niyear-itoyear;
if itoyear=. then itoyear2=0; else itoyear2=itoyear;
*mfpct=mfd/me;
*activepct=actived/me;
*if missing(numest) then numest=0;
*if missing(mfflow) then mfflow=0;
*mfflow=mfflow/meone;
*if dsir=. then dsir=0;
format rankdate yymmdd10.;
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


%include '/home/ou/wangt657/Daynightreturn/Macros/winsor.sas';

proc sort data=vixbeta2; by rankdate; run;

data vixbeta2;
set vixbeta2; 
logopt=log(.1+opttoy2/10);
lognetito=log(1+netito2);
logat=log(at);
logto=log(.1+to12m/1000);
logni=log(1+niyear);
logdsir=log(1+dsiryear/1000);
logdior=log(1+dioryear);
netito3=(1+netito2)/2;

format rankdate yymmdd10.;
run;

proc univariate data=vixbeta2; var netito2; run;


%winsor(vixbeta2, vixbeta2win, rankdate, vixbeta logopt lognetito opttoy2 logat logto beta 
dioryear dsiryear netito2 logni logdsir logdior ivol mom beme acc inv gp ret1m 
, winsor, 2.5 97.5);


proc reg data=vixbeta2win noprint; 
by rankdate;
model logopt=logat beta ; 
output out=resito
         r=resid;
run;

proc means data=vixbeta2(where=(rankdate>'1jan1996'd and opttoy2>0)); var opttoy2; run;

/*



data tmp; set vixbeta2; where rankdate='31aug2001'd; run;


data tmp; set storage.vixbeta; where '1sep2001'd<rankdate<'29oct2001'd; run;




data vixbeta2nni; set vixbeta2; where ni12m2<0;
rankr=-1;
run;

data vixbeta2; set vixbeta2pni vixbeta2nni; run;



ods graphics on;
proc univariate data=vixbeta2(where=(rd<.25)) noprint;
   histogram rd;
run;

data tmp; set vixbeta2; where rd>0; run;

*/


%portfolio_indepsorts(resito, ret, 100, 5, rankdate, storage.vixbetayret, 
resid, vixbeta, 3, '1jan1986'd, '31dec2022'd, 1, alpha,
factordata=ffmommonthly, factordate=monthend, layout=h,
factorlist=mktrf smb umd hml, nf=4, presortlevel=single, prevar2=beta, nmin=10);


%portfolio_indepsorts(resito, ret, 100, 5, rankdate, storage.vixbetayret, 
resid, vixbeta, 3, '1dec1996'd, '31dec2022'd, 1, alpha,
factordata=ffmommonthly, factordate=monthend, layout=h,
factorlist=mktrf smb umd hml, nf=4, presortlevel=single, prevar2=beta, nmin=10);



%portfolio_indepsorts(vixbeta2, ret, 100, 5, rankdate, storage.vixbetayret, 
netito2, vixbeta, 3, '1jan1986'd, '31dec2020'd, 1, alpha,
factordata=ffmommonthly, factordate=monthend, layout=h,
factorlist=mktrf smb umd hml, nf=4, presortlevel=double, prevar2=meone, npre2=5, nmin=10);


%portfolio_indepsorts(vixbeta2, ret, 100, 5, rankdate, storage.vixbetayret, 
opttoy2, vixbeta, 3, '1dec1996'd, '31dec2020'd, 1, alpha,
factordata=ffmommonthly, factordate=monthend, layout=h,
factorlist=mktrf smb umd hml, nf=4, presortlevel=double, prevar2=at, npre2=5, nmin=10);


%portfolio_indepsorts(vixbeta2, ret, 100, 5, rankdate, storage.vixbetayret, 
dsiryear2, vixbeta, 3, '1dec1986'd, '31dec2020'd, 1, alpha,
factordata=ffmommonthly, factordate=monthend, layout=h,
factorlist=mktrf smb umd hml, nf=4, presortlevel=double, prevar2=mom, npre2=5,nmin=50);


*, presortlevel=double, prevar2=meone;
*, presortlevel=double, prevar2=meone, npre2=6;

%portrettable(vixbeta, vixbeta2, storage.vixout, ng=5, keepportret=1, portretname=vixportm, 
begindate='1Jan1986'd,enddate='31Dec2020'd, datafilter=filterprc>5 and exchcd^=3 and niyear<0,  
betalist=vixbeta  mktbeta ,longterm=6, charnw=1);



data vixbeta2win;
set vixbeta2win;
optcrs=logopt*vixbeta;
netcrs=lognetito*vixbeta;
betacrs=beta*vixbeta;
atcrs=logat*vixbeta;
sircrs=dsiryear*vixbeta;
mecrs=log(meone)*vixbeta;
logme=log(meone);
tocrs=logto*vixbeta;
run;



%include '/home/ou/wangt657/mymacros/crsreg.sas';


%crsreg(vixbeta2win, ret, rankdate, vixbeta lognetito netcrs atcrs betacrs logat beta beme gp inv mom logme,
vixbetacrs, 4, 1 2 3 0, meone,  exchcd^=3 and filterprc>5  , 3, 
enddate='1dec2022'd, begindate='1jan1986'd, nedf=292, showstar=0, digit=4, weighted=1, weightvar=meone);


%crsreg(vixbeta2win, ret, rankdate, vixbeta lognetito netcrs atcrs betacrs logat beta gp inv logme beme,
vixbetacrs, 4, 1 2 3 0, meone,  exchcd^=3 and filterprc>5  , 3, 
enddate='1dec2022'd, begindate='1jan1986'd, nedf=292, showstar=0, digit=4, weighted=1, weightvar=meone);


%crsreg(vixbeta2win, ret, rankdate, vixbeta logopt optcrs    atcrs betacrs logat beta beme gp inv mom logme,
vixbetacrs, 4, 1 2 3 0, meone,  exchcd^=3 and filterprc>5, 3, 
enddate='1dec2022'd, begindate='1dec1996'd, nedf=292, showstar=0, digit=4, weighted=1, weightvar=meone);


%crsreg(vixbeta2win, ret, rankdate, vixbeta logopt optcrs atcrs betacrs logat beta ,
vixbetacrs, 4, 1 2 3 0, meone,  exchcd^=3 and filterprc>5, 3, 
enddate='1dec2022'd, begindate='1dec1996'd, nedf=292, showstar=0, digit=4, weighted=1, weightvar=meone);



*atcrs betacrs sircrs  mom ret1m ivol acc gp inv;

proc rank data=vixbeta2win groups=3 out=vixbetacrswin;
by rankdate;
var opttoy2;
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



