%macro asymmetricvixbeta_ts(dvixname,retname,mainsortv, dsortv, suffix, controls=lagmktrf, nwlag=13, qs=0, usevixshock=0, startyear=1986, endyear=2022,vixbetadata=vixbeta, testmarket=0, istart=1, dsind=1, portdata=vixportmds1, filters=filterprc>5 and meone>me_p20, jointreg=0, daterange=rankdate>'1jan1986'd, decemberind=0, yearselect=not in (3000), mktsuffix= );

ods exclude all;
ods noresults;

%if &decemberind=0 %then %let startdate=1jan&startyear; %else %let startdate=31dec&startyear;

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

proc sort data=vix; by monthend; run;

proc means data=vix(where=(futdate^=mdate)) noprint; by monthend mdate; 
var dvix mktrf; output out=vixmonthly sum(dvix)=dvix; run;


%if &usevixshock=1 %then %do;
/*
proc sql;
create table vixmonthly 
as select a.*, b.dvix as dvix2
from vixmonthly a left join storage.vixshocks b 
on a.monthend=b.date;
quit;

data vixmonthly; 
set vixmonthly; 
if monthend>'1dec2000'd then dvix=dvix2;
run;*/

proc sql;
create table vixmonthly 
as select a.*, b.vixres as dvix
from vixmonthly(drop=dvix) a left join storage.vixres b 
on a.monthend=b.date;
quit;

%end;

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
    %let _EFIERR_ = 0;
    infile '/home/ou/wangt657/Underreaction to volatility/Data/LM_data.csv' 
           delimiter = ',' MISSOVER DSD lrecl=32767 firstobs=2;
    
    informat year best32.;
    informat month best32.;
    informat Erv_ma best32.;  
    informat E_rv best32.;
    informat Ervol best32.;
    informat Ervol_ma best32.;
    informat vix best32.;
    informat fret best32.;
    informat fvixfut best32.;
    informat fstraddle best32.;
    informat fvswap best32.;
    informat fvswapTJ best32.;
    
    
    format year best12.;
    format month best12.;
    format Erv_ma best12.;  
    format E_rv best12.; 
    format Ervol best12.;
    format Ervol_ma best12.;
    format vix best12.;
    format fret best12.;
    format fvixfut best12.;
    format fstraddle best12.;
    format fvswap best12.;
    format fvswapTJ best12.;

    
    input
        year
        month
        Erv_ma  
        E_rv 
        Ervol
        Ervol_ma
        vix
        fret
        fvixfut
        fstraddle
        fvswap
        fvswapTJ
       ;
        
    if _ERROR_ then call symputx('_EFIERR_',1);  
   monthend=intnx('month',mdy(month,1,year),0,'E');
   format monthend yymmdd10.;
run;

proc sort data=mldata; by monthend; run;

data mldata;
set mldata;
if e_rv<erv_ma then surprisen=e_rv-erv_ma; else surprisen=0;
if ervol<ervol_ma then surprisevn=ervol-ervol_ma; else surprisevn=0;
surprise= e_rv-erv_ma;
surprisev=ervol-ervol_ma;
derv=e_rv-lag(e_rv);
dervol=ervol-lag(ervol);
if derv<0 then dervn=derv; else dervn=0;
if dervol<0 then dervoln=dervol; else dervoln=0;
run;


proc sql;
create table vixmonthly
as select a.*, b.surprise as surprise, b.surprisen as surprisen, 
b.surprisev as surprisev, b.surprisen as surprisevn,
b.e_rv, b.erv_ma, b.ervol, b.ervol_ma, 
b.derv as derv, b.dervn as dervn, dervol as dervol, dervoln as dervoln,
 fvixfut as fvixfut, fstraddle as fstraddle, fvswap as fvswap, fvswapTJ as fvswapTJ
from vixmonthly a left join mldata(where=(monthend>'1may1992'd)) b 
on a.monthend=b.monthend;
quit;


proc sql;
create table vixmonthly 
as select a.*, b.mktrf as futmktrf
from vixmonthly a left join ff.factors_monthly(where=(date>'1jan1985'd)) b 
on intck('month',a.monthend,b.date)=1;
quit;


data vixmonthly;
set vixmonthly;
if dvix<0 then dvixn=dvix; else dvixn=0;
run;

proc sql;
create table vixmonthly
as select a.*, b.evrp
from vixmonthly a left join storage.vrp b 
on a.monthend=b.monthend;
quit;

proc sql;
create table vixmonthly
as select a.*, b.*
from vixmonthly a left join storage.gwpredictors(where=(monthend>'1jan1986'd)) b 
on a.monthend=b.monthend;
quit;

proc sql;
create table vixmonthly
as select a.*, b.vp_good, b.vp_bad
from vixmonthly a left join storage.goodbadvrp(where=(monthend>'1jan1986'd)) b 
on a.monthend=b.monthend;
quit;



proc sort data=vixmonthly; by monthend; run;

data vixmonthlylm(where=(year(monthend) &yearselect)); set vixmonthly; 
where not missing(surprise) and "1jan&startyear"d<=monthend<="31Dec&endyear"d ; 
dvix=dvix/100/sqrt(12); 
dvixn=dvixn/100/sqrt(12);
rankdate=intnx('month',monthend,-1,'E');
run;

data vixmonthlyfull(where=(year(monthend) &yearselect)); set vixmonthly; 
where "1jan&startyear"d<=monthend<="31Dec&endyear"d ; 
dvix=dvix/100/sqrt(12); 
dvixn=dvixn/100/sqrt(12);
rankdate=intnx('month',monthend,-1,'E');
run;

%if &testmarket=1 %then %do;

%regression(vixmonthlylm, futmktrf, surprise surprisen, outname=mktlmest, star=1, nw=&nwlag);

%regression(vixmonthlyfull, futmktrf, dvix dvixn, outname=mktvixest, star=1, nw=&nwlag);

%regression(vixmonthlylm, futmktrf, dervol dervoln, outname=mktdervolest, star=1, nw=&nwlag);


%regression(vixmonthlylm, fvixfut, surprisev surprisevn, outname=vixfutest, star=1, nw=&nwlag);

%regression(vixmonthlylm, fstraddle, surprise surprisen, outname=stradest, star=1, nw=&nwlag);

%regression(vixmonthlylm, fvswap, surprise surprisen, outname=fvswapest, star=1, nw=&nwlag);

%regression(vixmonthlylm, fvswapTJ, surprise surprisen, outname=fvswaptjest, star=1, nw=&nwlag);


%regression(vixmonthlylm, futmktrf, surprise, outname=mktlmest2, star=1, nw=&nwlag);

%regression(vixmonthlylm, futmktrf, dvix, outname=mktvixest2, star=1, nw=&nwlag);

%regression(vixmonthlylm, futmktrf, dervol, outname=mktdervolest2, star=1, nw=&nwlag);

%regression(vixmonthlylm, fvixfut, surprisev, outname=vixfutest2, star=1, nw=&nwlag);

%regression(vixmonthlylm, fstraddle, surprise, outname=stradest2, star=1, nw=&nwlag);

%regression(vixmonthlylm, fvswap, surprise, outname=fvswapest2, star=1, nw=&nwlag);

%regression(vixmonthlylm, fvswapTJ, surprise, outname=fvswaptjest2, star=1, nw=&nwlag);


%regression(vixmonthlylm, futmktrf, e_rv erv_ma, outname=mktlmest3, star=1, nw=&nwlag);

%regression(vixmonthlylm, futmktrf, dvix, outname=mktvixest3, star=1, nw=&nwlag);

%regression(vixmonthlylm, fvixfut, ervol ervol_ma, outname=vixfutest3, star=1, nw=&nwlag);

%regression(vixmonthlylm, fstraddle, e_rv erv_ma, outname=stradest3, star=1, nw=&nwlag);

%regression(vixmonthlylm, fvswap, e_rv erv_ma, outname=fvswapest3, star=1, nw=&nwlag);

%regression(vixmonthlylm, fvswapTJ, e_rv erv_ma, outname=fvswaptjest3, star=1, nw=&nwlag);



data storage.mktpredasym&mktsuffix;
merge mktlmest(keep=paraname _name_ coef) 
vixfutest(keep=coef rename=(coef=coefvixfut))
stradest(keep=coef rename=(coef=coefstrad))
fvswapest(keep=coef rename=(coef=coefswap))
fvswaptjest(keep=coef rename=(coef=coefswaptj))
mktvixest(keep=coef rename=(coef=coefdvix))
mktdervolest(keep=coef rename=(coef=coefdervol));
run;


data storage.mktpredsym&mktsuffix;
merge mktlmest2(keep=paraname _name_ coef) 
vixfutest2(keep=coef rename=(coef=coefvixfut))
stradest2(keep=coef rename=(coef=coefstrad))
fvswapest2(keep=coef rename=(coef=coefswap))
fvswaptjest2(keep=coef rename=(coef=coefswaptj))
mktvixest2(keep=coef rename=(coef=coefdvix))
mktdervolest2(keep=coef rename=(coef=coefdervol));
;
run;


data storage.mktpredsymlm;
merge mktlmest3(keep=paraname _name_ coef) 
vixfutest3(keep=coef rename=(coef=coefvixfut))
stradest3(keep=coef rename=(coef=coefstrad))
fvswapest3(keep=coef rename=(coef=coefswap))
fvswaptjest3(keep=coef rename=(coef=coefswaptj));
run;

%end;


%portrettable(&mainsortv, &vixbetadata, storage.vixout, ng=5, keepportret=1, portretname=vixportm, 
begindate="&startdate"d,enddate="30nov&endyear"d, datafilter=&filters  ,  
betalist=vixbeta  mktbeta , longterm=6, charnw=1, doublesort=&dsind, dsvar=&dsortv, nds=5, retname=&retname );

proc sql;
create table tmp
as select a.*, b.dvix, b.mktrf*100 as lagmktrf,  b.surprisev*100 as surprisev, b.surprisevn*100 as surprisevn,
  b.dvixn, b.surprise*1000 as surprise, b.surprisen*1000 as surprisen,
b.derv*1000 as derv, b.dervn*1000 as dervn, dervol*100*sqrt(12) as dervol, dervoln*100*sqrt(12) as dervoln, b.evrp,
tchi, shtint, tby, lty, tms, pce, crdstd, i_k, accrul, gpce, eqis, vp_good, vp_bad
from storage.&portdata a left join vixmonthly b 
on intck('month',a.rankdate,b.monthend)=0;
quit;

data dvixpredret; 
set tmp; 
where &daterange;
format rankdate yymmdd10.;
run;

proc sort data=dvixpredret; by port rankdate; run;



%do i=&istart %to 6;

%if &i<6 %then %do;
data dvixpredret1;
set dvixpredret;
where port="port&i";
run;
%end;
%else %do;
data dvixpredret1;
set dvixpredret;
where port="port5_1";
run;

%end;


%regression(dvixpredret1, exret, &dvixname &controls, outname=outesta1, star=1, nw=&nwlag, nwqs=&qs);

%regression(dvixpredret1, exret, &dvixname &dvixname.n  &controls, outname=outesta2, star=1, nw=&nwlag, nwqs=&qs);


proc sort data=outesta1; by paraname _name_; run;
proc sort data=outesta2; by paraname _name_; run;


%if &i=&istart %then %do;

data pred1mshort;
set outesta1(keep=ind paraname _name_ coef);
run;
data pred1mlong;
set outesta2(keep=ind paraname _name_ coef);
run;

%end;

%else %do;

data pred1mshort;
merge pred1mshort outesta1(rename=(coef=coef&i) keep=paraname _name_ coef);
by paraname _name_;
run;

data pred1mlong;
merge pred1mlong outesta2(rename=(coef=coef&i) keep=paraname _name_ coef);
by paraname _name_;
run;

%end;

%if &jointreg=1 %then %do;

  /* Run regression and output results to outesta3 */
  %regression(dvixpredret1, exret, dervol dervoln dvix dvixn lagmktrf , outname=outesta3, star=1, nw=13);

  /* Sort outesta3 by paraname and _name_ */
  proc sort data=outesta3; by paraname _name_; run;

  /* If this is the first iteration, create pred1mjoint&suffix dataset */
  %if &i=&istart %then %do;
    data pred1mjoint&suffix;
      set outesta3(keep=ind paraname _name_ coef);
    run;
  %end;

  /* Otherwise, merge outesta3 with pred1mjoint&suffix */
  %else %do;
    data pred1mjoint&suffix;
      merge pred1mjoint&suffix outesta3(rename=(coef=coef&i) keep=paraname _name_ coef);
      by paraname _name_;
    run;
  %end;

  /* Sort pred1mjoint&suffix by ind */
  proc sort data=pred1mjoint&suffix; by ind; run;

%end;


%end;

proc sort data=pred1mshort; by ind; run;
proc sort data=pred1mlong; by ind; run;

data pred1mshort&suffix;
set pred1mshort;
run;
data pred1mlong&suffix;
set pred1mlong;
run;

ods exclude none;
ods results;

%mend;


