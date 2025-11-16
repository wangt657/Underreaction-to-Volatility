%macro postform_portbeta(freq, outname, factordata=vixfactor, factorname1=dvix, factorname2=mktsqr, betadata=vixbeta, 
betaname=vixbeta, betaname2=coskew, dsname=mktbetasingle, ds=0, dsn=10, keepport=0, portname=na, quarterly=0, START=1jan1986
,END=31dec2020, betabyvix=0, ngroup=5, filters=exchcd^=3 and filterprc>5, factornum=2, 
asymfactor=0, dsffilters=exchcd in (1 2 3) and shrcd in (10 11), nwkernel=qs);

/*freq=Week or Day, no quotes;
portfolios have a one-month holding period;
*/

ods exclude all;
ods noresults;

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
where &dsffilters;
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

%if &ds=0 %then %do;
proc sort data=storage.&betadata; by rankdate; run;
proc rank data=storage.&betadata(where=(&filters and "&START"d<=rankdate<="&END"d)) out=betaranks groups=&ngroup ;
by rankdate;
var &betaname;
ranks bearr;
run;
%end;

%if &ds=1 %then %do;
proc sort data=storage.&betadata; by rankdate; run;
proc rank data=storage.&betadata(where=(&filters and "&START"d<=rankdate<="&END"d)) out=preranks groups=&dsn;
by rankdate;
var &dsname;
ranks dsr;
run;

proc sort data=preranks; by rankdate dsr; run;
proc rank data=preranks out=betaranks groups=&ngroup;
by rankdate dsr;
var &betaname;
ranks bearr;
run;
%end;

data betaranks;
set betaranks;
where "&START"d<=rankdate<=intnx('month',"&END"d,-1,'E');
run;

%if &quarterly=1 %then %do;
proc sql;
create table crsp_d2
as select a.*, b.bearr
from (select permno, ret, date, me from crsp_d) a right join betaranks(where=(month(rankdate) in (3 6 9 12)))  b 
on a.permno=b.permno
and intck('month',b.rankdate,a.date) in (1 2 3);
quit;
%end;

%else %do;
proc sql;
create table crsp_d2
as select a.*, b.bearr
from (select permno, ret, date, me, intnx('month',date,-1,'E') as monthend from crsp_d) a right join betaranks  b 
on a.permno=b.permno
and a.monthend=b.rankdate;
quit;
%end;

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

proc sort data=crsp_d2; by date bearr; run;

proc means data=crsp_d2(where=(me^=.)) noprint; by date  bearr;  var ret mktadjret;  
weight me; output out=port1 mean=ret mktadjret; run;

data port1;
set port1;
rankp=compress('port'||put(bearr+1,3.0));
run;

proc sql;
create table port1
as select a.*, a.ret-b.rf as exret
from port1 a left join ff.factors_daily(where=(date>='1jan1986'd)) b 
on a.date=b.date;
quit;


proc transpose data=port1 out=port1a;
   by date;
   id rankp;
   var exret mktadjret;
run;

data port1a;
set port1a;
port&ngroup._1=port&ngroup.-port1;
run;

proc transpose data=port1a out=port1a(drop=_label_) name=port;
by date;
var port: ;
id _name_;
run;


data dates;
set ff.factors_daily;
where date>="&START"d;
keep date ind;
ind=_n_;
run;


 
%if &freq=Week %then %do;
proc sql;
create table dates
as select distinct a.date, b.date as futdate
from dates a left join dates b
on a.ind+5=b.ind;
quit;
proc sql;
create table wkret
as select distinct a.*, c.futdate, b.port, exp(sum(log(1+b.exret)))-1 as ret,
exp(sum(log(1+b.mktadjret)))-1 as mktadjret 
from storage.&factordata a left join dates  c
on a.date=c.date
left join port1a b
on a.date<b.date<=c.futdate
group by a.date, b.port;
quit; 


%end;

%else %do;
proc sql;
create table dates
as select distinct a.date, b.date as futdate
from dates a left join dates b
on a.ind+1=b.ind;
quit;
proc sql;
create table wkret
as select a.*, b.port, b.exret as ret, b.mktadjret, c.futdate
from storage.&factordata.day1 a left join dates c
on a.date=c.date
left join port1a b 
on c.futdate=b.date;
quit;
%end;



data wkret;
set wkret;
where not missing(port);
mktret=mktrf*100;
ret=ret*100;
mktsqr=mktsqr*10000;
mktadjret=mktadjret*100;
if mktret>0 then mktretpos=mktret; else mktretpos=0;
if mktret<0 then mktretneg=mktret; else mktretneg=0;
if &factorname1<0 then &factorname1.neg=&factorname1; else &factorname1.neg=0;
if &factorname1>0 then &factorname1.pos=&factorname1; else &factorname1.pos=0;
run;

%if &keepport=1 %then %do;
data storage.&portname;
set wkret;
run;
%end;

proc sort data=wkret; by port; run;

%if &factornum=2 and &asymfactor=0 %then %do;

proc model data=wkret(where=("&START"d<=date<="&END"d));
   by port;
   instruments mktret &factorname1;
   ret=b0+b1*mktret+b2*&factorname1;
   fit ret/ gmm kernel=&nwkernel vardef=n;
   ods output ParameterEstimates=estimates0  ResidSummary=fitout;
run; 

data estimates0;
set estimates0;
ls=length(port);
keep parameter port estimate tvalue ls;
run;
proc sort data=estimates0; by ls port; run;

proc transpose data=estimates0(where=(parameter="b1") drop=ls) out=estimates0a(drop=_label_ parameter);  
   by parameter;
   id port;
   var estimate tvalue;
run;
proc transpose data=estimates0(where=(parameter="b2") drop=ls) out=estimates0b(drop=_label_ parameter);  
   by parameter;
   id port;
   var estimate tvalue;
run;

data estimates0a;
merge estimates0a(where=(_name_="Estimate")) 
estimates0a(where=(tname="tValue") keep=port&ngroup._1 _name_ rename=(port&ngroup._1=tstat _name_=tname));
paraname="Mkt Beta";
drop tname;
run;
data estimates0b;
merge estimates0b(where=(_name_="Estimate")) 
estimates0b(where=(tname="tValue") keep=port&ngroup._1 _name_ rename=(port&ngroup._1=tstat _name_=tname));
paraname="&betaname";
drop tname;
run;

data estimates;length paraname $ 15; set estimates0b estimates0a; run;

%end;


%else %if &factornum=2 and &asymfactor=1 %then %do;

proc model data=wkret(where=("&START"d<=date<="&END"d));
   by port;
   instruments mktret &factorname1 &factorname1.neg;
   ret=b0+b1*mktret+b2*&factorname1+b3*&factorname1.neg;
   fit ret/ gmm kernel=&nwkernel vardef=n;
   ods output ParameterEstimates=estimates0pos  ResidSummary=fitout;
run; 


proc model data=wkret(where=("&START"d<=date<="&END"d));
   by port;
   instruments mktret &factorname1 &factorname1.pos;
   ret=b0+b1*mktret+b2*&factorname1+b3*&factorname1.pos;
   fit ret/ gmm kernel=&nwkernel vardef=n;
   ods output ParameterEstimates=estimates0neg  ResidSummary=fitout;
run; 



data estimates0pos;
set estimates0pos;
ls=length(port);
keep parameter port estimate tvalue ls;
run;
proc sort data=estimates0pos; by ls port; run;


data estimates0neg;
set estimates0neg;
ls=length(port);
keep parameter port estimate tvalue ls;
run;
proc sort data=estimates0neg; by ls port; run;



proc transpose data=estimates0pos(where=(parameter="b2") drop=ls) out=estimates0a(drop=_label_ parameter);  
   by parameter;
   id port;
   var estimate tvalue;
run;

proc transpose data=estimates0neg(where=(parameter="b2") drop=ls) out=estimates0b(drop=_label_ parameter);  
   by parameter;
   id port;
   var estimate tvalue;
run;



data estimates0a;
merge estimates0a(where=(_name_="Estimate")) 
estimates0a(where=(tname="tValue") keep=port&ngroup._1 _name_ rename=(port&ngroup._1=tstat _name_=tname));
paraname="&betaname.pos";
drop tname;
run;
data estimates0b;
merge estimates0b(where=(_name_="Estimate")) 
estimates0b(where=(tname="tValue") keep=port&ngroup._1 _name_ rename=(port&ngroup._1=tstat _name_=tname));
paraname="&betaname.neg";
drop tname;
run;


data estimates;length paraname $ 15; set estimates0a estimates0b; run;

%end;

%else %do;
proc model data=wkret(where=("&START"d<=date<="&END"d));
   by port;
   instruments mktret &factorname1 &factorname2;
   ret=b0+b1*mktret+b2*&factorname1+b3*&factorname2;
   fit ret/ gmm kernel=&nwkernel vardef=n;
   ods output ParameterEstimates=estimates0  ResidSummary=fitout;
run; 

data estimates0;
set estimates0;
ls=length(port);
keep parameter port estimate tvalue ls;
run;
proc sort data=estimates0; by ls port; run;

proc transpose data=estimates0(where=(parameter="b1") drop=ls) out=estimates0a(drop=_label_ parameter);  
   by parameter;
   id port;
   var estimate tvalue;
run;
proc transpose data=estimates0(where=(parameter="b2") drop=ls) out=estimates0b(drop=_label_ parameter);  
   by parameter;
   id port;
   var estimate tvalue;
run;

proc transpose data=estimates0(where=(parameter="b3") drop=ls) out=estimates0c(drop=_label_ parameter);  
   by parameter;
   id port;
   var estimate tvalue;
run;

data estimates0a;
merge estimates0a(where=(_name_="Estimate")) 
estimates0a(where=(tname="tValue") keep=port&ngroup._1 _name_ rename=(port&ngroup._1=tstat _name_=tname));
paraname="Mkt Beta";
drop tname;
run;
data estimates0b;
merge estimates0b(where=(_name_="Estimate")) 
estimates0b(where=(tname="tValue") keep=port&ngroup._1 _name_ rename=(port&ngroup._1=tstat _name_=tname));
paraname="&betaname";
drop tname;
run;
data estimates0c;
merge estimates0c(where=(_name_="Estimate")) 
estimates0c(where=(tname="tValue") keep=port&ngroup._1 _name_ rename=(port&ngroup._1=tstat _name_=tname));
paraname="&betaname2";
drop tname;
run;

data estimates;length paraname $ 15; set estimates0b estimates0c estimates0a; run;

%end;

proc model data=wkret(where=("&START"d<=date<="&END"d));
   by port;
   instruments &factorname1;
   ret=b0+b1*&factorname1;
   fit ret/ gmm kernel=&nwkernel vardef=n;
   ods output ParameterEstimates=estimates0  ResidSummary=fitout;
run; 

data estimates0;
set estimates0;
ls=length(port);
keep parameter port estimate tvalue ls;
run;
proc sort data=estimates0; by ls port; run;

proc transpose data=estimates0(where=(parameter="b1") drop=ls) out=estimates0(drop=_label_ parameter);  
   by parameter;
   id port;
   var estimate tvalue;
run;

data estimates0;
merge estimates0(where=(_name_="Estimate")) 
estimates0(where=(tname="tValue") keep=port&ngroup._1 _name_ rename=(port&ngroup._1=tstat _name_=tname));
paraname="Optfact beta";
drop tname;
run;

data estimates; set estimates estimates0; run;

proc model data=wkret(where=("&START"d<=date<="&END"d));
   by port;
   instruments mktret;
   ret=b0+b1*mktret;
   fit ret/ gmm kernel=&nwkernel vardef=n;
   ods output ParameterEstimates=estimates0  ResidSummary=fitout;
run; 

data estimates0;
set estimates0;
ls=length(port);
keep parameter port estimate tvalue ls;
run;
proc sort data=estimates0; by ls port; run;

proc transpose data=estimates0(where=(parameter="b1") drop=ls) out=estimates0(drop=_label_ parameter);  
   by parameter;
   id port;
   var estimate tvalue;
run;

data estimates0;
merge estimates0(where=(_name_="Estimate")) 
estimates0(where=(tname="tValue") keep=port&ngroup._1 _name_ rename=(port&ngroup._1=tstat _name_=tname));
paraname="CAPM beta";
drop tname;
run;

data estimates; set estimates estimates0; run;

proc model data=wkret(where=(mktret<0 and "&START"d<=date<="&END"d));
   by port;
   instruments mktret;
   ret=b0+b1*mktret;
   fit ret/ gmm kernel=&nwkernel vardef=n;
   ods output ParameterEstimates=estimates0  ResidSummary=fitout;
run; 

data estimates0;
set estimates0;
ls=length(port);
keep parameter port estimate tvalue ls;
run;
proc sort data=estimates0; by ls port; run;

proc transpose data=estimates0(where=(parameter="b1") drop=ls) out=estimates0(drop=_label_ parameter);  
   by parameter;
   id port;
   var estimate tvalue;
run;

data estimates0;
merge estimates0(where=(_name_="Estimate")) 
estimates0(where=(tname="tValue") keep=port&ngroup._1 _name_ rename=(port&ngroup._1=tstat _name_=tname));
paraname="Down beta";
drop tname;
run;

data estimates; set estimates estimates0;run;

proc model data=wkret(where=(mktret>0 and "&START"d<=date<="&END"d));
   by port;
   instruments mktret;
   ret=b0+b1*mktret;
   fit ret/ gmm kernel=&nwkernel vardef=n;
   ods output ParameterEstimates=estimates0  ResidSummary=fitout;
run; 

data estimates0;
set estimates0;
ls=length(port);
keep parameter port estimate tvalue ls;
run;
proc sort data=estimates0; by ls port; run;

proc transpose data=estimates0(where=(parameter="b1") drop=ls) out=estimates0(drop=_label_ parameter);  
   by parameter;
   id port;
   var estimate tvalue;
run;

data estimates0;
merge estimates0(where=(_name_="Estimate")) 
estimates0(where=(tname="tValue") keep=port&ngroup._1 _name_ rename=(port&ngroup._1=tstat _name_=tname));
paraname="Up beta";
drop tname;
run;


data estimates; set estimates estimates0;run;


%if &ds=0 %then %do;
data storage.&outname.&freq; set estimates estimates0;run;
%end;
%else %do;
data storage.&outname.ds&freq; set estimates estimates0;run;
%end;

PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;
PROC DATASETS LIB=work NOlist MEMTYPE=view kill;RUN; QUIT;

ods exclude none;
ods results;
%mend; 



