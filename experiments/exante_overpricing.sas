
%let beginyear=1986;
%let endyear=2022;
%let START=01JAN&beginyear; 
%let beginyear0=%eval(&beginyear-1); 
%let START0=1Dec&beginyear0; 
%let END  =31DEC&endyear;
%let filters= shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3);

proc sql;
create table vixfactordaily
as select distinct a.date, a.mktrf, a.rf, b.vix, b.vxo
from ff.factors_daily(where=("&START"d<=date<="&END"d)) a left join 
(select distinct date, vix, vxo from cboe.cboe) b 
on a.date=b.date
order by a.date;
quit;

data vixfactordaily(rename=(lagdate=date)); set vixfactordaily; 
lagdate=lag(date); dvix=vix-lag(vix); dvxo=vxo-lag(vxo); 
if date<'22sep2003'd and dvxo^=. then dvix=dvxo;
if date>='22sep2003'd and dvix=. then dvix=dvxo;
futdate=date; drop date dvxo; run;

/****************** VIX Betas **************************/

options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;

%let sfilter = (exchcd in (1 2 3) and ret>=-1);
%let msfvars = permno date ret prc shrout;
%let msevars = exchcd shrcd;
%crspmerge(s=d,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);


proc sql;
create table _crsp2(drop=ret)
as select a.*, intnx('month',a.date,0,'E') as rankdate, 
b.mktrf*100 as mktrf, (a.ret-b.rf)*100 as exret, b.dvix
from crsp_d(where=(not missing(ret))) a left join vixfactordaily b
on a.date=b.futdate;
quit;

proc sort data=_crsp2; by permno rankdate; run;
proc reg data=_crsp2(where=(not missing (exret) and not missing(mktrf) and not missing(dvix))) 
noprint edf outest=vixbetarep;
      model exret=mktrf dvix;
	  by permno rankdate;
run;

data vixbetarep;
set vixbetarep; 
where _edf_>14;
vixbeta=dvix;
mktbeta=mktrf;
keep rankdate permno vixbeta mktbeta;
run;

%let sfilter = (exchcd in (1 2 3));
%let msfvars = permno date prc shrout ret;
%let msevars = exchcd shrcd dlret dlstcd;

%crspmerge(s=m,start=&START0,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

data crsp_m; set crsp_m;
if missing(dlret) and (dlstcd=500 or (520<=dlstcd<=584)) then dlret=-0.3;
if ret<-1 then ret=.;
run;

data crsp_m(drop= prc shrout dlstcd);
set crsp_m(rename=(ret=ret0));
ret=sum(1,ret0)*sum(1,dlret)-1;
me=abs(prc)*shrout;
lagmonthend=intnx('month',date,-1,'E');
monthend=intnx('month',date,0,'E');
run;

proc sql;
create table vixbetarep
as select distinct a.*, b.me, b.exchcd, b.shrcd, mod(b.shrcd,10) as shrcd2,
int(b.shrcd/10) as shrcd1
from vixbetarep a left join crsp_m b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;

proc sql;
create table vixbetarep
as select a.*, b.ret as eventret
from vixbetarep a left join eventret b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;

proc sql;
create table vixbetarep
as select a.*, b.ret as eventretnext
from vixbetarep a left join eventret b 
on a.permno=b.permno
and intck('month',a.rankdate,b.rankdate)=1;
quit;

/********************* Post-Formation Portfolio Monthly Returns ***********************/

proc sql;
create table vixbetarep
as select distinct a.*, b.ret
from vixbetarep a left join crsp_m(where=(not missing(ret0) or not missing(dlret))) b 
on a.permno=b.permno
and a.rankdate=b.lagmonthend;
quit;
proc sql;
create table vixbetarep
as select distinct a.*, b.ret as ret0, (1+a.ret)*(1+b.ret)-1 as ret2m
from vixbetarep a left join crsp_m(where=(not missing(ret0) or not missing(dlret))) b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;
proc sql;
create table vixbetarep
as select distinct a.*, b.me as lagme
from vixbetarep a left join crsp_m(keep=permno date me) b 
on a.permno=b.permno
and intck('month',b.date,a.rankdate)=1;
quit;

data vixbetarep; set vixbetarep; 
if missing(eventret) then eventret=0; neret=(1+ret0)/(1+eventret)-1; 
if missing(eventretnext) then eventretnext=0; neret1=(1+ret)/(1+eventretnext)-1; run;

proc sql;
create table vixbetarep
as select a.*, b.vixbetapos, b.vixbetaneg
from vixbetarep a left join storage.vixbetaallstk b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;

proc sort data=vixbetarep; by rankdate; run;
proc rank data=vixbetarep(where=(&filters  and exchcd^=3 and shrcd in (10 11) and "&START"d<=rankdate<="&END"d and not missing(ret))) out=vixbetaret groups=5 ;
by rankdate;
var ret0;
ranks prerank;
run;
proc sort data=vixbetaret; by rankdate prerank; run;
proc rank data=vixbetaret out=vixbetaret groups=5 ;
by rankdate ;
var vixbetapos;
ranks betarank;
run;

proc sort data=vixbetaret; by rankdate betarank; run;

proc means data=vixbetaret(where=(me^=.)) noprint; by rankdate betarank;  var ret neret neret1 ret0 ret2m;  
weight me; output out=port1 mean= ret neret neret1 ret0 ret2m; run;

data port1;
set port1;
rankp=compress('port'||put(betarank+1,3.0));
run;

proc transpose data=port1 out=port1a;
   by rankdate;
   id rankp;
   var ret neret neret1 ret0 ret2m;
run;

data vixbetampr;
set port1a;
port5_1=port5-port1;
run;

  proc model data=vixbetampr(where=(rankdate>'1jan2001'd and _name_="ret0"));
      instruments /intonly;
      port5_1=b0;
      fit port5_1 / gmm kernel=(bart,1,0) vardef=n;
      ods output ParameterEstimates=preoexmean;
      run;
      
      
      
      
      
proc means data=vixbetaret(where=(me^=.)) noprint; by rankdate betarank;  var ret;  
weight me; output out=port1 mean=ret; run;

data port1;
set port1;
rankp=compress('port'||put(betarank+1,3.0));
run;

proc transpose data=port1 out=port1a;
   by rankdate;
   id rankp;
   var ret;
run;

data vixbetampr;
set port1a;
port5_1=port5-port1;
run;

  proc model data=vixbetampr(where=(rankdate>'1jan2001'd));
      instruments /intonly;
      port5_1=b0;
      fit port5_1 / gmm kernel=(bart,1,0) vardef=n;
      ods output ParameterEstimates=preoexmean;
      run;
      
      
      
proc sort data=storage.crspeventsave; by permno rankdate; run;
data tmp; set storage.crspeventsave; where not missing(recd) or not missing(rdq1); run;
proc sort data=tmp nodupkey; by permno date ;run;

proc sql;
create table eventret
as select distinct permno,rankdate,exp(sum(log(1+exret/100)))-1 as ret
from tmp
group by permno,rankdate;
quit;

