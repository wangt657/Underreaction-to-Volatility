%macro asymmetricvixbeta_ts(dvixname);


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


%portrettable(vixbetapos, vixbeta, storage.vixout, ng=5, keepportret=1, portretname=vixportm, 
begindate='1Jan1986'd,enddate='30nov2022'd, datafilter=filterprc>5 and meone>me_p20 and pnum>=5 and nnum>=5  ,  
betalist=vixbeta  mktbeta , longterm=6, charnw=1, doublesort=1, dsvar=vixbetaneg, nds=5 );

proc sql;
create table tmp
as select a.*, b.dvix, b.mktrf as lagmktrf, b.dmktvol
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

proc export data=dvixpredretpos(keep=rankdate port exret lagmktrf dvix dvixn)
outfile="&workpath/tables/update2024/posporttsout.csv" dbms=csv replace; run;


%portrettable(vixbetaneg, vixbeta, storage.vixout, ng=5, keepportret=1, portretname=vixportm, 
begindate='1Jan1986'd,enddate='30nov2022'd, datafilter=filterprc>5 and meone>me_p20 and pnum>=5 and nnum>=5  ,  
betalist=vixbeta  mktbeta , longterm=6, charnw=1, doublesort=1, dsvar=vixbetapos, nds=5 );

proc sql;
create table tmp
as select a.*, b.dvix, b.mktrf as lagmktrf, b.dmktvol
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

proc export data=dvixpredretneg(keep=rankdate port exret lagmktrf dvix dvixn)
outfile="&workpath/tables/update2024/negporttsout.csv" dbms=csv replace; run;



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