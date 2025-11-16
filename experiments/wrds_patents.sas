proc import out=patent_kpss datafile = "/scratch/ou/wangtong/KPSS_2022.csv" replace;
run;

data patent_kpss2018;
set patent_kpss;
where int(issue_date/10000) in (2011 2012 2013);
run;


data uspatents_2018; 
set wrdsapps.uspatents_meta;
where year(grantdate) in (2011 2012 2013) and ptype^="utility";
run;

proc sql;
create table uspatents_2018
as select a.*, b.gvkey, b.wrds_score, b.subsidiary_flag, b.multi_names_flag
from uspatents_2018 a left join  wrdsapps.uspatents_gvkey_linking b
on a.patnum=b.patnum;
quit;

data uspatents_2018; set uspatents_2018; where not missing(gvkey) and not missing(patnum_kpss); patent_num=patnum_kpss; run;
proc sort data=uspatents_2018; by patnum_kpss;  run;
proc sort data=patent_kpss2018; by patent_num; run;


data patentcomp;
merge uspatents_2018(keep=patent_num gvkey wrds_score) patent_kpss2018(keep=patent_num permno);
by patent_num;
run;

data tmp; 
set wrdsapps.uspatents_gvkey_linking; run;


data uspatents_2018; set uspatents_2018; where not missing(gvkey) and ptype="utility"; year=year(grantdate); run;


proc sql;
create table uspatents_2018
as select distinct gvkey, patnum, ee_name, wrds_score, subsidiary_flag, multi_names_flag
from uspatents_2018;
quit;

data uspatents_2018;
set uspatents_2018;
datadate='30jun2018'd;
run;

proc sql;
  create table uspatents_2018 as
  select a.*, b.lpermno as permno, b.linkprim
  from uspatents_2018 as a, crsp.ccmxpf_linktable as b
  where a.gvkey=b.gvkey
  and substr(b.linktype,1,1)='L' and linkprim in ('P','C')
  and (intnx('month',intnx('year',a.datadate,0,'E'),6,'E') >= b.linkdt)
  and (b.linkenddt >= intnx('month',intnx('year',a.datadate,0,'E'),6,'E')
  or missing(b.linkenddt))
  order by a.datadate, permno, b.linkprim desc;
quit;


%let msevars=ticker comnam ncusip shrcd exchcd;
%let msfvars =  ;
    
%include '/wrds/crsp/samples/crspmerge.sas';
    
%crspmerge(s=m,start=1jan2018,end=31dec2018, sfvars=&msfvars,sevars=&msevars);  


proc sql;
create table uspatents_2018
as select a.*, b.comnam
from uspatents_2018 a left join (select distinct permno, comnam from crsp_m) b
on a.permno=b.permno;
quit;


proc sql;
create table  uspatents_2018
as select a.*, b.permno
from uspatents_2018 a left join patent_kpss2018 b 
on a.patnum_kpss=b.patent_num;
quit;


proc sql;
create table patentyear
as select year, gvkey, count(distinct patnum) as npat
from uspatents_2018
group by year, gvkey;
quit;

proc sql;
create table patentyear2
as select year, gvkey, count(distinct patnum_kpss) as npatkpss
from uspatents_2018
where not missing(permno)
group by year, gvkey;
quit;

proc sql;
create table patentyear 
as select a.*, b.npatkpss
from patentyear a left join patentyear2 b 
on a.gvkey=b.gvkey
and a.year=b.year;
quit;

data patentyear; set patentyear; if missing(npatkpss) then npatkpss=0; run;



libname storage '/scratch/ou/wangtong';

proc import out=patent_adhps datafile = "/scratch/ou/wangtong/cw_patent_compustat_adhps.dta" replace;
run;


proc sql;
create table patentyear
as select distinct a.*, count(distinct b.patent) as npatadhps
from patentyear a left join patent_adhps b 
on a.gvkey=b.gvkey
and a.year=b.gyear
group by a.gvkey, a.year;
quit;

proc sort data=patentyear; by year; run;
proc corr data=patentyear; by year; var npat npatadhps npatkpss; run;



data tmp; set wrdsapps.uspatents_gvkey_linking; run;

proc export data=wrdsapps.uspatents_gvkey_linking(keep=patnum gvkey)
  outfile='/scratch/ou/wangtong/patmatch_wrds.csv'
  dbms=csv
  replace;
run;

data uspatents_2018; 
set wrdsapps.uspatents_meta;
where ee_name="Masimo Corporation";
run;


****merge all*****;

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

libname storage '/scratch/ou/wangtong';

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

/**************** some random trys *********************/

options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;

%let START=01JAN1975;  
%let END  =31DEC2022;
%let sfilter = (exchcd in (1 2 3) and shrcd in (10,11,12));
%let msfvars = permno date prc;
%let msevars = exchcd shrcd shrout ;

%crspmerge(s=m,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

data tmp;
set crsp_m;
where month(date)=6;
me=abs(prc)*shrout;
year=year(date);
run;

proc sql;
create table tmp2
as select distinct permno, year(grantdate) as year, count(distinct patnum) as npat
from storage.allpatents 
group by permno, year;
quit;

proc sql;
create table tmp2 
as select a.year, a.permno, a.me as size, b.npat
from tmp(keep=year permno me where=(year>=1975)) a left join tmp2 b 
on a.permno=b.permno
and a.year=b.year;
quit;

proc sql;
create table tmp2
as select a.*, b.xrd
from tmp2 a left join storage.annualfundamentals b 
on a.permno=b.permno
and a.year=b.fyear+1;
quit;


data tmp2; set tmp2; 
if missing(npat) then npat=0;
if missing(xrd) then xrd=0;
xrd=xrd*1000;
run;

proc sort data=tmp2; by year permno; run;


proc export data=tmp2 
  outfile='/scratch/ou/wangtong/patentyear.csv'
  dbms=csv
  replace;
run;






