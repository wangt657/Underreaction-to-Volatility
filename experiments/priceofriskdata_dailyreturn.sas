%macro make25ports(outname, filter, begindate=1jan1986, enddate=31dec2022, exportdata=0);

proc sort data=storage.vixbetaallstk; by rankdate; run;

proc rank data=storage.vixbetaallstk(where=(&filter)) groups=5 out=tmp;
by rankdate; 
var capmbeta;
ranks mktbetar;
run;

proc sort data=tmp; by rankdate mktbetar; run;

proc rank data=tmp groups=5 out=vixbetaranks;
by rankdate mktbetar; 
var vixbeta;
ranks vixbetar;
run;

proc sql;
create table crsp_d2
as select a.*, b.mktbetar, b.vixbetar
from (select permno, ret, date, me, intnx('month',date,-1,'E') as monthend from crsp_d) a right join vixbetaranks  b 
on a.permno=b.permno
and a.monthend=b.rankdate;
quit;

proc sql;
create table crsp_d2
as select a.*, b.mktbeta
from crsp_d2 a left join storage.beta_welch b 
on a.permno=b.permno
and a.monthend=b.rankdate;
quit;

proc sql;
create table crsp_d2
as select a.*, a.ret-a.mktbeta*(b.mktrf+b.rf) as mktadjret
from crsp_d2 a left join ff.factors_daily(where=(date>="&START"d)) b 
on a.date=b.date;
quit;

proc sort data=crsp_d2; by date  mktbetar vixbetar; run;

proc means data=crsp_d2(where=(permno^=. and me^=.)) noprint; by date  mktbetar vixbetar;  var ret mktadjret;  
weight me; output out=port1 mean=ret mktadjret; run;


data port1;
set port1;
rankp=compress('port'||put(mktbetar+1,3.0)||put(vixbetar+1,3.0));
run;

proc sql;
create table port1
as select a.*, a.ret-b.rf as exret, b.mktrf, b.smb, b.hml, b.umd
from port1 a left join ff.factors_daily(where=(date>='1jan1986'd)) b 
on a.date=b.date;
quit;

proc sql;
create table port2
as select a.dvix, b.date, b.rankp as port, b.exret as ret, b.mktadjret, b.mktrf, b.smb, b.hml, b.umd
from storage.vixfactorday1 a right join port1 b
on a.futdate=b.date;
quit;

proc sql;
create table port2 
as select a.*, b.cma, b.rmw, b.smb as smb5
from port2 a left join storage.ff5f_day b 
on a.date=b.date;
quit;

proc sql;
create table port2 
as select a.*, b.pead, b.fin
from port2 a left join storage.dhsday b 
on a.date=b.date;
quit;

proc sql;
create table port2 
as select a.*, b.r_me, b.r_roe, b.r_ia, b.r_eg
from port2 a left join storage.q5day b 
on a.date=b.date;
quit;

proc sql;
create table port2 
as select a.*, b.mgmt, b.perf
from port2 a left join storage.m4day b 
on a.date=b.date;
quit;

proc sql;
create table port2 
as select a.*, b.hml_devil
from port2 a left join storage.hmldevildaily b 
on a.date=b.date;
quit;

data storage.port25&outname;
set port2; 
run;

%if &exportdata=1 %then %do;
proc export data=port2
	outfile="&workpath/tables/update2024/Dissection/priceofriskdaily_&outname..csv" dbms=csv replace; run;
%end;	
	
data tmp; set port2; vixr=substr(port,6,1); run;

proc sort data=tmp; by date vixr; run;

proc means data=tmp(where=("&begindate"d<=date<="&enddate"d)) noprint; by date vixr; var ret; output out=postport5 mean=ret; run;

proc transpose data=postport5(drop=_type_ _freq_) out=postport5;
by date;
id vixr;
var ret;
run;

proc sql;
create table postport5 
as select a.*, a._5-a._1 as port5_1, b.*
from postport5 a left join storage.postport25(where=(port="port33")) b
on a.date=b.date;
quit;


ods exclude all;
ods noresults;
proc model data=postport5;
   instruments dvix mktrf;
   port5_1=b0+b1*dvix+b2*mktrf;
   fit port5_1/ gmm kernel=qs vardef=n;
   ods output ParameterEstimates=estimates1  ResidSummary=fitout;
run;

proc model data=postport5;
   instruments dvix mktrf smb hml;
   port5_1=b0+b1*dvix+b2*mktrf+b3*smb+b4*hml;
   fit port5_1/ gmm kernel=qs  vardef=n;
   ods output ParameterEstimates=estimates2  ResidSummary=fitout;
run;

proc model data=postport5;
   instruments dvix mktrf smb5 hml cma rmw umd;
   port5_1=b0+b1*dvix+b2*mktrf+b3*smb5+b4*hml+b5*cma+b6*rmw+b7*umd;
   fit port5_1/ gmm kernel=qs  vardef=n;
   ods output ParameterEstimates=estimates3  ResidSummary=fitout;
run;

proc model data=postport5;
   instruments dvix mktrf r_me r_roe r_eg r_ia;
   port5_1=b0+b1*dvix+b2*mktrf+b3*r_me+b4*r_roe+b5*r_eg+b6*r_ia;
   fit port5_1/ gmm kernel=qs  vardef=n;
   ods output ParameterEstimates=estimates4  ResidSummary=fitout;
run;

proc model data=postport5;
   instruments dvix mktrf r_me mgmt perf fin pead;
   port5_1=b0+b1*dvix+b2*mktrf+b3*r_me+b4*mgmt+b5*perf+b6*fin+b7*pead;
   fit port5_1/ gmm kernel=qs vardef=n;
   ods output ParameterEstimates=estimates5  ResidSummary=fitout;
run;

proc model data=postport5;
  instruments dvix mktrf smb hml_devil r_ia r_roe umd;
   port5_1=b0+b1*dvix+b2*mktrf+b3*hml_devil+b4*r_ia+b5*r_roe+b6*umd+b7*smb;
   fit port5_1/ gmm kernel=qs vardef=n;
   ods output ParameterEstimates=estimates6  ResidSummary=fitout;
run;
ods exclude none;
ods results;
data storage.dvixpostbeta&outname(drop=parameter);
set estimates1(where=(parameter="b1") keep=parameter estimate tvalue)
estimates2(where=(parameter="b1") keep=parameter estimate tvalue)
estimates3(where=(parameter="b1") keep=parameter estimate tvalue)
estimates4(where=(parameter="b1") keep=parameter estimate tvalue)
estimates5(where=(parameter="b1") keep=parameter estimate tvalue)
estimates6(where=(parameter="b1") keep=parameter estimate tvalue);
run;


%mend make25ports;




%macro priceofriskdata_daily;

%let start=1jan1986;
%let end=31dec2022;

options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;

%crspmerge(s=d,start=&START,end=&END,sfvars=permno date ret prc shrout,
sevars=exchcd shrcd,filters=exchcd in (1 2 3) and ret>=-1);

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
where shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3);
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

%make25ports(full, shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3) , exportdata=1);

%make25ports(robust,  shrcd in (10 11) and  compme>me20 and filterprc>1 , exportdata=1 );

%make25ports(nonas,  shrcd in (10 11) and  compme>me20 and filterprc>1 and exchcd^=3 , exportdata=1);


%make25ports(full1st, shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3) , enddate=1jan2001);

%make25ports(nonas1st,  shrcd in (10 11) and  compme>me20 and filterprc>1 and exchcd^=3, enddate=1jan2001);

%make25ports(robust1st,  shrcd in (10 11) and  compme>me20 and filterprc>1, enddate=1jan2001);


%make25ports(full2nd, shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3) , begindate=1jan2001);

%make25ports(robust2nd,  shrcd in (10 11) and  compme>me20 and filterprc>1, begindate=1jan2001);

%make25ports(nonas2nd,  shrcd in (10 11) and  compme>me20 and filterprc>1 and exchcd^=3, begindate=1jan2001);


%mend priceofriskdata_daily;   
***********************************************************************************;

%let repfilter=shrcd in (10 11) and  compme>me20 and filterprc>1 and exchcd^=3;

proc rank data=storage.vixbetaallstk(where=(&repfilter)) groups=5 out=vixbetaranks;
by rankdate; 
var vixbeta;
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
from port1 a left join ff.factors_daily(where=(date>='1jan1986'd)) b 
on a.date=b.date;
quit;

proc sql;
create table port1
as select a.dvix, b.date, b.port5_1, b.mktrf, b.smb, b.hml, b.umd
from storage.vixfactorday1 a right join port1 b
on a.futdate=b.date;
quit;

proc sql;
create table port1 
as select a.*, b.cma, b.rmw, b.smb as smb5
from port1 a left join storage.ff5f_day b 
on a.date=b.date;
quit;

proc sql;
create table port1 
as select a.*, b.pead, b.fin
from port1 a left join storage.dhsday b 
on a.date=b.date;
quit;

proc sql;
create table port1 
as select a.*, b.r_me, b.r_roe, b.r_ia, b.r_eg
from port1 a left join storage.q5day b 
on a.date=b.date;
quit;

proc sql;
create table port1 
as select a.*, b.mgmt, b.perf
from port1 a left join storage.m4day b 
on a.date=b.date;
quit;

proc sql;
create table port1 
as select a.*, b.hml_devil
from port1 a left join storage.hmldevildaily b 
on a.date=b.date;
quit;


proc model data=port1 ;
   instruments dvix mktrf smb hml ;
   port5_1=b0+b1*mktrf+b2*dvix+b3*smb+b4*hml;
   fit port5_1/ gmm kernel=(bart,3,0) vardef=n;
   ods output ParameterEstimates=estimates  ResidSummary=fitout;
run;

proc model data=port1 ;
   instruments dvix mktrf r_me r_roe r_eg r_ia;
   port5_1=b0+b1*mktrf+b2*dvix+b3*r_me+b4*r_roe+b5*r_eg+b6*r_ia;
   fit port5_1/ gmm kernel=(bart,3,0) vardef=n;
   ods output ParameterEstimates=estimates  ResidSummary=fitout;
run;

proc model data=port1 ;
   instruments dvix mktrf r_me mgmt perf fin pead;
   port5_1=b0+b1*mktrf+b2*dvix+b3*r_me+b4*mgmt+b5*perf+b6*fin+b7*pead;
   fit port5_1/ gmm kernel=(bart,3,0) vardef=n;
   ods output ParameterEstimates=estimates  ResidSummary=fitout;
run;




