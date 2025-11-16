%macro mktadjvixport;

    data indata;
	set storage.vixbeta;
	where filterprc>5 and meone>me_p20 and rankdate<'1dec2022'd and not missing(meone);
    run;
	
	proc sql;
	create table indata
	as select a.*, b.mktbeta as welchbeta
	from indata a left join storage.beta_welch b 
	on a.permno=b.permno
	and a.rankdate=b.rankdate;
	quit;
	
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

proc sql;
create table indata
as select a.*, b.ivol
from indata a left join storage.ivol b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;


proc sort data=indata; by rankdate; run;
	
	proc rank data=indata groups=8 out=indata;
	by rankdate;
	var ivol;
	ranks prerank;
	run;
	
	proc sort data=indata; by rankdate prerank; run;
	
	proc rank data=indata groups=5 out=indata;
	by rankdate prerank;
	var vixbeta;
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
    
    proc transpose data=ewretdat out=storage.posvixport(drop=_label_) name=port;
    by rankdate;
    var port: ;
    id _name_;
    run;
    
    data storage.vixport;
    set storage.posvixport;
    exret=100*adjret;
    run;
    
    
%mend;




    

%macro asymmetricvixbeta_ts(dvixname,retname);


proc import dbms=csv datafile="&workpath/Data/ht2022_updated.csv" 
out=ht replace;run;

data sp;
set crspa.dsp500;
where '1jan2023'd>caldt>'1jan1986'd;
run;

data sp;
merge sp ht(firstobs=2);
vol=sqrt(var);
dvix=(vol-lag(vol))*100;
keep caldt sprtrn vol dvix;
run;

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

proc sql;
create table vix 
as select a.*, b.dvix as dvixg
from vix a left join sp b 
on a.futdate=b.caldt;
quit;

proc sort data=vix; by monthend dvixsign; run;
proc means data=vix(where=( futdate^=mdate)) noprint; by monthend dvixsign; var dvix logmkt; output out=vixmonthlysign sum=dvix logmkt; run;

proc sort data=vix; by monthend; run;
/*
proc means data=vix(where=(futdate^=mdate)) noprint; by monthend mdate; var dvix; output out=vixmonthly sum=dvix; run;
*/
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


data WORK.MLDATA;
    %let _EFIERR_ = 0; /* set the ERROR detection macro variable */
    infile '/home/ou/wangt657/Underreaction to volatility/Data/LM_data.csv' 
           delimiter = ',' MISSOVER DSD lrecl=32767 firstobs=2;
    
    informat year best32.;
    informat month best32.;
    informat Erv_ma best32.;  /* Set Erv_ma as numeric */
    informat E_rv best32.;    /* Set E_rv as numeric */
    informat vix best32.;
    informat fret best32.;
    
    format year best12.;
    format month best12.;
    format Erv_ma best12.;  /* Set Erv_ma as numeric */
    format E_rv best12.;    /* Set E_rv as numeric */
    format vix best12.;
    format fret best12.;
    
    input
        year
        month
        Erv_ma  /* Removed $ to make it numeric */
        E_rv    /* Removed $ to make it numeric */
        vix
        fret;
        
    if _ERROR_ then call symputx('_EFIERR_',1);  /* set ERROR detection macro variable */
   monthend=intnx('month',mdy(month,1,year),0,'E');
   format monthend yymmdd10.;
run;

data mldata;
set mldata;
if e_rv<erv_ma then mistaken=e_rv-erv_ma; else mistaken=0;
mistake= e_rv-erv_ma;
run;


proc sql;
create table vixmonthly
as select a.*, b.mistake*100 as mistake, b.mistaken*100 as mistaken
from vixmonthly a left join mldata b 
on a.monthend=b.monthend;
quit;



%portrettable(vixbetapos, vixbeta, storage.vixout, ng=5, keepportret=1, portretname=vixportm, 
begindate='1Jan1986'd,enddate='30nov2022'd, datafilter=filterprc>5 and meone>me_p20 and pnum>=5 and nnum>=5  ,  
betalist=vixbeta  mktbeta , longterm=6, charnw=1, doublesort=1, dsvar=vixbetaneg, nds=5, retname=&retname );

proc sql;
create table tmp
as select a.*, b.dvix, b.mktrf as lagmktrf, b.dmktvol, b.mistake, b.mistaken
from storage.vixportmds1 a left join vixmonthly b 
on intck('month',a.rankdate,b.monthend)=0;
quit;

data dvixpredretpos; 
set tmp; 
where rankdate>'1jan1986'd;
if dvix<0 then dvixn=dvix; else dvixn=0;
if dmktvol<0 then dmktvoln=dmktvol; else dmktvoln=0;
format rankdate yymmdd10.;
run;

proc sort data=dvixpredretpos; by port rankdate; run;


%portrettable(vixbetaneg, vixbeta, storage.vixout, ng=5, keepportret=1, portretname=vixportm, 
begindate='1Jan1986'd,enddate='30nov2022'd, datafilter=filterprc>5 and meone>me_p20 and pnum>=5 and nnum>=5  ,  
betalist=vixbeta  mktbeta , longterm=6, charnw=1, doublesort=1, dsvar=vixbetapos, nds=5 );

proc sql;
create table tmp
as select a.*, b.dvix, b.mktrf as lagmktrf, b.dmktvol, b.mistake, b.mistaken
from storage.vixportmds1 a left join vixmonthly b 
on a.rankdate=b.monthend;
quit;

data dvixpredretneg; 
set tmp; 
where rankdate>'1jan1986'd;
if dvix<0 then dvixn=dvix; else dvixn=0;
if dmktvol<0 then dmktvoln=dmktvol; else dmktvoln=0;
format rankdate yymmdd10.;
run;

proc sort data=dvixpredretneg; by port rankdate; run;


%do i=1 %to 6;

%if &i<6 %then %do;
data dvixpredret1;
set dvixpredretpos;
where port="port&i";
run;
%end;
%else %do;
data dvixpredret1;
set dvixpredretpos;
where port="port5_1";
run;
%end;


%regression(dvixpredret1, exret, &dvixname lagmktrf, outname=outesta1, star=1, nwqs=1);

%regression(dvixpredret1, exret, &dvixname &dvixname.n lagmktrf , outname=outesta2, star=1, nwqs=1);

proc sort data=outesta1; by paraname _name_; run;
proc sort data=outesta2; by paraname _name_; run;

%if &i=1 %then %do;

data pred1mshortpos;
set outesta1(keep=ind paraname _name_ coef);
run;
data pred1mlongpos;
set outesta2(keep=ind paraname _name_ coef);
run;

%end;

%else %do;

data pred1mshortpos;
merge pred1mshortpos outesta1(rename=(coef=coef&i) keep=paraname _name_ coef);
by paraname _name_;
run;

data pred1mlongpos;
merge pred1mlongpos outesta2(rename=(coef=coef&i) keep=paraname _name_ coef);
by paraname _name_;
run;

%end;


%if &i<6 %then %do;
data dvixpredret1;
set dvixpredretneg;
where port="port&i";
run;
%end;
%else %do;
data dvixpredret1;
set dvixpredretneg;
where port="port5_1";
run;
%end;

%regression(dvixpredret1, exret, &dvixname lagmktrf  , outname=outesta1, star=1, nwqs=1);

%regression(dvixpredret1, exret, &dvixname &dvixname.n lagmktrf, outname=outesta2, star=1, nwqs=1);

proc sort data=outesta1; by paraname _name_; run;
proc sort data=outesta2; by paraname _name_; run;


%if &i=1 %then %do;

data pred1mshortneg;
set outesta1(keep=ind paraname _name_ coef);
run;
data pred1mlongneg;
set outesta2(keep=ind paraname _name_ coef);
run;

%end;

%else %do;

data pred1mshortneg;
merge pred1mshortneg outesta1(rename=(coef=coef&i) keep=paraname _name_ coef);
by paraname _name_;
run;

data pred1mlongneg;
merge pred1mlongneg outesta2(rename=(coef=coef&i) keep=paraname _name_ coef);
by paraname _name_;
run;

%end;

%end;

proc sort data=pred1mshortpos; by ind; run;
proc sort data=pred1mlongpos; by ind; run;
proc sort data=pred1mshortneg; by ind; run;
proc sort data=pred1mlongneg; by ind; run;

%mend;



%asymmetricvixbeta_ts(dvix,mktadjret);

data storage.predadjmktvix;
set pred1mlongpos;
run;


%asymmetricvixbeta_ts(dvix,ret);

data storage.predvix;
set pred1mlongpos;
run;



%asymmetricvixbeta_ts(mistake,mktadjret);


data storage.predadjmktphysic;
set pred1mlongpos;
run;


%asymmetricvixbeta_ts(mistake,vixportmds1);

data storage.predphysic;
set pred1mlongpos;
run;






proc sql;
create table vixmonthly 
as select a.*, b.mktrf as futmktrf
from vixmonthly a left join ff.factors_monthly b 
on intck('month',a.monthend,b.date)=1;
quit;

data vixmonthly;
set vixmonthly;
if dvix<0 then dvixn=dvix; else dvixn=0;
run;

proc model data=vixmonthly;
   instruments mistake mistaken;
   futmktrf=b0+b1*mistake+b2*mistaken;
   fit futmktrf/  gmm kernel=(bart,13,0) vardef=n;
   ods output ParameterEstimates=estimates;
run; 

proc model data=vixmonthly(where=(monthend<'1dec2022'd));
   instruments dvix dvixn;
   futmktrf=b0+b1*dvix+b2*dvixn;
   fit futmktrf/  gmm kernel=(bart,13,0) vardef=n;
   ods output ParameterEstimates=estimates;
run; 



/*
%portrettable(vixbetaneg, vixbeta, storage.vixout, ng=5, keepportret=1, portretname=vixportm, 
begindate='1Jan1986'd,enddate='30nov2022'd, datafilter=filterprc>5 and meone>me_p20 and pnum>=5 and nnum>=5  ,  
betalist=vixbeta  mktbeta , longterm=6, charnw=1, doublesort=1, dsvar=vixbetapos, nds=5 );

proc sql;
create table tmp
as select a.*, b.dvix, b.mktrf as lagmktrf, b.dmktvol, b.mistake, b.mistaken
from storage.vixportmds1 a left join vixmonthly b 
on a.rankdate=b.monthend;
quit;

data dvixpredretneg; 
set tmp; 
where rankdate>'1jan1986'd;
if dvix<0 then dvixn=dvix; else dvixn=0;
if dmktvol<0 then dmktvoln=dmktvol; else dmktvoln=0;
format rankdate yymmdd10.;
run;

proc sort data=dvixpredretneg; by port rankdate; run;
*/




/*
%if &i<6 %then %do;
data dvixpredret1;
set dvixpredretneg;
where port="port&i";
run;
%end;
%else %do;
data dvixpredret1;
set dvixpredretneg;
where port="port5_1";
run;
%end;

%regression(dvixpredret1, exret, &dvixname lagmktrf  , outname=outesta1, star=1, nwqs=1);

%regression(dvixpredret1, exret, &dvixname &dvixname.n lagmktrf, outname=outesta2, star=1, nwqs=1);

proc sort data=outesta1; by paraname _name_; run;
proc sort data=outesta2; by paraname _name_; run;


%if &i=&istart %then %do;

data pred1mshortneg;
set outesta1(keep=ind paraname _name_ coef);
run;
data pred1mlongneg;
set outesta2(keep=ind paraname _name_ coef);
run;

%end;

%else %do;

data pred1mshortneg;
merge pred1mshortneg outesta1(rename=(coef=coef&i) keep=paraname _name_ coef);
by paraname _name_;
run;

data pred1mlongneg;
merge pred1mlongneg outesta2(rename=(coef=coef&i) keep=paraname _name_ coef);
by paraname _name_;
run;

%end;
*/