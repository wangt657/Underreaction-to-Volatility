libname storage '/scratch/ou/wangtong';

data tmp;
set crspa.dsp500(where=(caldt>='1jan1965'd));
mktrf=sprtrn*100;
date=caldt;
keep date mktrf;
run;

proc autoreg data=tmp;
   model mktrf =  / garch=(p=1, q=1);
   output out=out_data cev=cond_var;
run;

proc sort data=out_data; by date; run;
data out_data; set out_data; lagdate=lag(date); format lagdate yymmdd10.; run;

proc sql;
create table garchvar
as select a.date, a.mktrf, b.cond_var
from out_data a left join out_data b 
on a.date=b.lagdate
order by a.date;
quit;

data garchvar; set garchvar; 
dvar=cond_var-lag(cond_var); monthend=intnx('month',date,0,'E'); run;

%local START END sfilter msfvars msevars beginyear0;
options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;

%let sfilter = (exchcd in (1 2 3) and shrcd in (10 11 12) );
%let START=01JAN1970;  
%let END  =31DEC2022;
%let msfvars = permno date ret;
%let msevars = exchcd shrcd;
%crspmerge(s=d,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

proc sql;
create table _crsp2
as select a.*, intnx('month',a.date,0,'E') as rankdate, b.mktrf, a.ret-b.rf as exret
from crsp_d(where=(not missing(ret) and ret>=-1)) a left join ff.factors_daily b
on a.date=b.date;
quit;


data garchvar; set garchvar; 
if dvar<0 then dvarneg=dvar; else dvarneg=0;
if dvar<0 then negind=1; else negind=0;
run;

proc sort data=garchvar; by monthend; run;
proc means data=garchvar noprint; by monthend; output out=vixcount sum(negind)=nnum; run;

proc sql;
create table _crsp2
as select a.*, b.dvar, b.dvarneg
from _crsp2 a left join garchvar b
on a.date=b.date;
quit;

data _crsp2;
set _crsp2;
exret=exret*100;
mktrf=mktrf*100;
run;


proc sort data=_crsp2; by permno rankdate; run;
proc reg data=_crsp2(where=(not missing (exret) and not missing(mktrf) and not missing(dvar))) 
noprint edf tableout outest=storage.varbeta;
      model exret=mktrf dvar;
	  by permno rankdate;
run;

proc reg data=_crsp2(where=(not missing (exret) and not missing(mktrf) and not missing(dvar))) 
noprint edf outest=asymvarbeta;
      model exret=mktrf dvar dvarneg;
	  by permno rankdate;
run;


data asymvarbeta; set asymvarbeta; 
varbetaneg=dvar+dvarneg;
varbetapos=dvar;
run;

proc sql;
create table  varbeta
as select a.*, b.varbetaneg, b.varbetapos
from  storage.varbeta(where=(_type_="PARMS")) a left join asymvarbeta b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;

proc sql;
create table varbeta
as select a.*, b.mktrf as mktbetat, b.dvar as varbetat
from varbeta a left join storage.varbeta(where=(_type_='T')) b 
on a.permno=b.permno
and a.rankdate=b.rankdate;quit;


data storage.varbetaall;
set varbeta; 
where (_edf_>=14 or (_edf_>=12 and rankdate='30sep2001'd));
varbeta=dvar;
mktbeta=mktrf;
keep rankdate permno varbeta mktbeta varbetat mktbetat varbetaneg varbetapos;
run;


%let beginyear0=1969; 
%let START=01JAN&beginyear0;  
%let END  =31DEC2022;
%let sfilter = (exchcd in (1 2 3) and shrcd in (10 11 12));
%let msfvars = permno date prc shrout;
%let msevars = exchcd shrcd;

%crspmerge(s=m,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

proc sql;
create table storage.varbetaall
as select distinct a.*, abs(b.prc*b.shrout) as meone, abs(b.prc) as filterprc, b.exchcd, b.shrcd
from storage.varbetaall a left join (select *, intnx('month',date,0,'E') as monthend from crsp_m) b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;
*********************************************************************************;

%let start=1jan1970;
%let end=31dec2022;


options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;

%crspmerge(s=d,start=&START,end=&END,sfvars=permno date ret prc shrout,
sevars=exchcd shrcd,filters=exchcd in (1 2) and ret>=-1 and shrcd in (10 11));

data dlistreturn (keep= permno date dlret dlstcd);
set crsp.dse;
where (event= "DELIST" and "&START"d <=date<= "&END"d );
run;

proc sql;
create table crsp_d
as select a.dlret, a.dlstcd, b.*
from dlistreturn a right join crsp_d b
on a.permno=b.permno
and a.date=b.date;
quit;

data crsp_d; set crsp_d;
shrcd2=mod(shrcd,10);
shrcd1=int(shrcd/10);

if missing(dlret) and (dlstcd=500 or (520<=dlstcd<=584)) then dlret=-0.3;
if ret<-1 then ret=.;
run;

data crsp_d(drop=dlret dlstcd shrcd2 shrcd1 shrcd exchcd);
set crsp_d;
if ret^=. and dlret^=. then ret=(1+ret)*(1+dlret)-1;
if ret=. and dlret^=. and dlret>=-1 then ret=dlret;
run;

data tmp;
set crsp.dsi;
where "&START"d<=date<="&END"d;
keep date lagdate;
lagdate=lag(date);
run;


proc sql;
create table crsp_d
as select a.*, abs(c.shrout*c.prc) as me
from crsp_d(keep=permno date ret) a left join tmp b
on a.date=b.date
left join crsp_d(keep=permno date shrout prc) c
on a.permno=c.permno
and b.lagdate=c.date;
quit;

proc sort data=storage.varbetaall; by rankdate; run;

proc rank data=storage.varbetaall groups=5 out=vixbetaranks;
by rankdate; 
var varbeta;
ranks vixbetar;
run;


proc sql;
create table crsp_d2
as select a.*, b.vixbetar
from (select permno, ret, date, me, intnx('month',date,-1,'E') as monthend from crsp_d) a right join vixbetaranks  b 
on a.permno=b.permno
and a.monthend=b.rankdate;
quit;

proc sort data=crsp_d2; by date vixbetar; run;

proc means data=crsp_d2(where=(permno^=. and me^=.)) noprint; by date  vixbetar;  var ret ;  
weight me; output out=port1 mean=ret; run;


data port1;
set port1;
rankp=compress('port'||put(vixbetar+1,3.0));
run;

proc transpose data=port1(keep=date rankp ret) out=port1;
by date;
id rankp;
var ret;
run;

data port1; set port1; port5_1=port5-port1; run;


proc sql;
create table port1
as select a.*, b.mktrf, b.smb, b.hml, b.umd
from port1 a left join ff.factors_daily(where=(date>='1jan1970'd)) b 
on a.date=b.date;
quit;

proc sql;
create table port1
as select a.*, b.dvar
from port1 a left join garchvar b
on a.date=b.date;
quit;


proc model data=port1(where=('1jan1970'd<date<'1jan2016'd)) ;
   instruments dvar mktrf ;
   port5_1=b0+b1*mktrf+b2*dvar;
   fit port5_1/ gmm kernel=(bart,3,0) vardef=n;
   ods output ParameterEstimates=estimates  ResidSummary=fitout;
run;

*************************************************************************************;


proc sort data=storage.varbetaall; by rankdate; run;

proc rank data=storage.varbetaall groups=5 out=tmp;
by rankdate; 
var mktbetat;
ranks mktbetar;
run;

proc sort data=tmp; by rankdate mktbetar; run;

proc rank data=tmp groups=5 out=vixbetaranks;
by rankdate mktbetar; 
var varbetat;
ranks vixbetar;
run;

proc sql;
create table crsp_d2
as select a.*, b.mktbetar, b.vixbetar
from (select permno, ret, date, me, intnx('month',date,-1,'E') as monthend from crsp_d) a right join vixbetaranks  b 
on a.permno=b.permno
and a.monthend=b.rankdate;
quit;


proc sort data=crsp_d2; by date  mktbetar vixbetar; run;

proc means data=crsp_d2(where=(permno^=. and me^=.)) noprint; by date  mktbetar vixbetar;  var ret ;  
weight me; output out=port1 mean=ret ; run;

data port1;
set port1;
rankp=compress('port'||put(mktbetar+1,3.0)||put(vixbetar+1,3.0));
run;


proc sql;
create table port1
as select a.*, a.ret-b.rf as exret, b.mktrf, b.smb, b.hml, b.umd
from port1 a left join ff.factors_daily(where=(date>='1jan1970'd)) b 
on a.date=b.date;
quit;

proc sql;
create table port1
as select a.*, b.dvar
from port1 a left join garchvar b
on a.date=b.date;
quit;


data tmp; set port1; vixr=substr(rankp,6,1); run;
data tmp2; set storage.varbetaall; where missing(mktbetat) or missing(varbetat); run;

proc sort data=tmp; by date vixr; run;

proc means data=tmp noprint; by date vixr; var ret; output out=postport5 mean=ret; run;

proc transpose data=postport5(where=(vixr in ("1" "2" "3" "4" "5")) drop=_type_ _freq_) out=postport5;
by date;
id vixr;
var ret;
run;

proc sql;
create table postport5 
as select a.date, a._5-a._1 as port5_1, b.*
from postport5 a left join port1(where=(rankp="port33")) b
on a.date=b.date;
quit;


proc model data=postport5(where=(date<='1jan2015'd)) ;
   instruments dvar mktrf ;
   port5_1=b0+b1*mktrf+b2*dvar;
   fit port5_1/ gmm kernel=(bart,3,0) vardef=n;
   ods output ParameterEstimates=estimates  ResidSummary=fitout;
run;
