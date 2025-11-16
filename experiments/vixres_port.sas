libname storage '/scratch/ou/wangtong';
%global workpath;
%let workpath=/home/ou/wangt657/Underreaction to volatility;

%include "&workpath/experiments/vixbeta_res.sas";
%include "&workpath/experiments/vixbeta_qtrly.sas";


%include "&workpath/macros/simplebeta.sas";

%simplebeta();

%include "/home/ou/wangt657/mymacros/suefinal.sas";

%suefinal;

options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;

%let START=01JAN1985;  
%let END  =31DEC2020;
%let sfilter = (exchcd in (1 2 3) and shrcd in (10,11));
%let msfvars = permno date ret prc;
%let msevars = exchcd shrcd shrout;

%crspmerge(s=d,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);
data crsp_d ; set crsp_d; me=abs(prc*shrout); run;

%crspmerge(s=m,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);



data dates;
set ff.factors_daily;
where date>='1jan1980'd;
lagdate=lag(date);
keep date lagdate;
run;


proc sql;
create table earningdates
as select  a.rdq1, b.date
from (select distinct rdq1 from storage.sue_final) a left join dates b 
on  (a.rdq1=b.date or a.rdq1=b.lagdate)
order by rdq1,date;
quit;


proc sql;
create table storage.eadates(where=(not missing(permno)))
as select a.permno,a.rdq1,b.date
from storage.sue_final(where=(rdq1>='1jan1980'd)) a left join earningdates b 
on a.rdq1=b.rdq1
order by a.rdq1;
quit;


proc sql;
create table sueret(where=(not missing(permno)))
as select a.*, date as futdate
from storage.sue_final(where=(rdq1>='1jan1980'd) keep=permno rdq1) a left join dates b 
on a.rdq1=b.lagdate;
quit;

proc sql;
create table sueret
as select a.*, b.lagdate
from sueret a left join dates b 
on a.rdq1=b.date;
quit;

proc sql;
create table sueret
as select distinct a.permno, a.rdq1, a.futdate, a.lagdate, exp(sum(log(1+b.ret)))-1 as earet
from sueret a left join crsp_d b 
on a.permno=b.permno
and a.rdq1<=b.date<=a.futdate
group by a.permno, a.rdq1;
quit;

*abs(a.earet)*b.me;
proc sql;
create table sueret
as select a.*, b.me as earetme
from sueret a left join crsp_d b 
on a.permno=b.permno
and a.lagdate=b.date;
quit;

proc sort data=sueret; by rdq1; run;

proc means data=sueret noprint; by rdq1; var earetme; output out=sueretts sum=earetme; run;

proc sql;
create table sueretts
as select distinct a.date, sum(earetme) as earetme, sum(b._freq_) as n
from dates a left join sueretts b 
on a.date=b.rdq1 
or a.lagdate=b.rdq1
group by a.date;
quit;


data storage.sueretts;
set sueretts;
run;


proc sort data=crsp_d; by date; run;
proc means data=crsp_d noprint; by date; output out=mets sum(me)=me; run;

proc sql;
create table storage.sueretts
as select a.*, a.earetme/b.me as eaperc
from storage.sueretts a left join mets b 
on a.date=b.date;
quit;

proc rank data=storage.sueretts(where=(date>='1jan1986'd)) groups=10 out=storage.sueretts;
var eaperc;
ranks earank;
run;

proc sort data=storage.sueretts; by date; run;
proc sgplot data=storage.sueretts;
series x=date y=eaperc; 
run;

/*
proc sgplot data=storage.vixfactorday1; 
scatter x=mktrf y=dvix;
run;

proc reg data=storage.vixfactorday1 noprint; 
model dvix=mktrf;
  output out=storage.vixres
  r=dvixres;
run;

%vixbeta_res(1986, 2020);

%portrettable(vixbeta, vixbeta, storage.vixoutres, ng=5, keepportret=1, portretname=vixportm, 
begindate='1Jan1986'd,enddate='31Dec2020'd, datafilter=filterprc>5 and exchcd^=3,  
betalist=vixbeta ,longterm=6, charnw=1);

*/




%portrettable(dvixneg, vixbetanoreg, storage.vixoutres, ng=5, keepportret=1, portretname=vixportm, 
begindate='1Jan1986'd,enddate='31Dec2020'd, datafilter=filterprc>5 and exchcd^=3 and not missing(dvixneg),  
betalist=dvixneg ,longterm=6, charnw=1);


%portrettable(dvixpos, vixbetanoreg, storage.vixoutres, ng=5, keepportret=1, portretname=vixportm, 
begindate='1Jan1993'd,enddate='31Dec2020'd, datafilter=filterprc>5 and exchcd^=3 and not missing(dvixpos),  
betalist=dvixpos,longterm=6, charnw=1);


%portrettable(vixbeta, vixbeta, storage.vixoutres, ng=5, keepportret=1, portretname=vixportm, 
begindate='1Jan1986'd,enddate='31Dec2020'd, datafilter=filterprc>5 and exchcd^=3,  
betalist=vixbeta ,longterm=6, charnw=1);


proc rank data=storage.vixbeta(where=(exchcd^=3)) groups=3 out=storage.vixbetalarge; 
by rankdate;
var meone;
ranks mer;
run;

data storage.vixbetalarge; set storage.vixbetalarge; where mer=2; run;


%portrettable(vixbeta, vixbetalarge, storage.vixoutres, ng=5, keepportret=1, portretname=vixportm, 
begindate='1Jan1986'd,enddate='31Dec2020'd, datafilter=filterprc>5 ,  
betalist=vixbeta ,longterm=6, charnw=1);


data mktret; set ff.factors_daily; monthend=intnx('month',date,0,'E'); keep date monthend mktrf; run;
proc means data=mktret noprint; by monthend; var mktrf; output out=tmp std=mktvol; run;


proc sql;
create table vixport1
as select a.*, b.mktvol
from storage.vixportm1(where=(port="port5_1")) a left join tmp b 
on a.rankdate=b.monthend;
quit;


proc sql;
create table vixport1
as select a.*, b.vxo
from storage.vixportm1(where=(port="port5_1")) a left join cboe b 
on a.rankdate=b.monthend;
quit;

proc reg data=vixport1; 
model ret=vxo;
run;

proc model data=vixport1;
   instruments vxo;
   ret=b0+b1*vxo;
   fit ret/ gmm kernel=qs vardef=n;
   ods output ParameterEstimates=estimates;
run; 



data cboe; set cboe.cboe; monthend=intnx('month',date,0,'E'); keep date monthend vxo; run;
proc sort data=cboe nodupkey; by monthend descending date; run;
proc sort data=cboe nodupkey; by monthend; run;

data cboe; 
set cboe;
dvix=vxo-lag(vxo);
run;

proc rank data=cboe groups=10 out=cboe;
var dvix;
ranks dvixr;
run; 

proc sql;
create table tmp
as select a.*, b.dvixr
from storage.vixportm1(where=(port="port5_1")) a left join cboe b 
on a.rankdate=b.monthend;
quit; 

proc sort data=tmp; by dvixr; run;
proc means data=tmp; by dvixr; var ret; run; 



proc sgplot data=storage.vixportm1(where=(port="port5_1")); 
series x=rankdate y=ret;
run;









