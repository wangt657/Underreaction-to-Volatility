data vix;
set storage.vixfactorday1;
if dvix>0 then dvixsign=1; else dvixsign=0;
monthend=intnx('month',futdate,0,'E');
logmkt=log(1+mktrf);
run;

proc sort data=vix; by monthend; run;
proc means data=vix noprint; by monthend ; var futdate; output out=mdate max=mdate; run;

proc sql;
create table vix
as select a.*, b.mdate
from vix a left join mdate b 
on a.monthend=b.monthend;
quit;

proc sort data=vix; by monthend; run;

proc means data=vix(where=(futdate^=mdate)) noprint; by monthend mdate; 
var dvix mktrf; output out=vixmonthly sum(dvix)=dvix std(mktrf)=mktvol; run;

data vixmonthly; 
set vixmonthly;
dmktvol=mktvol-lag(mktvol);
run;

proc sql;
create table vixmonthly
as select a.*, b.mktrf
from vixmonthly a left join ff.factors_monthly(where=(date>='1jan1986'd)) b 
on intck('month',b.date,a.monthend)=0;
quit;

proc sql;
create table vixmonthly
as select a.*, b.mktrf as mktrf1d
from vixmonthly a left join ff.factors_daily(where=(date>'1jan1986'd)) b
on a.mdate=b.date;
quit;

data vixmonthly(drop=mktrf1d);
set vixmonthly;
mktrf=(1+mktrf)/(1+mktrf1d)-1;
run;
 
    data indata;
	set storage.vixbeta;
	where filterprc>5 and meone>me_p20 and rankdate<'1dec2022'd and not missing(meone);
    run;
	
	proc sql;
	create table indata
	as select a.*, b._bswa32 as welchbeta
	from indata a left join storage.beta_welch b 
	on a.permno=b.permno
	and a.rankdate=b.date;
	quit;
	
	proc sql;
	create table indata
	as select a.*, b._bswa32 as welchbetalast
	from indata a left join storage.beta_welch(where=(date='31dec2021'd)) b 
	on a.permno=b.permno;
	quit;
	
	data indata; set indata; if year(rankdate)=2022 then welchbeta=welchbetalast; run;

 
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
lagmonthend=intnx('month',date,-1,'E');
run;
    
proc sql;
create table indata
as select distinct a.*, b.ret as ret1m
from indata a left join crsp_m b 
on a.permno=b.permno
and a.rankdate=b.lagmonthend;
quit;

data mktret;
set ff.factors_monthly;
mktret1m=mktrf+rf;
lagmonthend=intnx('month',date,-1,'E');
run;

proc sql;
create table indata
as select a.*, b.mktret1m
from indata a left join mktret b 
on a.rankdate=b.lagmonthend;
quit;

data indata;
set indata;
adjret=ret1m-welchbeta*mktret1m;
run;


proc sort data=indata; by rankdate; run;
	
	proc rank data=indata groups=5 out=indata;
	by rankdate;
	var vixbetapos;
	ranks prerank;
	run;
	
	proc sort data=indata; by rankdate prerank; run;
	
	proc rank data=indata groups=5 out=indata;
	by rankdate prerank;
	var vixbetaneg;
	ranks rank;
	run;
	    
    proc sort data=indata; by rankdate rank; run;

    proc means data=indata noprint; var adjret ret1m ; weight meone; 
    by rankdate rank; output out=portbetas mean= adjret ret1m ; run;
    
    data portbetas;
    set portbetas; 
    rankp=compress('port'||put(rank+1,3.0));
    run;
    
    proc sort data=portbetas; by rankdate; run;
    
    proc transpose data=portbetas out=ewretdat;
    by rankdate;
    id rankp;
    var adjret ret1m  ;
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
create table ewretdat
as select a.*, b.dvix, b.mktrf as lagmktrf
from ewretdat a left join vixmonthly b 
on a.rankdate=b.monthend;
quit;


data ewretdat; 
set ewretdat; 
where rankdate>'1jan1986'd;
if dvix<0 then dvixn=dvix; else dvixn=0;
if dvix>5 then dvixlarge=dvix; else dvixlarge=0;
adjret=adjret*100;
format rankdate yymmdd10.;
run;

data dvixpredret;
set ewretdat;
where port="port5";
run;

%regression(dvixpredret, adjret, dvix lagmktrf, outname=outesta1, star=1, nwqs=1);

%regression(dvixpredret, adjret, dvix dvixn  lagmktrf, outname=outesta2, star=1, nwqs=1);

proc sort data=ewretdat; by port rankdate; run;
proc export data=ewretdat(keep=rankdate port adjret lagmktrf dvix dvixn)
outfile="&workpath/tables/update2024/posadjporttsout.csv" dbms=csv replace; run;
