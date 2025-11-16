data vix;
set storage.vixfactorday1;
if dvix>0 then dvixsign=1; else dvixsign=0;
monthend=intnx('month',futdate,0,'E');
run;

proc sort data=vix; by monthend dvixsign; run;
proc means data=vix noprint; by monthend ; var dvix; output out=vixmonthly sum=dvix; run;

proc means data=vixmonthly(where=(monthend<'1jan2023'd)); var dvix; run;


proc sql;
create table vixmonthly
as select a.*, b.mktrf
from vixmonthly a left join ff.factors_monthly(where=(date>'1jan1987'd)) b 
on intck('month',b.date,a.monthend)=0;
quit;





data storage.vixdatard2;
set storage.vixdatard;
if missing(rd) then rd=0;
if missing(npatentnorm) then npatentnorm=0;
run;

proc sort data=storage.vixdatard2; by rankdate; run;
proc rank data=storage.vixdatard2(where=(rd>0)) out=vixdatard groups=2; 
by rankdate; 
var rd;
ranks rdrank;
run;

data vixdatanord;
set storage.vixdatard2(where=(rd=0));
rdrank=-1;
run;

data vixdatard;
set vixdatanord vixdatard;
rdrank=rdrank+1;
run;


proc rank data=storage.vixdatard2(where=(npatentnorm>0)) out=vixdatapat groups=2; 
by rankdate; 
var npatentnorm;
ranks patrank;
run;

data vixdatanopat;
set storage.vixdatard2(where=(npatentnorm=0));
patrank=-1;
run;

data vixdatapat;
set vixdatanopat vixdatapat;
patrank=patrank+1;
run;

proc sql;
create table  storage.vixdatard2
as select a.*, b.rdrank
from  storage.vixdatard2 a left join vixdatard b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;

proc sql;
create table  storage.vixdatard2
as select a.*, b.patrank
from  storage.vixdatard2 a left join vixdatapat b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;


%portrettable(vixbeta, vixbeta, storage.vixout, ng=5, keepportret=1, portretname=vixportm, 
begindate='1Jan1986'd,enddate='31Dec2022'd, datafilter=filterprc>5 and meone>me_p20   ,  
betalist=vixbeta  mktbeta , longterm=6, charnw=1);
   

proc sql;
create table tmp
as select a.*, b.dvix, b.mktrf as lagmktrf
from storage.vixportm1 a left join vixmonthly b 
on a.rankdate=b.monthend;
quit;

data dvixpredret; 
set tmp; 
where rankdate>'1jan1986'd;
if dvix<0 then dvixn=dvix; else dvixn=0;
if lagmktrf>0 then mktp=lagmktrf; else mktp=0;
if dvix>5.09 then dvixlarge=dvix; else dvixlarge=0;
run;

proc means data=dvixpredret; var dvix; run;

proc sort data=dvixpredret(where=(port="port5_1")); by port rankdate; run;


proc sql;
create table dvixpredret
as select distinct a.*, exp(sum(log(1+b.ret/100)))-1 as lowret6
from dvixpredret a left join storage.vixportm1(where=(port="port1")) b 
on 0<=intck('month',a.rankdate,b.rankdate)<=5
group by a.rankdate;
quit;


proc sql;
create table dvixpredret
as select distinct a.*, exp(sum(log(1+b.ret/100)))-1 as highret6
from dvixpredret a left join storage.vixportm1(where=(port="port5")) b 
on 0<=intck('month',a.rankdate,b.rankdate)<=5
group by a.rankdate;
quit;

proc sql;
create table dvixpredret
as select distinct a.*, exp(sum(log(1+b.ret/100)))-1 as lowret12
from dvixpredret a left join storage.vixportm1(where=(port="port1")) b 
on 0<=intck('month',a.rankdate,b.rankdate)<=11
group by a.rankdate;
quit;


proc sql;
create table dvixpredret
as select distinct a.*, exp(sum(log(1+b.ret/100)))-1 as highret12
from dvixpredret a left join storage.vixportm1(where=(port="port5")) b 
on 0<=intck('month',a.rankdate,b.rankdate)<=11
group by a.rankdate;
quit;

data dvixpredret;
set dvixpredret;
hmlret6=100*(highret6-lowret6);
hmlret12=100*(highret12-lowret12);
run;


%regression(dvixpredret, ret, dvix lagmktrf, outname=outesta1, star=1, nwqs=1);

%regression(dvixpredret, ret, dvix dvixn lagmktrf mktp, outname=outesta2, star=1, nwqs=1);

%regression(dvixpredret, ret, dvix dvixn lagmktrf mktp dvixlarge, outname=outesta3, star=1, nwqs=1);


proc sort data=outesta1; by paraname _name_; run;
proc sort data=outesta2; by paraname _name_; run;
proc sort data=outesta3; by paraname _name_; run;

data pred1m;
merge outesta1(keep=paraname _name_ coef ) outesta2(rename=(coef=coef2) keep=paraname _name_ coef) 
outesta3(rename=(coef=coef3) keep=ind paraname _name_ coef);
by paraname _name_;
run;

proc sort data=pred1m; by ind; run;



%regression(dvixpredret, hmlret6, dvix lagmktrf, outname=outesta1, star=1, nwqs=1);

%regression(dvixpredret, hmlret6, dvix dvixn lagmktrf mktp, outname=outesta2, star=1, nwqs=1);

%regression(dvixpredret, hmlret6, dvix dvixn lagmktrf mktp dvixlarge, outname=outesta3, star=1, nwqs=1);


proc sort data=outesta1; by paraname _name_; run;
proc sort data=outesta2; by paraname _name_; run;
proc sort data=outesta3; by paraname _name_; run;

data pred6m;
merge outesta1(keep=paraname _name_ coef ) outesta2(rename=(coef=coef2) keep=paraname _name_ coef) 
outesta3(rename=(coef=coef3) keep=ind paraname _name_ coef);
by paraname _name_;
run;

proc sort data=pred6m; by ind; run;



%regression(dvixpredret, hmlret12, dvix lagmktrf, outname=outesta1, star=1, nwqs=1);

%regression(dvixpredret, hmlret12, dvix dvixn lagmktrf mktp, outname=outesta2, star=1, nwqs=1);

%regression(dvixpredret, hmlret12, dvix dvixn lagmktrf mktp dvixlarge, outname=outesta3, star=1, nwqs=1);


proc sort data=outesta1; by paraname _name_; run;
proc sort data=outesta2; by paraname _name_; run;
proc sort data=outesta3; by paraname _name_; run;

data pred12m;
merge outesta1(keep=paraname _name_ coef ) outesta2(rename=(coef=coef2) keep=paraname _name_ coef) 
outesta3(rename=(coef=coef3) keep=ind paraname _name_ coef);
by paraname _name_;
run;

proc sort data=pred12m; by ind; run;



