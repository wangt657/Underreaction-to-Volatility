libname storage '/scratch/ou/wangtong';

%global workpath;
%let workpath=/home/ou/wangt657/Underreaction to volatility;


%include "&workpath/macros/portrettable.sas";
%include "&workpath/macros/portreturn.sas";
%include "&workpath/macros/portchar.sas";
%include "&workpath/macros/postform_portbeta.sas";
%include "&workpath/macros/vixportsubperiod.sas";
%include "&workpath/macros/vixbetadnport.sas";


data tmp; 
set storage.vixbeta;
keep permno rankdate year filterprc meone me_p20;
if month(rankdate)<=6 then year=year(rankdate)-2; else year=year(rankdate)-1;
run;

proc sql;
create table tmp
as select a.*, b.be, b.gvkey, b.fyear, b.rd, b.xrd, b.at, b.lagat, b.beme, b.gp,  b.inv, b.acc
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
create table patentfirm
as select distinct year(grantdate) as year, permno, count(distinct patnum) as npatent
from storage.allpatents
group by year, permno;
quit;

proc sql;
create table patentcite
as select distinct year(grantdate) as year, permno, sum(ncite) as ncite, sum(ncitenoself) as ncitenoself
from storage.patent_citation_all
group by year, permno;
quit;



proc sql;
create table tmp 
as select a.*, b.npatent 
from tmp a left join patentfirm b 
on a.permno=b.permno
and a.fyear=b.year;
quit;

proc sql;
create table tmp 
as select a.*, b.ncite, b.ncitenoself
from tmp a left join patentcite b 
on a.permno=b.permno
and a.fyear=b.year;
quit;

proc sql;
create table tmp2 
as select distinct a.*, sum(b.npatent)/3 as npatentmv
from (select distinct permno, year from tmp) a left join patentfirm b 
on a.permno=b.permno
and a.year-2<=b.year<=a.year
group by a.permno, a.year;
quit;
proc sql;
create table tmp2 
as select distinct a.*, sum(b.ncite)/3 as ncitemv, sum(b.ncitenoself)/3 as ncitenoselfmv
from tmp2 a left join patentcite b 
on a.permno=b.permno
and a.year-2<=b.year<=a.year
group by a.permno, a.year;
quit;

proc sql;
create table patentrddata
as select a.*, b.npatentmv, b.npatent/a.at as npatentnorm, b.npatentmv/a.at as npatentmvnorm,
 b.ncitemv, b.ncitemv/a.at as ncitemvnorm,
b.ncitenoselfmv, b.ncitenoselfmv/a.at as ncitenoselfmvnorm, b.ncite/a.at as ncitenorm
from tmp a left join tmp2 b 
on a.permno=b.permno
and a.year=b.year;
quit;


%let optvar=rdmv;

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
as select a.*, b.gvkey, b.rdrank, b.rd, b.npatentmv, b.rdmv, b.npatentmvnorm, b.ncitemv, b.ncitemvnorm,
b.ncitenoselfmv, b.ncitenoselfmvnorm
from storage.vixbeta a left join vixbeta3 b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;


%portrettable(vixbeta, vixbeta3, storage.vixout, ng=5, keepportret=1, portretname=vixportm, 
begindate='1Jan1986'd,enddate='31Dec2022'd, datafilter=filterprc>5 and meone>me_p20 and rdrank=1,  
betalist=vixbeta  mktbeta,longterm=6, charnw=1);



proc sort data=storage.vixbeta3; by rdrank; run;

proc means data=storage.vixbeta3(where=(rankdate<='31dec2022'd and filterprc>5 and meone>me_p20)); 
by rdrank; var npatentmvnorm npatentmv rdmv meone; run;



options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;

%let START=01JAN1986;  
%let END  =31DEC2022;
%let sfilter = (exchcd in (1 2 3) and shrcd in (10,11));
%let msfvars = permno date   ret;
%let msevars = exchcd shrcd ;

%crspmerge(s=m,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

data crsp_m; set crsp_m; lagmonth=intnx('month',date,-1,'E'); run;

proc sql;
create table storage.vixbeta3
as select distinct a.*, b.ret
from storage.vixbeta3 a left join crsp_m b 
on a.permno=b.permno
and a.rankdate=b.lagmonth;
quit;


data vixbeta3;
set storage.vixbeta3(where=(meone>me_p20 and 
filterprc>5 and not missing(meone)));
if missing(npatentmvnorm) then npatentmvnorm=0;
if missing(ncitemvnorm) then ncitemvnorm=0;
if missing(ncitenoselfmvnorm) then ncitenoselfmvnorm=0;
if missing(rd) then rd=0;
me=meone;
run;


%include "&workpath/macros/portfolio_indepsorts.sas";


data ffmommonthly;
set ff.factors_monthly;
keep  mktrf smb umd hml rf monthend;
where date>'1jan1986'd;
monthend=intnx('month',dateff,-1,'E');
run;

proc sql;
create table ffmommonthly 
as select a.*, b.rmw, b.cma
from ffmommonthly a left join storage.ff5f b 
on a.monthend=b.monthend;
quit;


%portfolio_indepsorts(vixbeta3, ret, 100, 5, rankdate, storage.vixbetayret, 
npatentmvnorm, vixbeta, 3, '1jan1986'd, '31dec2022'd, 1, alpha,
factordata=ffmommonthly, factordate=monthend, layout=h,
factorlist=mktrf smb umd hml, nf=4, presortlevel=single,  nmin=10, specialgroup=1, specialfilter=npatentmvnorm<=0);


%portfolio_indepsorts(vixbeta3, ret, 100, 5, rankdate, storage.vixbetayret, 
ncitemvnorm, vixbeta, 3, '1jan1986'd, '31dec2022'd, 1, alpha,
factordata=ffmommonthly, factordate=monthend, layout=h,
factorlist=mktrf smb umd hml, nf=4, presortlevel=single,  nmin=10, specialgroup=1, specialfilter=ncitemvnorm<=0);


