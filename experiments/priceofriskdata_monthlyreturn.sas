proc sql;
create table cboe
as  select distinct date, vix, vxo from cboe.cboe;
quit;

data cboe; set cboe; monthend=intnx('month',date,0,'E');
if date<'22sep2003'd then vix=vxo; 
run;

proc sort data=cboe; by monthend descending date; run;
proc sort data=cboe out=cboem nodupkey; by monthend; run;
data cboem; set cboem; dvixm=vix-lag(vix);run;

%let start=1jan1986;
%let end=31dec2022;

options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;

%crspmerge(s=m,start=&START,end=&END,sfvars=permno date ret prc shrout,
sevars=exchcd shrcd,filters=exchcd in (1 2 3) and ret>=-1);

data dlistreturn (keep= permno date dlret dlstcd);
set crsp.mse;
where (event= "DELIST" and "&START"d <=date<= "&END"d );
run;

proc sql;
create table crsp_m
as select a.dlret, a.dlstcd, b.*
from dlistreturn a right join crsp_m b
on a.permno=b.permno
and intck('month',a.date,b.date)=0;
quit;

data crsp_m; set crsp_m;
shrcd2=mod(shrcd,10);
shrcd1=int(shrcd/10);

if missing(dlret) and (dlstcd=500 or (520<=dlstcd<=584)) then dlret=-0.3;
if ret<-1 then ret=.;
run;

data crsp_m(drop=dlret dlstcd shrcd2 shrcd1 shrcd exchcd);
set crsp_m;
where shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3);
if not missing(ret) and not missing(dlret) then ret=(1+ret)*(1+dlret)-1;
if missing(ret) and not missing(dlret) and dlret>=-1 then ret=dlret;
run;


proc sql;
create table crsp_m
as select a.*, abs(b.shrout*b.prc) as me
from crsp_m(keep=permno date ret) a left join crsp_m(keep=permno date shrout prc) b
on a.permno=b.permno
and intck('month',b.date,a.date)=1;
quit;


%let filter=shrcd in (10 11) and  compme>me20 and filterprc>1;

proc sort data=storage.vixbetaallstk; by rankdate; run;

proc rank data=storage.vixbetaallstk(where=(&filter)) groups=5 out=tmp;
by rankdate; 
var vixbetapos;
ranks mktbetar;
run;

proc sort data=tmp; by rankdate mktbetar; run;

proc rank data=tmp groups=5 out=vixbetaranks;
by rankdate; 
var vixbeta;
ranks vixbetar;
run;

proc sql;
create table crsp_m2
as select a.*, b.mktbetar, b.vixbetar
from (select permno, ret, date, me, intnx('month',date,-1,'E') as monthend from crsp_m) a right join vixbetaranks  b 
on a.permno=b.permno
and a.monthend=b.rankdate;
quit;

proc sort data=crsp_m2; by date   vixbetar; run;

proc means data=crsp_m2(where=(permno^=. and me^=.)) noprint; by date   vixbetar;  var ret ;  
weight me; output out=port1 mean=ret ; run;


data port1;
set port1;
rankp=compress('port'||put(vixbetar+1,3.0));
run;


proc transpose data=port1(drop=_type_ _freq_) out=postport5;
by date;
id rankp;
var ret;
run;

proc sql;
create table postport5 
as select a.*, a.port5-a.port1 as port5_1
from postport5 a;
quit;

proc sql;
create table postport5 
as select a.*,  b.mktrf, b.smb, b.hml, b.umd
from postport5 (drop=_name_ _label_) a left join ff.factors_monthly(where=(date>='1jan1986'd)) b 
on intck('month',a.date,b.date)=0;
quit;

proc sql;
create table postport5 
as select a.mimicret, b.*
from storage.fvixretmonthly a right join postport5  b
on intck('month',a.retdate, date)=0;
quit;


proc sql;
create table postport5 
as select distinct a.*, b.rmw, b.cma, b.smb as smb5
from postport5  a left join storage.ff5f b
on intck('month',a.date,b.monthend)=0;
quit;

proc sql;
create table postport5
as select distinct a.*, r_ia, r_roe, r_eg,mgmt, perf, hml_devil, fin, pead
from postport5 a left join storage.factorzoo b
on intck('month',a.date,b.monthend)=0;
quit;

proc sql;
create table postport5
as select a.*, b.dvixm 
from postport5 a left join cboem b 
on intck('month',a.date,b.monthend)=0;
quit;

proc sql;
create table postport5
as select a.*, b.strad1m
from postport5 a left join storage.monthlystraddle b 
on intck('month',a.date,b.monthend)=0;
quit;

proc sql;
create table postport5
as select a.*, b.swapret
from postport5 a left join storage.swapreturn b 
on intck('month',a.date,b.monthend)=-1;
quit;

proc sql;
create table postport5
as select a.*, b.dvix as dvixu
from postport5 a left join storage.vixshocks b 
on intck('month',a.date,b.date)=0;
quit;

proc sql;
create table postport5
as select a.*, b.vixres
from postport5 a left join storage.vixres b 
on intck('month',a.date,b.date)=0;
quit;

proc sql;
create table postport5
as select a.*, b.rvres
from postport5 a left join storage.rvres b 
on intck('month',a.date,b.date)=0;
quit;

/*
proc means data=postport5(where=(date>'31dec2000'd)); var strad1m; run;
proc reg data=postport5(where=(date>'31dec2000'd));
model port5_1=dvixu mktrf;
run;
*/
proc corr data=postport5; var vixres strad1m dvixm port5_1 swapret dvixu; run;

proc model data=postport5(where=(date<='31dec2000'd));
   instruments vixres mktrf ;
   strad1m=b0+b1*vixres+b2*mktrf;
   fit  strad1m/ gmm kernel=qs  vardef=n;
   ods output ParameterEstimates=estimates2  ResidSummary=fitout;
run;

proc model data=postport5(where=(date<'31dec2000'd));
   instruments  rvres mktrf ;
   port5_1=b0+b1*rvres+b2*mktrf;
   fit port5_1/ gmm kernel=qs  vardef=n;
   ods output ParameterEstimates=estimates2  ResidSummary=fitout;
run;

proc model data=postport5(where=(date>'31dec2000'd));
   instruments  rvres mktrf smb5 hml rmw cma umd;
   port5_1=b0+b1*rvres+b2*mktrf+b3*smb5+b4*hml+b5*rmw+b6*cma+b7*umd;
   fit port5_1/ gmm kernel=qs  vardef=n;
   ods output ParameterEstimates=estimates2  ResidSummary=fitout;
run;

proc model data=postport5(where=(date>'31dec2000'd));
   instruments vixres mktrf smb r_roe r_eg r_ia;
   port5_1=b0+b1*vixres +b2*mktrf+b3*smb+b4*r_roe+b5*r_eg+b6*r_ia;
   fit port5_1/ gmm kernel=qs  vardef=n;
   ods output ParameterEstimates=estimates4  ResidSummary=fitout;
run;

proc model data=postport5(where=(date>'31dec2000'd));
   instruments dvixm mktrf smb mgmt perf fin pead;
   port5_1=b0+b1*dvixm+b2*mktrf+b3*smb+b4*mgmt+b5*perf+b6*fin+b7*pead;
   fit port5_1/ gmm kernel=qs vardef=n;
   ods output ParameterEstimates=estimates5  ResidSummary=fitout;
run;

proc model data=postport5(where=(date>'31dec2000'd));
   instruments dvixm mktrf smb mgmt perf fin pead;
   port5_1=b0+b1*dvixm+b2*mktrf+b3*smb+b4*mgmt+b5*perf+b6*fin+b7*pead;
   fit port5_1/ gmm kernel=qs vardef=n;
   ods output ParameterEstimates=estimates5  ResidSummary=fitout;
run;
