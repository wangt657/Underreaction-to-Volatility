libname storage '/scratch/ou/wangtong';

proc import out=patent datafile = "/scratch/ou/wangtong/cw_patent_compustat_adhps.dta" replace;
run;

proc import out=patent_new datafile = "/home/ou/wangt657/Underreaction to volatility/Data/patent_counts.csv" replace;
run;

proc sort data=patent; by gyear; run;


proc sql;
create table patentfirm
as select distinct a.gvkey, a.fyear, b.corpasg, b.usinv, count(distinct b.patnum) as npatent
from storage.annualfundamentals a left join allpatents b 
on a.gvkey=b.gvkey
and a.fyear=b.gyear
group by a.gvkey, a.fyear;
quit;


data patentfirm; set patentfirm;  
gvkeynum=input(gvkey, 6.); run;


proc sql;
create table patentfirm
as select a.*, b.count as npatent2
from patentfirm a left join patent_new(where=(year>2013)) b 
on a.gvkeynum=b.gvkey
and a.fyear=b.year;
quit;

data patentfirm; set patentfirm; if fyear>2013 then npatent=npatent2; run;

data patentfirm; set patentfirm; if missing(npatent) then npatent=0; run;

/*
data patentfirm2; set patentfirm2; if missing(count) then count=0; run;
proc corr data=patentfirm2(where=(npatent>0 and corpasg=1 and usinv=1)); var npatent count; run;
proc means data=patentfirm2(where=(npatent>0 and corpasg=1 and usinv=1)); var npatent count; run;
*/

data tmp; 
set storage.vixbeta;
keep permno rankdate year filterprc meone me_p20;
if month(rankdate)<=6 then year=year(rankdate)-2; else year=year(rankdate)-1;
run;

proc sql;
create table tmp
as select a.*, b.gvkey, b.fyear, b.rd, b.xrd, b.at, b.lagat, b.beme, b.gp,  b.inv, b.acc
from tmp a left join storage.annualfundamentals b 
on a.permno=b.permno
and a.year=b.fyear;
quit;

data tmp; set tmp; 
if missing(rd) then rd2=0; else rd2=rd;
run;

data tmp2; set storage.annualfundamentals; 
if missing(rd) then rd2=0; else rd2=rd;
keep permno fyear rd2; 
run;

proc sql;
create table tmp 
as select distinct a.*, mean(b.rd2) as rdmv
from tmp a left join tmp2 b 
on a.permno=b.permno
and a.year-2<=b.fyear<=a.year
group by a.permno, a.year;
quit;


proc sql;
create table tmp 
as select a.*, b.npatent 
from tmp a left join patentfirm b 
on a.gvkey=b.gvkey
and a.fyear=b.fyear;
quit;

proc sql;
create table tmp2 
as select distinct a.*, sum(b.npatent)/3 as npatentmv
from (select distinct gvkey, year from tmp) a left join patentfirm b 
on a.gvkey=b.gvkey
and a.year-2<=b.fyear<=a.year
group by a.gvkey, a.year;
quit;

proc sql;
create table patentrddata
as select a.*, b.npatentmv, b.npatentmv/a.at as npatentmvnorm
from tmp a left join tmp2 b 
on a.gvkey=b.gvkey
and a.year=b.year;
quit;


%let optvar=npatentmvnorm;

data vixbeta2posrd;
set  patentrddata;
where not missing(&optvar) and &optvar>0 and filterprc>5 and meone>me_p20;
run;

proc sort data=vixbeta2posrd; by rankdate ;run;
proc rank data=vixbeta2posrd groups=2 out=vixbeta2posrd;
by rankdate; 
var &optvar;
ranks rdrank;
run;

data vixbeta2posrd;
set vixbeta2posrd;
rdrank=rdrank+1;
run;

data vixbeta2nord;
set patentrddata;
where (missing(&optvar) or (not missing(&optvar) and &optvar=0)) and  filterprc>5 and meone>me_p20;
rdrank=0;
run;

data vixbeta3(where=(not missing(gvkey)));
set vixbeta2nord
vixbeta2posrd;
*if missing(npatent) then npatent2=0; 
*else npatent2=npatent;
run;

proc sql;
create table storage.vixbeta3(where=(not missing(gvkey)))
as select a.*, b.gvkey, b.rdrank, b.rd, b.npatentmv, b.rdmv, b.npatentmvnorm
from storage.vixbeta a left join vixbeta3 b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;

%portrettable(vixbeta, vixbeta3, storage.vixout, ng=5, keepportret=1, portretname=vixportm, 
begindate='1Jan1986'd,enddate='31Dec2022'd, datafilter=filterprc>5 and meone>me_p20 and rdrank=2,  
betalist=vixbeta  mktbeta,longterm=6, charnw=1);


data tmp;
set storage.vixbeta3; 
where rankdate<='31dec2022'd and filterprc>5 and meone>me_p20 and rdrank=0 and npatentmv=0;
run;


data tmp;
set storage.vixbeta3; 
where rankdate<='31dec2012'd and filterprc>5 and meone>me_p20 and rdrank>0 and npatent2<5;
run;



proc sort data=storage.vixbeta3; by rdrank; run;

proc means data=storage.vixbeta3(where=(rankdate<='31dec2022'd and filterprc>5 and meone>me_p20 )); 
by rdrank; var npatentmvnorm rdmv; run;



/*
data tmp;
set tmp;
numeric_gvkey = input(gvkey, 6.);
run;

proc sql;
create table tmp 
as select a.*, b.avg_PMM
from tmp a left join storage.mi b 
on a.numeric_gvkey=b.gvkey
and a.fyear=b.fyear;
quit;

proc sql;
create table tmp2
as select a.*,b.avg_PMM
from annualfun a left join storage.mi b 
on a.numeric_gvkey=b.gvkey
and a.fyear=b.fyear;
quit;


data tmp3; set tmp; where  missing(xrd); run;
data tmp3; set tmp; where  missing(rdmi); run;
data tmp3; set tmp; where not missing(avg_PMM) and missing(xrd); run;
*/

proc sql;
create table storage.vixbetard
as select a.*, b.rd, b.rdmi, b.at, b.beme, b.gp,  b.inv, b.acc
from storage.vixbeta a left join tmp b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;

proc sort data=storage.vixbetard; by rankdate; run;
proc means data=storage.vixbetard(where=(missing(rdmi) and filterprc>5 and meone>me_p20)) noprint; by rankdate; var rd; output out=tmp1 mean=rd0; run;
proc means data=storage.vixbetard(where=(not missing(rdmi)  and filterprc>5 and meone>me_p20)) noprint; by rankdate; var rd; output out=tmp2 mean=rd1; run;
 
data tmp3;
merge tmp1 tmp2(rename=(_freq_=freq2));
by rankdate;
format rankdate yymmdd10.;
run;



proc sort data=storage.vixbetard; by rankdate ;run;
proc rank data=storage.vixbetard groups=3 out=storage.vixbetard;
by rankdate; 
var rdmi;
ranks rdrank;
run;


%portrettable(vixbeta, vixbetard, storage.vixout, ng=5, keepportret=1, portretname=vixportm, 
begindate='1Jan1986'd,enddate='31Dec2013'd, datafilter=filterprc>5 and meone>me_p20 and (not missing(rd) and (rd>0)),  
betalist=vixbeta  mktbeta ,longterm=6, charnw=1);

data tmp;
set storage.vixbetard;
where rdrank=2 and missing(rd);
run;


