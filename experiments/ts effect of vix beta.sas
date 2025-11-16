*explore time series effects of vix beta; 

proc means data=storage.vixbeta(where=(exchcd^=3)) noprint; by rankdate; var vixbeta; weight meone; output out=tsvixbeta mean=vixbeta; run;

proc sql;
create table tsvixbeta
as select a.*, b.mktrf
from tsvixbeta a left join ff.factors_monthly(where=(date>'1jan1980'd)) b 
on intck('month', a.rankdate, b.dateff)=1;
quit;

proc sql;
create table tsvixbeta
as select a.*, b.rvsurp, b.rvsurp*a.vixbeta as rvbetacrs
from tsvixbeta a left join storage.rvpred b
on intck('month', b.monthend, a.rankdate)=1;
quit;

proc sql;
create table tsvixbeta
as select a.*, b.dvix as stovixbeta
from tsvixbeta a left join aggvixbeta b 
on intck('month',b.monthend,a.rankdate)=0;
quit;

data tsvixbeta; set tsvixbeta; stobetacrs=rvsurp*stovixbeta; run;

proc sql;
create table tsvixbeta
as select a.*, b.oib, b.oib*a.rvsurp as oibcrs, b.sto, b.sto*a.rvsurp as stocrs
from tsvixbeta a left join oibmonth b 
on intck('month',b.monthend,a.rankdate)=0;
quit;

proc model data=tsvixbeta(where=( rankdate>'1jan1993'd));
   instruments  rvsurp sto stocrs;
   mktrf=b0+b1*rvsurp+b2*sto+b3*stocrs;
   fit mktrf/ gmm kernel=(bart,2,0) vardef=n;
   ods output ParameterEstimates=estimates  ResidSummary=fitout;
run;



data oib;
set storage.oibimpact_vol;
run;

proc sort data=oib; by permno date; run;
proc means data=oib noprint; by permno date; var sum_ibuysize sum_isellsize impact; output out=oibdaily sum=buy sell impact;run;

options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;
%crspmerge(s=d,start=1jan1992,end=31Dec2020,sfvars=permno date shrout vol ret,
sevars=exchcd shrcd);
%crspmerge(s=m,start=1jan1992,end=31Dec2020,sfvars=permno date ret shrout prc,
sevars=exchcd shrcd);

data crsp_m; set crsp_m; nextmonthend=intnx('month',date,1,'E'); me=abs(shrout*prc);run;

proc sql;
create table oibdaily
as select a.*, b.shrout
from oibdaily a left join crsp_d b 
on a.date=b.date
and a.permno=b.permno;
quit;

data oibdaily; set oibdaily; 
sto=sum(buy/shrout,-sell/shrout);
oib=sum(buy,-sell)/sum(buy,sell);
monthend=intnx('month',date,0,'E');
run;

proc sql;
create table oibdaily
as select a.*, b.dvix, b.mktrf
from oibdaily a left join storage.vixfactorday1 b 
on a.date=b.futdate;
quit;

proc sql;
create table oibdaily 
as select a.*, b.me, b.exchcd
from oibdaily a left join crsp_m b 
on a.permno=b.permno
and b.nextmonthend=a.monthend;
quit;

proc sort data=oibdaily; by date;run;
proc means data=oibdaily(where=(me^=. and exchcd^=3)) noprint; by date; weight me; var sto oib; output out=oibtsdaily mean=sto oib; run;

proc sql;
create table oibtsdaily 
as select a.*, b.dvix, b.mktrf
from oibtsdaily a left join storage.vixfactorday1 b 
on a.date=b.futdate;
quit;

proc model data=oibtsdaily noprint;
   by monthend;
   instruments mktrf dvix;
   oib=b0+b1*mktrf+b2*dvix;
   fit oib/ gmm kernel=(bart,2,0) vardef=n;
   ods output ParameterEstimates=estimates  ResidSummary=fitout;
run;

data oibtsdaily; set oibtsdaily; monthend=intnx('month',date,0,'E'); run;

proc means data=oibtsdaily noprint; by monthend; var oib sto; output out=oibmonth mean=oib sto; run;
data oibmonth; set oibmonth; format monthend yymmdd10.;run;
proc sort data=oibtsdaily; by monthend; run;

ods exclude all;
ods noresults;

proc reg data=oibtsdaily noprint outest=aggvixbeta edf;
by monthend;
model sto=mktrf dvix;
run;

ods exclude none;
ods results;
data aggvixbeta; set aggvixbeta; format monthend yymmdd10.; run;
proc sgplot data=aggvixbeta;
series x=monthend y=dvix; 
run;
proc sgplot data=oibmonth;
series x=monthend y=oib;
format monthend yymmdd10.; 
run;

proc sql;
create table storage.iodata
as select a.*, a.ior-b.ior as dior
from storage.iodata a left join storage.iodata(keep=rdate permno ior) b 
on a.permno=b.permno
and intck('qtr',b.rdate,a.rdate)=1;
quit;

proc sql;
create table storage.vixbetaio
as select a.*,  b.dior 
from storage.vixbetaio a left join storage.iodata(keep=permno rdate ior dior dbreadth where=(rdate>'1jan1985'd)) b 
on a.permno=b.permno
and a.rdate=b.rdate;
quit;

proc sql;
create table storage.vixbetaio
as select a.*, b.rdate, b.ior, b.dbreadth, b.dior 
from storage.vixbeta a left join storage.iodata(keep=permno rdate ior dior dbreadth where=(rdate>'1jan1985'd)) b 
on a.permno=b.permno
and b.rdate<=a.rankdate
group by a.permno ,a.rankdate
having b.rdate=max(b.rdate);
quit;

data ffmommonthly;
set ff.factors_monthly;
keep  mktrf smb umd hml rf monthend;
where date>'1jan1993'd;
monthend=intnx('month',dateff,-1,'E');
run;

proc sql;
create table vixsub
as select a.*, b.ret
from storage.vixbetaio(where=(filterprc>1 and exchcd=3)) a left join crsp_m b
on a.permno=b.permno
and intck('month',a.rankdate,b.date)=1;
quit;

proc sql;
create table vixsub
as select a.*, abs(b.prc*b.shrout) as me
from vixsub a left join crsp_m b
on a.permno=b.permno
and intck('month',a.rankdate,b.date)=0;
quit;

%portfolio_indepsorts(vixsub, ret, 100, 5, rankdate, vixdoubleioret,
ior, vixbeta, 3, '1jan1993'd, '31dec2019'd, 1, raw,  
factordata=ffmommonthly, factordate=monthend , layout=h,
factorlist=mktrf smb umd hml, nf=4);


%portfolio_indepsorts(vixsub, ret, 100, 5, rankdate, vixdoubleioret,
dbreadth, vixbeta, 3, '1jan1993'd, '31dec2019'd, 1, raw,  
factordata=ffmommonthly, factordate=monthend , layout=h,
factorlist=mktrf smb umd hml, nf=4);


