%macro realoptionports(filters);

data tmp; 
set storage.vixbetaallstk;
keep permno rankdate year;
if month(rankdate)<=6 then year=year(rankdate)-2; else year=year(rankdate)-1;
run;

proc sql;
create table tmp
as select a.*, b.be, b.gvkey, b.fyear, b.rd, b.xrd, b.at, b.lagat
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
create table tmp 
as select a.*, b.npatent 
from tmp a left join patentfirm b 
on a.permno=b.permno
and a.fyear=b.year;
quit;

proc sql;
create table tmp 
as select a.*, b.ncite, b.ncitenoself
from tmp a left join storage.patentcite b 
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
from tmp2 a left join storage.patentcite b 
on a.permno=b.permno
and a.year-2<=b.year<=a.year
group by a.permno, a.year;
quit;

proc sql;
create table patentrddata
as select a.*, b.npatentmv, a.npatent/a.at as npatentnorm, b.npatentmv/a.at as npatentmvnorm,
 b.ncitemv, b.ncitemv/a.at as ncitemvnorm,
b.ncitenoselfmv, b.ncitenoselfmv/a.at as ncitenoselfmvnorm, a.ncite/a.at as ncitenorm
from tmp a left join tmp2 b 
on a.permno=b.permno
and a.year=b.year;
quit;

proc sql;
create table storage.vixdatard
as select a.*, b.be, b.npatentnorm, b.npatentmvnorm, b.rd, b.xrd, b.lagat, b.rdmv, b.ncitemvnorm, ncitenorm
from storage.vixbetaallstk a left join patentrddata b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;


options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;

%let START=01JAN1986;  
%let END  =31DEC2022;
%let sfilter = (exchcd in (1 2 3) );
%let msfvars = permno date   ret;
%let msevars = exchcd shrcd ;

%crspmerge(s=m,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);


data crsp_m; set crsp_m;
if missing(dlret) and (dlstcd=500 or (520<=dlstcd<=584)) then dlret=-0.3;
if ret<-1 then ret=.;

lagmonth=intnx('month',date,-1,'E');
run;

proc sql;
create table storage.vixdatard
as select distinct a.*, b.ret
from storage.vixdatard a left join crsp_m b 
on a.permno=b.permno
and a.rankdate=b.lagmonth;
quit;


data vixbeta3;
set storage.vixdatard;
if missing(npatentmvnorm) then npatentmvnorm=0;
if missing(ncitemvnorm) then ncitemvnorm=0;
if missing(ncitenoselfmvnorm) then ncitenoselfmvnorm=0;
if missing(npatentnorm) then npatentnorm=0;
if missing(ncitenorm) then ncitenorm=0;
if missing(rd) then rd=0;
me=meone;
run;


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

/*
%portfolio_indepsorts(vixbeta3, ret, 100, 5, rankdate, storage.patports1, 
npatentnorm, &sortvar, 3, '1jan1986'd, '30Nov2000'd, 1, alpha,
factordata=ffmommonthly, factordate=monthend, layout=h, filters=&filters,
factorlist=mktrf smb umd hml rmw cma, nf=6, presortlevel=single,  nmin=10, specialgroup=1, specialfilter=npatentnorm<=0);

%portfolio_indepsorts(vixbeta3, ret, 100, 5, rankdate, storage.patports2, 
npatentnorm, &sortvar, 3, '31dec2000'd, '30nov2022'd, 1, alpha,
factordata=ffmommonthly, factordate=monthend, layout=h, filters=&filters,
factorlist=mktrf smb umd hml rmw cma, nf=6, presortlevel=single,  nmin=10, specialgroup=1, specialfilter=npatentnorm<=0);


%portfolio_indepsorts(vixbeta3, ret, 100, 5, rankdate, storage.patcitports1, 
ncitenorm, &sortvar, 3, '1jan1986'd, '30Nov2000'd, 1, alpha,
factordata=ffmommonthly, factordate=monthend, layout=h, filters=&filters,
factorlist=mktrf smb umd hml  rmw cma, nf=6, presortlevel=single,  nmin=10, specialgroup=1, specialfilter=ncitenorm<=0);

%portfolio_indepsorts(vixbeta3, ret, 100, 5, rankdate, storage.patcitports2, 
ncitenorm, &sortvar, 3, '31dec2000'd, '30nov2022'd, 1, alpha,
factordata=ffmommonthly, factordate=monthend, layout=h, filters=&filters,
factorlist=mktrf smb umd hml  rmw cma, nf=6, presortlevel=single,  nmin=10, specialgroup=1, specialfilter=ncitenorm<=0);
*/
/*
%portfolio_indepsorts(vixbeta3, ret, 100, 5, rankdate, storage.rdposports1, 
rd, vixbetapos, 3, '1jan1986'd, '30Nov2000'd, 1, alpha,
factordata=ffmommonthly, factordate=monthend, layout=h, filters=&filters,
factorlist=mktrf smb umd hml  rmw cma, nf=6, presortlevel=single,  nmin=10, specialgroup=1, specialfilter=rd<=0);

%portfolio_indepsorts(vixbeta3, ret, 100, 5, rankdate, storage.rdposports2, 
rd, vixbetapos, 3, '31dec2000'd, '30nov2022'd, 1, alpha,
factordata=ffmommonthly, factordate=monthend, layout=h, filters=&filters,
factorlist=mktrf smb umd hml  rmw cma, nf=6, presortlevel=single,  nmin=10, specialgroup=1, specialfilter=rd<=0);


%portfolio_indepsorts(vixbeta3, ret, 100, 5, rankdate, storage.rdports1, 
rd, vixbeta, 3, '1jan1986'd, '30Nov2000'd, 1, alpha,
factordata=ffmommonthly, factordate=monthend, layout=h, filters=&filters,
factorlist=mktrf smb umd hml  rmw cma, nf=6, presortlevel=single,  nmin=10, specialgroup=1, specialfilter=rd<=0);

%portfolio_indepsorts(vixbeta3, ret, 100, 5, rankdate, storage.rdports2, 
rd, vixbeta, 3, '31dec2000'd, '30nov2022'd, 1, alpha,
factordata=ffmommonthly, factordate=monthend, layout=h, filters=&filters,
factorlist=mktrf smb umd hml  rmw cma, nf=6, presortlevel=single,  nmin=10, specialgroup=1, specialfilter=rd<=0);




%portfolio_indepsorts(vixbeta3, ret, 100, 5, rankdate, storage.patposports1, 
npatentnorm, vixbetapos, 3, '1jan1986'd, '30Nov2000'd, 1, alpha,
factordata=ffmommonthly, factordate=monthend, layout=h, filters=&filters,
factorlist=mktrf smb umd hml  rmw cma, nf=6, presortlevel=single,  nmin=10, specialgroup=1, specialfilter=npatentnorm<=0);

%portfolio_indepsorts(vixbeta3, ret, 100, 5, rankdate, storage.patposports2, 
npatentnorm, vixbetapos, 3, '31dec2000'd, '30nov2022'd, 1, alpha,
factordata=ffmommonthly, factordate=monthend, layout=h, filters=&filters,
factorlist=mktrf smb umd hml  rmw cma, nf=6, presortlevel=single,  nmin=10, specialgroup=1, specialfilter=npatentnorm<=0);


%portfolio_indepsorts(vixbeta3, ret, 100, 5, rankdate, storage.patports1, 
npatentnorm, vixbeta, 3, '1jan1986'd, '30Nov2000'd, 1, alpha,
factordata=ffmommonthly, factordate=monthend, layout=h, filters=&filters,
factorlist=mktrf smb umd hml  rmw cma, nf=6, presortlevel=single,  nmin=10, specialgroup=1, specialfilter=npatentnorm<=0);

%portfolio_indepsorts(vixbeta3, ret, 100, 5, rankdate, storage.patports2, 
npatentnorm, vixbeta, 3, '31dec2000'd, '30nov2022'd, 1, alpha,
factordata=ffmommonthly, factordate=monthend, layout=h, filters=&filters,
factorlist=mktrf smb umd hml  rmw cma, nf=6, presortlevel=single,  nmin=10, specialgroup=1, specialfilter=npatentnorm<=0);
*/

%mend;
