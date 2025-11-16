%macro order_imbalance;

data oib;
set storage.oibimpact_vol;
run;

proc sort data=oib; by permno date; run;
proc means data=oib noprint; by permno date; var sum_ibuysize sum_isellsize impact; output out=oibdaily sum=buy sell impact;run;

options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;
%crspmerge(s=d,start=1jan1992,end=31Dec2020,sfvars=permno date shrout vol ret,
sevars=exchcd shrcd);
%crspmerge(s=m,start=1jan1992,end=31Dec2020,sfvars=permno date ret shrout vol prc,
sevars=exchcd shrcd);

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

proc sort data=oibdaily; by permno monthend; run;
proc means data=oibdaily(where=(dvix>0)) noprint; by permno monthend; var sto oib impact; output out=oibhighvix mean=stoh oibh impacth; run;
proc means data=oibdaily(where=(dvix<0)) noprint; by permno monthend; var sto oib impact; output out=oiblowvix mean=stol oibl impactl; run;
proc means data=oibdaily noprint; by permno monthend; var sto oib impact; output out=oibmonth mean=sto oib impact; run;

proc sql;
create table storage.vixbetaoib
as select a.*, b.stoh, b.oibh, b.impacth
from storage.vixbeta(where=(rankdate>'1jan1993'd)) a left join oibhighvix b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;

proc sql;
create table storage.vixbetaoib
as select a.*, b.stol, b.oibl, b.impactl
from storage.vixbetaoib a left join oiblowvix b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;

proc sql;
create table storage.vixbetaoib
as select a.*, b.sto, b.oib, b.impact
from storage.vixbetaoib a left join oibmonth b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;

proc sql;
create table storage.vixbetaoib
as select a.*, b.ivol
from storage.vixbetaoib a left join storage.ivol b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;


proc sql;
create table storage.vixbetaoib
as select a.*, b.sto as lagsto, b.oib as lagoib
from storage.vixbetaoib a left join oibmonth b 
on a.permno=b.permno
and intck('month',a.rankdate,b.monthend)=-1;
quit;

proc sql;
create table storage.vixbetaoib
as select distinct a.*, b.rdate, b.ior, b.dbreadth 
from storage.vixbetaoib a left join storage.iodata(keep=permno rdate ior dbreadth where=(rdate>'1jan1985'd)) b 
on a.permno=b.permno
and b.rdate<=a.rankdate
group by a.permno ,a.rankdate
having b.rdate=max(b.rdate);
quit;

proc sql;
create table storage.vixbetaoib
as select a.*, b.ior as lagior
from storage.vixbetaoib a left join storage.vixbetaoib(keep=permno rankdate ior) b 
on a.permno=b.permno
and intck('month',b.rankdate,a.rankdate)=3;
quit;

proc sql;
create table storage.vixbetaoib
as select a.*,b.dvixday, b.dvixnight
from storage.vixbetaoib a left join storage.vixbetadn b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;

proc sql;
create table storage.vixbetaoib
as select a.*, b.stovixbeta, b.tovixbeta, b.oibvixbeta
from storage.vixbetaoib a left join storage.oibreg b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;

proc sql;
create table crsp_d
as select a.*, a.vol/a.shrout as to, b.dvix, b.mktrf
from crsp_d a left join storage.vixfactorday1 b 
on a.date=b.futdate;
quit;

data crsp_d; set crsp_d; monthend=intnx('month',date,0,'E'); run;


proc sort data=crsp_d; by permno monthend; run;
proc means data=crsp_d(where=(dvix>0)) noprint; by permno monthend; var to; output out=tohighvix mean=to; run;
proc means data=crsp_d(where=(dvix<0)) noprint; by permno monthend; var to; output out=tolowvix mean=to; run;

proc sql;
create table storage.vixbetaoib
as select a.*, b.to as toh, c.to as tol
from storage.vixbetaoib a left join tohighvix b
on a.permno=b.permno
and a.rankdate=b.monthend
left join tolowvix c 
on a.permno=c.permno
and a.rankdate=c.monthend;
quit;

data storage.vixbetaoib; set storage.vixbetaoib; if ior=. then ior2=0; else ior2=ior; run;
%include "&workpath/macros/portfolio_indepsorts.sas";

data ffmommonthly;
set ff.factors_monthly;
keep  mktrf smb umd hml rf monthend;
where date>'1jan1993'd;
monthend=intnx('month',dateff,-1,'E');
run;

proc sql;
create table vixsub
as select a.*, b.ret
from storage.vixbetaoib(where=(filterprc>1 and exchcd^=3)) a left join crsp_m b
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

%portfolio_indepsorts(vixsub, mktbetasingle, 100, 5, rankdate, storage.vixdoublestoret,
lagior, vixbeta, 3, '1jan1993'd, '31dec2019'd, 1, raw,  
factordata=ffmommonthly, factordate=monthend , layout=h,
factorlist=mktrf smb umd hml, nf=4);


%portfolio_indepsorts(vixsub, ret, 100, 5, rankdate, storage.vixdoublestoret,
sto, vixbeta, 3, '1jan1993'd, '31dec2019'd, 1, raw,  
factordata=ffmommonthly, factordate=monthend , layout=h,
factorlist=mktrf smb umd hml, nf=4);

%portfolio_indepsorts(vixsub, stoh, 1, 5, rankdate, storage.vixdoublestoh,
sto, vixbeta, 3, '1jan1993'd, '31dec2019'd, 1, raw,  
factordata=ffmommonthly, factordate=monthend , layout=h,
factorlist=mktrf smb umd hml, nf=4);

%portfolio_indepsorts(vixsub, stol, 1, 5, rankdate, storage.vixdoublestol,
sto, vixbeta, 3, '1jan1993'd, '31dec2019'd, 1, raw,  
factordata=ffmommonthly, factordate=monthend , layout=h,
factorlist=mktrf smb umd hml, nf=4);

%portfolio_indepsorts(vixsub, ret, 100, 5, rankdate, storage.vixdoubleior,
ior, vixbeta, 3, '1jan1993'd, '31dec2019'd, 1, raw,  
factordata=ffmommonthly, factordate=monthend , layout=h,
factorlist=mktrf smb umd hml, nf=4);


%portrettable(vixbeta, vixbetaoib, storage.vixoutoibh, ng=5,  
begindate='1Jan1993'd,enddate='31Dec2019'd, datafilter=filterprc>1 and exchcd^=3, 
betalist=tovixbeta oibvixbeta stovixbeta,longterm=6);

%portrettable(oibh, vixbetaoib, storage.vixoutoibh, ng=5,  
begindate='1Jan1993'd,enddate='31Dec2019'd, datafilter=filterprc>1 and exchcd^=3,  doublesort=1, dsvar=vixbeta,
betalist=stoh,longterm=6);

%portrettable(oibl, vixbetaoib, storage.vixoutoibl, ng=5,  
begindate='1Jan1993'd,enddate='31Dec2019'd, datafilter=filterprc>1 and exchcd^=3,  doublesort=1, dsvar=vixbeta,
betalist=stoh,longterm=6);

%portrettable(vixbeta, vixbetaoib, storage.vixoutdsoibh, ng=5,  
begindate='1Jan1993'd,enddate='31Dec2019'd, datafilter=filterprc>1 and exchcd^=3,  doublesort=1, dsvar=stoh,
betalist=stoh,longterm=6);

%portfolio_indepsorts(vixsub, sto, 1, 5, rankdate, storage.vixdoublestoh,
tol, vixbeta, 3, '1jan1993'd, '31dec2019'd, 1, raw,  
factordata=ffmommonthly, factordate=monthend , layout=h,
factorlist=mktrf smb umd hml, nf=4);

data storage.vixbetaoib; set storage.vixbetaoib; to=toh+tol;run;

%portrettable(vixbeta, vixbetaoib, vixout, ng=5, keepportret=1, portretname=vixbetalowio,
begindate='1Jan1993'd,enddate='31Dec2019'd, datafilter=filterprc>1 and exchcd^=3, dsvar=lagior,
betalist=stovixbeta  oibvixbeta tovixbeta,longterm=6, indepsort=1, indeprange=0, nds=3);

%portrettable(vixbeta, vixbetaoib, vixout, ng=5, keepportret=1, portretname=vixbetamedio,
begindate='1Jan1993'd,enddate='31Dec2019'd, datafilter=filterprc>1 and exchcd^=3, dsvar=lagior,
betalist=stoh,longterm=6, indepsort=1, indeprange=1, nds=3);

%portrettable(vixbeta, vixbetaoib, vixout, ng=5, keepportret=1, portretname=vixbetahiio,
begindate='1Jan1993'd,enddate='31Dec2019'd, datafilter=filterprc>1 and exchcd^=3, dsvar=lagior,
betalist=stoh,longterm=6, indepsort=1, indeprange=2, nds=3);

%portrettable(dvixnight, vixbetaoib, vixout, ng=5, keepportret=0, portretname=vixbetaivol,
begindate='1Jan1993'd,enddate='31Dec2019'd, datafilter=filterprc>1 and exchcd^=3, dsvar=ivol, doublesort=0,
betalist=stoh stol oibh oibl sto oib,longterm=6);

%tspredict(storage.vixbetalowio1);
data storage.model1lowio; set storage.model1; run;
%tspredict(storage.vixbetamedio1);
data storage.model1medio; set storage.model1; run;
%tspredict(storage.vixbetahiio1);
data storage.model1hiio; set storage.model1; run;


%portfolio_indepsorts(vixsub, ret, 100, 5, rankdate, vixdoubleior,
lagto, vixbeta, 3, '1jan1993'd, '31dec2019'd, 1, raw,  
factordata=ffmommonthly, factordate=monthend , layout=h,
factorlist=mktrf smb umd hml, nf=4);


proc sql;
create table vixsub
as select a.*, b.vol/b.shrout as lagto
from vixsub a left join crsp_m b
on a.permno=b.permno
and intck('month',b.date,a.rankdate)=1;
quit;




/*

proc sql;
create table vixportm
as select a.*, b.exret as oibret
from storage.vixportm1 a left join storage.oibhport1 b 
on a.port=b.port
and a.rankdate=b.rankdate
order by a.port, a.rankdate;
quit;

proc model data=vixportm(where=(port="port5_1" and rankdate>'1jan1988'd));
   by port;
   instruments  oibret;
   exret=b0+b1*oibret;
   fit exret/ gmm kernel=(bart,2,0) vardef=n;
   ods output ParameterEstimates=estimates4  ResidSummary=fitout4;
run; 


*/
%mend;


