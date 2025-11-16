libname storage '/scratch/ou/wangtong';


options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;

%let msevars= shrcd exchcd dlret dlstcd;
%let msfvars = ret;

%crspmerge(s=m,start=1jan1985,end=31dec2022,
sfvars=&msfvars,sevars=&msevars,filters=shrcd in (10 11 12));
 
data crsp_m; set crsp_m;
if missing(dlret) and (dlstcd=500 or (520<=dlstcd<=584)) then dlret=-0.3;
if not missing(dlret) then ret=(1+ret)*(1+dlret)-1;
if missing(ret) and not missing(dlret) then ret=dlret;
if ret<-1 then ret=.;
run;



%crspmerge(s=m,start=1jan1986,end=31dec2023,sfvars=permno date ret prc shrout,
sevars=exchcd shrcd dlret dlstcd);


data crsp_m; set crsp_m;
if missing(dlret) and (dlstcd=500 or (520<=dlstcd<=584)) then dlret=-0.3;
if ret<-1 then ret=.;
run;

data crsp_m(drop=ret2 dlret prc shrout);
set crsp_m(rename=(ret=ret2));
where not missing(ret2) or not missing(dlret);
ret=sum(1,ret2)*sum(1,dlret)-1;
me=abs(prc)*shrout;
lagmonthend=intnx('month',date,-1,'E');
monthend=intnx('month',date,0,'E');
run;


 
data vix;
set storage.vixfactorday1;
if dvix>0 then dvixsign=1; else dvixsign=0;
monthend=intnx('month',futdate,0,'E');
run;

proc sort data=vix; by monthend dvixsign; run;

proc reg data=vix noprint; 
by monthend;
model dvix=mktrf;
output out=vixres
       r=vixres;
run;

data vixres; set vixres; if vixres>0 then dvixsign=1; else dvixsign=0; 
run;
proc sort data=vixres; by monthend dvixsign; run;
proc means data=vix noprint; by monthend ; var date; output out=mdate max=mdate; run;

proc sql;
create table vix
as select a.*, b.mdate
from vix a left join mdate b 
on a.monthend=b.monthend;
quit;

proc sort data=vixres; by monthend dvixsign; run;
proc means data=vixres noprint; by monthend dvixsign; var vixres; output out=vixresmonthlysign sum=dvix; run;

proc means data=vix noprint; by monthend mdate; var dvix; output out=vixmonthly sum=dvix; run;


proc means data=vix noprint; by monthend dvixsign; var dvix; output out=vixmonthlysign sum=dvix; run;

proc means data=vixmonthly(where=(monthend<'1jan2023'd)); var dvix; run;


proc sql;
create table vixmonthly
as select a.*, b.mktrf
from vixmonthly a left join ff.factors_monthly(where=(date>'1jan1986'd)) b 
on intck('month',b.date,a.monthend)=0;
quit;

proc sql;
create table vixmonthly
as select a.*, b.mktrf as mktrf1d
from vixmonthly a left join ff.factors_daily(where=(date>'1jan1986'd)) b
on a.mdate=b.date;
quit;

data vixmonthly;
set vixmonthly;
mktrf=(1+mktrf)/(1+mktrf1d)-1;
run;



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

proc sort data=storage.vixdatard2; by rankdate; run;
proc rank data=storage.vixdatard2(where=(filterprc>5 and meone>me_p20)) out=storage.vixdatard3 groups=4; 
by rankdate; 
var meone;
ranks merank;
run;


proc sql;
create table storage.vixdatard3
as select a.*, b.mktrf as betamonthly
from storage.vixdatard3 a left join storage.mktbetam(where=(_edf_>=14)) b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;

proc sql;
create table storage.vixdatard3
as select distinct a.*, b.ret as ret1m
from storage.vixdatard3 a left join crsp_m b 
on a.permno=b.permno
and intck('month',a.rankdate,b.date)=1
group by a.permno, a.rankdate;
quit;

proc sql;
create table storage.vixdatard3
as select distinct a.*, exp(sum(log(1+b.ret)))-1 as ret2m
from storage.vixdatard3 a left join crsp_m b 
on a.permno=b.permno
and 1<=intck('month',a.rankdate,b.date)<=2
group by a.permno, a.rankdate;
quit;

proc sql;
create table storage.vixdatard3
as select distinct a.*, exp(sum(log(1+b.ret)))-1 as ret3m
from storage.vixdatard3 a left join crsp_m b 
on a.permno=b.permno
and 1<=intck('month',a.rankdate,b.date)<=3
group by a.permno, a.rankdate;
quit;

proc sql;
create table storage.vixdatard3
as select distinct a.*, exp(sum(log(1+b.ret)))-1 as ret6m
from storage.vixdatard3 a left join crsp_m b 
on a.permno=b.permno
and 1<=intck('month',a.rankdate,b.date)<=6
group by a.permno, a.rankdate;
quit;

proc sql;
create table storage.vixdatard3
as select distinct a.*, b.ret as retlead, b.me
from storage.vixdatard3 a left join storage.msfret(where=(lead=1)) b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;


proc sql;
create table storage.vixdatard3
as select a.*, b.dimbeta
from storage.vixdatard3 a left join storage.dimsonbeta b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;

%portrettable(vixbeta, vixdatard3, storage.vixout, ng=5, keepportret=1, portretname=vixportm, 
begindate='1Jan1986'd,enddate='31Dec2022'd, datafilter=filterprc>5 and meone>me_p20   ,  
betalist=vixbeta  mktbeta , longterm=6, charnw=1, doublesort=0, dsvar=meone);

    data indata;
	set storage.vixdatard3;
	where filterprc>5 and meone>me_p20 and rankdate<'1dec2022'd and pnum>=5 and nnum>=5 and not missing(meone);
    run;
	
	proc sort data=indata; by rankdate; run;
	
	proc rank data=indata groups=5 out=indata;
	by rankdate;
	var vixbetaneg;
	ranks prerank;
	run;
	
	proc sort data=indata; by rankdate prerank; run;
	
	proc rank data=indata groups=5 out=indata;
	by rankdate prerank;
	var vixbetapos;
	ranks rank;
	run;
	    
    proc sort data=indata; by rankdate rank; run;

    proc means data=indata noprint; var betamonthly retlead ret1m ret2m ret3m ret6m ; weight me; 
    by rankdate rank; output out=portbetas mean=betamonthly retlead ret1m ret2m ret3m ret6m ; run;
    
    data portbetas;
    set portbetas; 
    rankp=compress('port'||put(rank+1,3.0));
    run;
    
    proc sort data=portbetas; by rankdate; run;
    
    proc transpose data=portbetas out=ewretdat;
    by rankdate;
    id rankp;
    var betamonthly retlead ret1m ret2m ret3m ret6m ;
    run;

    data ewretdat;
    set ewretdat;
    port5_1=port5-port1;
    run;

    proc sort data=ewretdat; by rankdate; run;
    
    proc transpose data=ewretdat out=ewretdat(drop=_label_) name=port;
    by rankdate;
    var port: ;
    id _name_;
    run;

    proc sql;
    create table storage.vixportm12
    as select a.*, b.betamonthly, b.retlead*100 as retlead, b.ret1m*100 as ret1m, b.ret2m*100 as ret2m, b.ret3m*100 as ret3m, b.ret6m*100 as ret6m
    from storage.vixportm12 a left join ewretdat b 
    on a.rankdate=b.rankdate
    and a.port=b.port;
    quit;
	
	data storage.vixportm12;
	set storage.vixportm12;
	exret=ret-mktrf*betamonthly;
	run;

proc sql;
create table tmp
as select a.*, b.dvix, b.mktrf as lagmktrf
from storage.vixportm12 a left join vixmonthly b 
on a.rankdate=b.monthend;
quit;


proc sql;
create table tmp
as select distinct a.*, sum(b.dvix) as dvix6, exp(sum(log(1+b.mktrf)))-1 as lagmktrf6
from tmp a left join vixmonthly b 
on 0<=intck('month',b.monthend, a.rankdate)<=5
group by a.port, a.rankdate;
quit;


proc sql;
create table tmp
as select a.*, b.dvix as dvixpday
from tmp a left join vixmonthlysign(where=(dvixsign=1)) b 
on a.rankdate=b.monthend;
quit;


proc sql;
create table tmp
as select a.*, b.dvix as dvixnday
from tmp a left join vixmonthlysign(where=(dvixsign=0)) b 
on a.rankdate=b.monthend;
quit;

proc sql;
create table tmp
as select a.*, b.dvix as dvixrespday
from tmp a left join vixresmonthlysign(where=(dvixsign=1)) b 
on a.rankdate=b.monthend;
quit;


proc sql;
create table tmp
as select a.*, b.dvix as dvixresnday
from tmp a left join vixresmonthlysign(where=(dvixsign=0)) b 
on a.rankdate=b.monthend;
quit;


data dvixpredret; 
set tmp; 
where rankdate>'1jan1986'd;
if dvix<0 then dvixn=dvix; else dvixn=0;
if lagmktrf>0 then mktp=lagmktrf; else mktp=0;
if dvix>4.09 then dvixlarge=dvix; else dvixlarge=0;
if dvix6<0 then dvix6n=dvix6; else dvix6n=0;
if lagmktrf6>0 then mktp6=lagmktrf6; else mktp6=0;
if dvix>8.5 then dvixlarge6=dvix6; else dvixlarge6=0;
run;

proc means data=dvixpredret(where=(port="port5_1")); var dvix dvix6; run;

proc sort data=dvixpredret(where=(port="port5_1")) nodupkey; by port rankdate; run;
data storage.dvixpredret; set storage.dvixpredret; where not missing(ret1m);  format rankdate yymmdd10.; run;

proc sql;
create table dvixpredret
as select a.*, b.ret1m as ret1mcomp
from dvixpredret a left join storage.dvixpredret b 
on a.rankdate=b.rankdate;
quit;

proc sql;
create table storage.dvixpredret
as select a.*, b.ret as ret1mcomp, b.dvix as dvixcomp, b.dvixn as dvixncomp, b.lagmktrf as lagmktrfcomp
from storage.dvixpredret a left join dvixpredret b 
on a.rankdate=b.rankdate;
quit;

%regression(dvixpredret, ret3m, dvix lagmktrf , outname=outesta1, star=1, nwqs=1);

%regression(dvixpredret, ret1m, dvix dvixn lagmktrf mktp , outname=outesta2, star=1, nwqs=1);

%regression(dvixpredret, ret3m, dvix dvixn lagmktrf dvixlarge, outname=outesta3, star=1, nwqs=1);


proc sort data=outesta1; by paraname _name_; run;
proc sort data=outesta2; by paraname _name_; run;
proc sort data=outesta3; by paraname _name_; run;

data pred1m;
merge outesta1(keep=paraname _name_ coef ) outesta2(rename=(coef=coef2) keep=paraname _name_ coef) 
outesta3(rename=(coef=coef3) keep=ind paraname _name_ coef);
by paraname _name_;
run;

proc sort data=pred1m; by ind; run;


proc sql;
create table mktregdatam
as select intnx('month',dateff,0,'E') format yymmdd10. as monthend, b.rankdate, b.ret, b.mktrf
from ff.factors_monthly(where=(dateff>"1jan1988"d) keep=dateff) a left join 
storage.vixportm1(where=(port="port5_1")) b 
on b.rankdate<a.dateff
order by a.dateff;
quit;

proc reg data=mktregdatam noprint edf outest=rollingbetam;
by monthend;
model ret=mktrf;
run;

proc sql;
create table vixportm1
as select a.*, b._edf_, a.ret-a.mktrf*b.mktrf as rethdg
from storage.vixportm1(where=(rankdate>"1jan1988"d and port="port5_1")) a left join rollingbetam b 
on a.rankdate=b.monthend;
quit;


proc sql;
create table tmp
as select a.*, b.dvix, b.mktrf as lagmktrf
from vixportm1 a left join vixmonthly b 
on a.rankdate=b.monthend;
quit;

data dvixpredret; 
set tmp; 
if dvix<0 then dvixn=dvix; else dvixn=0;
if lagmktrf>0 then mktp=lagmktrf; else mktp=0;
if dvix>5.09 then dvixlarge=dvix; else dvixlarge=0;
run;

proc means data=dvixpredret; var dvix; run;

proc sort data=dvixpredret(where=(port="port5_1")); by port rankdate; run;

%regression(dvixpredret, rethdg, dvix lagmktrf, outname=outesta1, star=1, nwqs=1);

%regression(dvixpredret, rethdg, dvix dvixn lagmktrf mktp, outname=outesta2, star=1, nwqs=1);

%regression(dvixpredret, rethdg, dvix dvixn lagmktrf mktp dvixlarge, outname=outesta3, star=1, nwqs=1);


proc sort data=outesta1; by paraname _name_; run;
proc sort data=outesta2; by paraname _name_; run;
proc sort data=outesta3; by paraname _name_; run;

data pred1mh;
merge outesta1(keep=paraname _name_ coef ) outesta2(rename=(coef=coef2) keep=paraname _name_ coef) 
outesta3(rename=(coef=coef3) keep=ind paraname _name_ coef);
by paraname _name_;
run;
proc sort data=pred1mh; by ind; run;









proc sql;
create table tmp
as select a.*, b.dvix, b.mktrf as lagmktrf
from storage.vixportm12 a left join vixmonthly b 
on a.rankdate=b.monthend;
quit;

data dvixpredret; 
set tmp; 
if dvix<0 then dvixn=dvix; else dvixn=0;
if lagmktrf>0 then mktp=lagmktrf; else mktp=0;
if dvix>5.09 then dvixlarge=dvix; else dvixlarge=0;
run;

proc means data=dvixpredret; var dvix; run;

proc sort data=dvixpredret(where=(port="port5_1")); by port rankdate; run;

%regression(dvixpredret, ret, dvix lagmktrf, outname=outestb1, star=1, nwqs=1);

%regression(dvixpredret, ret, dvix dvixn lagmktrf mktp, outname=outestb2, star=1, nwqs=1);

%regression(dvixpredret, ret, dvix dvixn lagmktrf mktp dvixlarge, outname=outestb3, star=1, nwqs=1);



proc sort data=outesta1; by paraname _name_; run;
proc sort data=outesta2; by paraname _name_; run;
proc sort data=outesta3; by paraname _name_; run;

data pred6m;
merge outesta1(keep=paraname _name_ coef ) outesta2(rename=(coef=coef2) keep=paraname _name_ coef) 
outesta3(rename=(coef=coef3) keep=ind paraname _name_ coef);
by paraname _name_;
run;

proc sort data=pred6m; by ind; run;








proc model data=tmp;
   by port;
   instruments dvix lagmktrf;
   ret=b0+b1*dvix+b3*lagmktrf;
   fit ret/ gmm kernel=qs vardef=n;
   ods output ParameterEstimates=estimates1;
run; 

proc model data=tmp;
   by port;
   instruments dvix dvixn lagmktrf mktp ;
   ret=b0+b1*dvix+b2*dvixn+b3*lagmktrf+b4*mktp;
   fit ret/ gmm kernel=qs vardef=n;
   ods output ParameterEstimates=estimates2;
run; 

proc model data=tmp;
   by port;
   instruments dvix dvixn lagmktrf mktp dvixlarge ;
   ret=b0+b1*dvix+b2*dvixn+b3*lagmktrf+b4*mktp+b5*dvixlarge;
   fit ret/ gmm kernel=qs vardef=n;
   ods output ParameterEstimates=estimates3;
run; 


proc model data=tmp;
   by port;
   instruments dvix lagmktrf;
   ret=b0+b1*dvix+b3*lagmktrf;
   fit ret/ gmm kernel=qs vardef=n;
   ods output ParameterEstimates=estimates1;
run; 

proc model data=tmp;
   by port;
   instruments dvix dvixn lagmktrf mktp ;
   ret=b0+b1*dvix+b2*dvixn+b3*lagmktrf+b4*mktp;
   fit ret/ gmm kernel=qs vardef=n;
   ods output ParameterEstimates=estimates2;
run; 

proc model data=tmp;
   by port;
   instruments dvix dvixn lagmktrf mktp dvixlarge ;
   ret=b0+b1*dvix+b2*dvixn+b3*lagmktrf+b4*mktp+b5*dvixlarge;
   fit ret/ gmm kernel=qs vardef=n;
   ods output ParameterEstimates=estimates3;
run; 









