%macro generatepatents(vixbetadata=vixbeta);

%local START END sfilter msfvars msevars;


data wrdspatents; 
set wrdsapps.uspatents_meta;
where ptype="utility";
run;

proc sql;
create table wrdspatents
as select a.*, b.gvkey
from wrdspatents a left join  wrdsapps.uspatents_gvkey_linking b
on a.patnum=b.patnum;
quit;

data wrdspatents;
set wrdspatents;
where not missing(gvkey);
keep gvkey patnum grantdate;
run;


proc import out=patent_adhps datafile = "/scratch/ou/wangtong/cw_patent_compustat_adhps.dta" replace;
run;

proc import out=patent_kpss datafile = "/scratch/ou/wangtong/KPSS_2022.csv" replace;
run;

proc import out=wrdspatents2020 datafile = "/scratch/ou/wangtong/wrdsextendafter2019.csv" replace;
run;

data wrdspatents2020;
set wrdspatents2020(rename=(gvkey=gvkey2));
patnum=put(patent_id,z8.);
gvkey=put(gvkey2,z6.);
grantdate=patent_date;
drop patent_date patent_id gvkey2;
run;

data wrdspatents;
set wrdspatents
wrdspatents2020;
run;

data patent_kpss;
set patent_kpss;
patnum = put(patent_num, z8.);
grantdate=mdy(int(mod(issue_date,10000)/100),mod(mod(issue_date,10000),100),int(issue_date/10000));
format grantdate yymmdd10.;
run;

proc sql;
create table wrdskey
as select distinct gvkey, intnx('month',grantdate,0,'E') format yymmdd10. as datadate
from wrdspatents;
quit;

proc sql;
  create table  wrdskey as
  select a.*, b.lpermno as permno, b.linkprim
  from  wrdskey as a inner join crsp.ccmxpf_linktable as b
  on a.gvkey=b.gvkey
  and substr(b.linktype,1,1)='L' and linkprim in ('P','C')
  and (intnx('month',intnx('year',a.datadate,0,'E'),6,'E') >= b.linkdt)
  and (b.linkenddt >= intnx('month',intnx('year',a.datadate,0,'E'),6,'E')
  or missing(b.linkenddt))
  order by a.datadate, permno, b.linkprim desc;
quit;

proc sql;
create table wrdspatents
as select a.*, b.permno
from wrdspatents a left join wrdskey b
on a.gvkey=b.gvkey
and intnx('month',a.grantdate,0,'E')=b.datadate;
run;

proc sql;
create table adhpskey
as select distinct gvkey, mdy(6, 30, gyear) format yymmdd10. as datadate
from  patent_adhps;
quit;

proc sql;
  create table adhpskey as
  select a.*, b.lpermno as permno, b.linkprim
  from adhpskey as a, crsp.ccmxpf_linktable as b
  where a.gvkey=b.gvkey
  and substr(b.linktype,1,1)='L' and linkprim in ('P','C')
  and (intnx('month',intnx('year',a.datadate,0,'E'),6,'E') >= b.linkdt)
  and (b.linkenddt >= intnx('month',intnx('year',a.datadate,0,'E'),6,'E')
  or missing(b.linkenddt))
  order by a.datadate, permno, b.linkprim desc;
quit;

proc sql;
create table patent_adhps
as select a.*, b.permno, a.patent as patnum, mdy(12,31,gyear) format yymmdd10. as grantdate
from patent_adhps a left join adhpskey b
on a.gvkey=b.gvkey
and a.gyear=year(b.datadate);
run;

data wrdspatents; set wrdspatents(rename=(patnum=patnumold)); length patnum $8; patnum=substr(patnumold,1,8); run;

data storage.allpatents;
set wrdspatents(keep=permno patnum grantdate where=(not missing(permno))) 
patent_adhps(keep=permno patnum grantdate where=(not missing(permno))) 
patent_kpss(keep=permno patnum  grantdate);
run;

proc sort data=storage.allpatents; by permno patnum grantdate; run;
proc sort data=storage.allpatents nodupkey; by permno patnum; run; 

proc import datafile="/scratch/ou/wangtong/g_us_patent_citation.tsv" out=patent_citation dbms=tab replace;

data patent_citation;
set patent_citation;
keep patent_id citation_patent_id  patnum patnum2 patnumcite2 patnumcite date_cite citation_date; 
 patnum = put(input( patent_id, best32.), z8.);
 patnumcite=put(input( citation_patent_id, best32.), z8.);

 patnum2= input( patent_id, best32.);
 patnumcite2=input( citation_patent_id, best32.);
 
 date_cite = input(citation_date, yymmdd10.);
 format date_cite yymmdd10.;
run;


data patent_citation(drop=patnum2 patnumcite2 patent_id citation_patent_id citation_date date_cite);
set  patent_citation;
where not missing (patnum2) and not missing(patnumcite2) and date_cite<'1jul2023'd;
run;



proc sql;
create table  patent_citation
as select a.*, b.permno
from patent_citation a inner join storage.allpatents(keep=permno patnum) b 
on a.patnumcite=b.patnum;
run;

proc sql;
create table  patent_citation
as select a.*, b.permno as permnocite
from patent_citation a left join storage.allpatents(keep=permno patnum) b 
on a.patnum=b.patnum;
run;

proc sql;
create table patent_citation1
as select distinct patnumcite, count(distinct patnum) as ncite
from patent_citation
group by patnumcite;
quit;

proc sql;
create table patent_citation2
as select distinct patnumcite, count(distinct patnum) as ncite
from patent_citation
where permno^=permnocite
group by patnumcite;
quit;

proc sql;
create table patent_citation_all
as select a.*, b.ncite as ncitenoself
from patent_citation1 a left join patent_citation2 b 
on a.patnumcite=b.patnumcite;
quit;

data storage.patent_citation_all;
set patent_citation_all;
if missing(ncitenoself) then ncitenoself=0;
run;

proc sql;
create table storage.patent_citation_all
as select a.*, b.permno , b.grantdate
from storage.patent_citation_all a left join storage.allpatents b 
on a.patnumcite=b.patnum;
quit;

PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;

/*add patent variables to vixbeta*/

options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;

%let START=01JAN1926;  
%let END  =31DEC2022;
%let sfilter = ;
%let msfvars = permno date ;
%let msevars = shrout;

%crspmerge(s=m,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

proc sort data=crsp_m; by permno ; run;
proc means data=crsp_m noprint; by permno; output out=firmage min(date)=mindate; run;


data tmp; 
set storage.&vixbetadata;
keep permno rankdate year;
if month(rankdate)<=6 then year=year(rankdate)-2; else year=year(rankdate)-1;
run;

proc sql;
create table tmp
as select a.*, year(a.rankdate)-year(b.mindate) as age
from tmp a left join firmage b 
on a.permno=b.permno;
quit;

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
as select a.*, b.npatentmv, a.npatent/a.at as npatentnorm, b.npatentmv/a.at as npatentmvnorm,
 b.ncitemv, b.ncitemv/a.at as ncitemvnorm,
b.ncitenoselfmv, b.ncitenoselfmv/a.at as ncitenoselfmvnorm, a.ncite/a.at as ncitenorm
from tmp a left join tmp2 b 
on a.permno=b.permno
and a.year=b.year;
quit;

proc sql;
create table storage.vixdatard
as select a.*, b.be, b.age, b.npatentnorm, b.npatentmvnorm, b.rd, b.lagat, b.rdmv, b.ncitemvnorm, ncitenorm
from storage.&vixbetadata a left join patentrddata b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;

proc sql;
create table storage.patentcite
as select distinct year(grantdate) as year, permno, sum(ncite) as ncite, sum(ncitenoself) as ncitenoself
from storage.patent_citation_all
group by year, permno;
quit;

proc datasets library=storage;
   delete patent_citation_all;
quit;

PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;
PROC DATASETS LIB=work NOlist MEMTYPE=view kill;RUN; QUIT;

%mend;

/*
options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;

%let START=01JAN1986;  
%let END  =31DEC2022;
%let sfilter = (exchcd in (1 2 3) and shrcd in (10,11));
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



proc import datafile="/scratch/ou/wangtong/g_us_patent_citation.tsv" out=patent_citation dbms=tab replace;


data patent_citation;
set patent_citation;
keep patent_id citation_patent_id  patnum patnum2 patnumcite2 patnumcite;
 
 patnum = put(input( patent_id, best32.), z8.);
 patnumcite=put(input( citation_patent_id, best32.), z8.);

 patnum2= input( patent_id, best32.);
 patnumcite2=input( citation_patent_id, best32.);
 
run;


data patent_citation(drop=patnum2 patnumcite2 patent_id citation_patent_id);
set  patent_citation;
where not missing (patnum2) and not missing(patnumcite2);
run;



proc sql;
create table  patent_citation
as select a.*, b.permno
from patent_citation a inner join storage.allpatents(keep=permno patnum) b 
on a.patnumcite=b.patnum;
run;

proc sql;
create table  patent_citation
as select a.*, b.permno as permnocite
from patent_citation a left join storage.allpatents(keep=permno patnum) b 
on a.patnum=b.patnum;
run;

proc sql;
create table patent_citation1
as select distinct patnumcite, count(distinct patnum) as ncite
from patent_citation
group by patnumcite;
quit;

proc sql;
create table patent_citation2
as select distinct patnumcite, count(distinct patnum) as ncite
from patent_citation
where permno^=permnocite
group by patnumcite;
quit;

proc sql;
create table patent_citation_all
as select a.*, b.ncite as ncitenoself
from patent_citation1 a left join patent_citation2 b 
on a.patnumcite=b.patnumcite;
quit;

data storage.patent_citation_all;
set patent_citation_all;
if missing(ncitenoself) then ncitenoself=0;
run;

proc sql;
create table storage.patent_citation_all
as select a.*, b.permno , b.grantdate
from storage.patent_citation_all a left join storage.allpatents b 
on a.patnumcite=b.patnum;
quit;

PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;
*/

