/***This program calculates the post-formation beta with respect to the volatility risk mimicking portfolio***/
/*********************** Coefficient b1 in output file postfvixbeta is BETA_FVIX *****************************/
/*********************** It runs on Wharton Research Data Service (WRDS) Cloud *******************************/
/*Missing returns are handled using the standard procedure, though omitting this has no material impact on results*/
ods exclude all; ods noresults;
/************** Set Sample Period and Stock Selection *******/
%let beginyear=1986; %let endyear=2000;
%let filters= shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3);
/***************** Daily Changes in VIX *********************/

%let START=01JAN&beginyear; 
%let beginyear0=%eval(&beginyear-1); 
%let START0=1Dec&beginyear0; 
%let END  =31DEC&endyear;

proc sql; create table vixfactordaily as select distinct a.date, a.mktrf, a.rf, b.vix, b.vxo
from ff.factors_daily(where=("&START"d<=date<="&END"d)) a left join 
(select distinct date, vix, vxo from cboe.cboe) b 
on a.date=b.date order by a.date; quit;

data vixfactordaily; set vixfactordaily; 
lagdate=lag(date); dvix=vix-lag(vix); dvxo=vxo-lag(vxo); 
if date<'22sep2003'd and dvxo^=. then dvix=dvxo;
if date>='22sep2003'd and dvix=. then dvix=dvxo; drop dvxo; run;
/****************** Calculate VIX Betas **************************/

options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;

%let sfilter = (exchcd in (1 2 3) and ret>=-1);
%let msfvars = permno date ret prc shrout;
%let msevars = exchcd shrcd;
%crspmerge(s=d,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

proc sql; create table _crsp2(drop=ret) as select a.*, intnx('month',a.date,0,'E') as rankdate, 
b.mktrf*100 as mktrf, (a.ret-b.rf)*100 as exret, b.dvix
from crsp_d(where=(not missing(ret))) a left join vixfactordaily b on a.date=b.date; quit;

proc sort data=_crsp2; by permno rankdate; run;
proc reg data=_crsp2(where=(not missing (exret) and not missing(mktrf) and not missing(dvix))) 
noprint edf outest=vixbetarep;
model exret=mktrf dvix; by permno rankdate; run;

data vixbetarep; set vixbetarep; where _edf_>14;
vixbeta=dvix; mktbeta=mktrf; keep rankdate permno vixbeta mktbeta; run;

%let sfilter = (exchcd in (1 2 3));
%let msfvars = permno date prc shrout ret;
%let msevars = exchcd shrcd dlret dlstcd;

%crspmerge(s=m,start=&START0,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

data crsp_m; set crsp_m;
if missing(dlret) and (dlstcd=500 or (520<=dlstcd<=584)) then dlret=-0.3;
if ret<-1 then ret=.; run;

data crsp_m(drop= prc shrout dlstcd);set crsp_m(rename=(ret=ret0));
ret=sum(1,ret0)*sum(1,dlret)-1;
me=abs(prc)*shrout;
lagmonthend=intnx('month',date,-1,'E');
monthend=intnx('month',date,0,'E'); run;

proc sql; create table vixbetarep
as select distinct a.*, b.me, b.exchcd, b.shrcd, mod(b.shrcd,10) as shrcd2,
int(b.shrcd/10) as shrcd1 from vixbetarep a left join crsp_m b 
on a.permno=b.permno and a.rankdate=b.monthend; quit;
/********************* Post-Formation Portfolio Monthly Returns ***********************/

proc sql; create table vixbetarep as select distinct a.*, b.ret
from vixbetarep a left join crsp_m(where=(not missing(ret0) or not missing(dlret))) b 
on a.permno=b.permno and a.rankdate=b.lagmonthend; quit;

proc sort data=vixbetarep; by rankdate; run;
proc rank data=vixbetarep(where=(&filters and "&START"d<=rankdate<="&END"d and not missing(ret))) 
out=vixbetaret groups=5;by rankdate;var vixbeta;ranks betarank;run;

proc sort data=vixbetaret; by rankdate betarank; run;

proc means data=vixbetaret(where=(me^=.)) noprint; by rankdate betarank;  var ret;  
weight me; output out=port1 mean=ret; run;

data port1;set port1; rankp=compress('port'||put(betarank+1,3.0));run;

proc sql; create table port1 as select a.*, a.ret-b.rf as exret
from port1 a left join ff.factors_monthly(where=(date>='1jan1986'd)) b 
on intck('month',a.rankdate,b.date)=1; quit;

proc transpose data=port1 out=port1a;by rankdate;id rankp;var exret;run;

data vixbetampr;set port1a; port5_1=port5-port1;run;
/********************* Post-Formation Portfolio Daily Returns *************************/

data dlistreturn(keep= permno date dlret dlstcd);
set crsp.dse; where (event= "DELIST" and "&START"d<=date<="&END"d );run;

proc sql; create table crsp_d as select a.dlret, a.dlstcd, b.*
from dlistreturn a right join crsp_d b on a.permno=b.permno and a.date=b.date; quit;

data crsp_d; set crsp_d;
shrcd2=mod(shrcd,10); shrcd1=int(shrcd/10);
if missing(dlret) and (dlstcd=500 or (520<=dlstcd<=584)) then dlret=-0.3;
if ret<-1 then ret=.; run;

data crsp_d(drop=dlret dlstcd shrcd2 shrcd1 shrcd exchcd); set crsp_d;
where &filters;
if ret^=. and dlret^=. then ret=(1+ret)*(1+dlret)-1;
if ret=. and dlret^=. and dlret>=-1 then ret=dlret; run;

data dates; set crsp.dsi; where "&START"d<=date<="&END"d; keep date lagdate; lagdate=lag(date); run;

proc sql;create table crsp_d as select a.*, abs(c.shrout*c.prc) as me
from crsp_d(keep=permno date ret) a left join dates b on a.date=b.date
left join crsp_d(keep=permno date shrout prc) c
on a.permno=c.permno and b.lagdate=c.date;quit;

proc sort data=vixbetarep; by rankdate; run;
proc rank data=vixbetarep(where=(&filters and "&START"d<=rankdate<="&END"d)) out=betaranks groups=5;
by rankdate;var vixbeta;ranks betarank;run;

data betaranks; set betaranks;
where "&START"d<=rankdate<=intnx('month',"&END"d,-1,'E');run;

proc sql;create table crsp_d2 as select a.*, b.betarank
from (select permno, ret, date, me, intnx('month',date,-1,'E') as monthend from crsp_d) a 
right join betaranks  b 
on a.permno=b.permno and a.monthend=b.rankdate;quit;

proc sort data=crsp_d2; by date betarank; run;

proc means data=crsp_d2(where=(me^=.)) noprint; by date betarank;  var ret;  
weight me; output out=port1 mean=ret; run;

data port1; set port1; rankp=compress('port'||put(betarank+1,3.0)); run; 

proc sql; create table port1 as select a.*, a.ret-b.rf as exret
from port1 a left join ff.factors_daily(where=(date>='1jan1986'd)) b 
on a.date=b.date; quit;

proc transpose data=port1 out=port2;by date;id rankp;var exret;run;

data port2; set port2; port5_1=port5-port1; run;

proc transpose data=port2 out=port2(drop=_label_) name=port;
by date;var port: ;id _name_;run;

proc sql;create table postdailyret as select a.*, b.port, b.exret
from vixfactordaily a left join port2 b on a.date=b.date;quit;

data postdailyret; set postdailyret; where not missing(port); mktret=mktrf*100; exret=exret*100; run;
/******************** Calculate Mimicking Portolio Returns ********************/

proc transpose data=postdailyret(keep=date port exret) out=postdailyret2;
by date;id port;var exret;run;

proc sql;create table postdailyret2 as select a.*, b.dvix as dvix, 
intnx('month',a.date,0,'E') as monthend from postdailyret2 a left join vixfactordaily b on a.date=b.date; quit;

proc sort data=postdailyret2; by monthend; run;
proc reg data=postdailyret2 outest=mimicloading noprint; 
by monthend; model dvix=port1 port2 port3 port4 port5;run;

proc sql; create table fvixret  as select a.*, 
a.port1*b.port1+a.port2*b.port2+a.port3*b.port3+a.port4*b.port4+a.port5*b.port5 as mimicret
from vixbetampr a left join mimicloading b on intck('month',a.rankdate,b.monthend)=1; quit;
/*********************Calculate FVIX Betas *************************/

proc transpose data=vixbetampr out=vixbetampr2(drop=_label_) name=port;
by rankdate; var port: ; id _name_; run;

proc sql; create table vixbetampr2 as select a.*, b.mimicret
from vixbetampr2 a left join fvixret b 
on a.rankdate=b.rankdate order by a.port; quit;

proc sql; create table vixbetampr2
as select distinct a.*, b.mktrf,  b.hml, b.smb
from vixbetampr2 a left join ff.factors_monthly(where=('1jan1986'd<=date)) b
on intck('month',a.rankdate,b.date)=1 order by a.port; quit;

proc model data=vixbetampr2;
by port; instruments mimicret mktrf hml smb ;
exret=b0+b1*mimicret+b2*mktrf+b3*hml+b4*smb;
fit exret / gmm kernel=(bart,1,0) vardef=n;
ods output ParameterEstimates=postfvixbeta;run; 
/********************** END  ****************************/
ods exclude none; ods results;