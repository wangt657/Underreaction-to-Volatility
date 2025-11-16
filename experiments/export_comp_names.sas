data comp;
set comp.funda(keep=gvkey datadate fyear conm  indfmt datafmt consol popsrc );
where indfmt='INDL' and datafmt='STD' and consol='C' and popsrc='D' and datadate>="1jan2010"d;
keep gvkey datadate fyear conm ;
run;

data location;
set comp.company;
keep gvkey loc weburl;
run;
  
proc sql;
  create table ccm1 as
  select a.*, b.lpermno as permno, b.linkprim
  from comp as a, crsp.ccmxpf_linktable as b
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
    
%crspmerge(s=m,start=1jan2009,end=31dec2024,
sfvars=&msfvars,sevars=&msevars,filters=exchcd in (1,2,3) and shrcd in (10 11));
  
  
  proc sql;
  create table ccm1
  as select a.*, b.ticker, b.comnam
  from ccm1 a left join crsp_m b 
  on a.permno=b.permno
  and intck('month',a.datadate,b.date)=0;
  quit;
 
 proc sql;
 create table ccm1 
 as select distinct gvkey, conm, comnam
 from ccm1 where not missing(ticker);
 quit;
 
 data ccm1; set ccm1; if missing(comnam) then comnam=conm; run;
 
proc sql;
create table ccm1 
as select a.*,b.loc, b.weburl
from ccm1(drop=conm) a left join location b 
on a.gvkey=b.gvkey;
quit;

proc export data=ccm1(where=(loc="USA") )  outfile="/scratch/ou/wangtong/compustatnames.csv" dbms=csv replace; run;
proc export data=ccm1(where=(loc^="USA") )  outfile="/scratch/ou/wangtong/foreign_compustatnames.csv" dbms=csv replace; run;

proc sql;
create table ccm2
as select a.*, b.clean_company, b.country_code
from ccm1 a left join wrdsapps.wrds_relationships(where=(rdate>"1jan2010"d)) b
on a.gvkey=b.gvkey;
quit; 

proc sort data=ccm2 nodupkey; by gvkey clean_company; run;


