libname storage '/scratch/ou/wangtong';

options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;
%crspmerge(s=m,start=1jan2000,end=31Dec2022,sfvars=permno date prc,
sevars=exchcd shrcd shrout ncusip ticker);

data etf;
set crsp_m; 
where shrcd=73 and exchcd in (1 2 3 4);
size=abs(prc*shrout);
qend=intnx('qtr',date,0,'E');
run;

proc sort data=etf nodupkey; by qend permno; run;

data tmp;
set crspq.fund_summary2;
ncusip8=substr(ncusip,1,8);
keep ticker ncusip8 lipper_obj_cd caldt crsp_portno crsp_fundno index_fund_flag;
run;

proc sort data=tmp; by crsp_fundno descending caldt; run;

data tmp; 
length recent_index_fund_flag $1 recent_lipper_obj_cd $2; 
set tmp; by crsp_fundno; retain portpre recentdate recent_index_fund_flag recent_lipper_obj_cd;
  if first.crsp_fundno then do; portpre=.; recentdate=.; recent_index_fund_flag=""; recent_lipper_obj_cd=""; end;
  if not missing(crsp_portno) then do; portpre = crsp_portno; recentdate=caldt; end;
  if index_fund_flag^="" then recent_index_fund_flag=index_fund_flag; 
  if lipper_obj_cd^="" then recent_lipper_obj_cd=lipper_obj_cd;
  format recentdate  yymmdd10. ;
run;

data portmap;set crspq.portnomap; keep crsp_fundno crsp_portno begdt enddt; run;
proc sort data=portmap nodupkey; by crsp_fundno crsp_portno begdt enddt; run;

proc sql;
create table tmp 
as select a.*, b.crsp_fundno as fundno2, count(distinct b.crsp_fundno) as nfundno
from tmp a left join portmap b 
on a.portpre=b.crsp_portno
and b.begdt<=a.caldt<=b.enddt
group by a.portpre, a.caldt;
quit;

data tmp; set tmp; where missing(crsp_fundno) or missing(fundno2) or (crsp_fundno=fundno2); run;

data tmp; set tmp; 
if (missing(fundno2) or fundno2=crsp_fundno) and missing(crsp_portno) then crsp_portno=portpre;
lipper_obj_cd=recent_lipper_obj_cd;
index_fund_flag=recent_index_fund_flag;
qend=intnx('qtr',caldt,0,'E');
format qend yymmdd10.;
run;

proc sort data=tmp; by qend crsp_fundno crsp_portno descending caldt; run;
proc sort data=tmp nodupkey; by qend crsp_fundno crsp_portno; run;

proc sql;
create table etf
as select a.*, b.lipper_obj_cd, b.crsp_portno, b.crsp_fundno, b.index_fund_flag
from etf a inner join tmp b 
on a.ncusip=b.ncusip8
and a.qend=b.qend;
quit;

data mktetf; 
set etf;
where lipper_obj_cd in ("CA" "EI" "G" "GI" "MC" "MR" "SG" "SP" "BM" "CG"
 "CS" "FS" "H" "ID" "NR" "RE" "TK" "TL" "S" "U");
drop ncusip  lipper_obj_cd;
run;

/******************* use imputed holdings **************/
data holdings; set storage.vw_positions_qtr; nbr_shares=coalesce(nbr_shares, vw_shares); run;
proc sql;
create table mktetf2
as select a.*, b.permno as stkperm, b.nbr_shares
from mktetf(where=(qend>'1jan1999'd and not missing(crsp_portno) and not missing(qend)) keep=crsp_portno qend index_fund_flag) a 
left join holdings(keep=crsp_portno qtr_dt permno nbr_shares) b 
on a.crsp_portno=b.crsp_portno
and a.qend=b.qtr_dt;
quit;

data storage.etfholdings;
set mktetf2; run;

*here;


proc sort data= storage.etfholdings; by qend stkperm; run;
proc means data=storage.etfholdings noprint; by qend stkperm; var nbr_shares; output out=etfholdings sum=shares; run;

proc sql;
create table etfratio
as select a.qend, a.stkperm as permno, a.shares, a.shares/b.shrout as etfratio
from etfholdings(keep=qend stkperm shares) a left join crsp_m b 
on a.stkperm=b.permno
and intck('month',a.qend, b.date)=0;
quit;

data storage.etfratio; set etfratio; run;

data tmp; set crspq.holdings; where '1jan2000'd<=report_dt<='1oct2005'd and crsp_portno=1004208 ; run;

data tmp; set crspq.holdings; where permno=11850; run;
proc sort data=tmp; by crsp_portno report_dt; run;


/******************only use reported holdings in the data *********************/


data tmphold; 
set crspq.holdings;
where report_dt>'1jan2000'd ;
keep crsp_portno report_dt permno nbr_shares security_name;
run; 

proc means data=tmphold noprint; by crsp_portno report_dt; 
var nbr_shares; output out=tmphold2 mean=shares; run;

data tmphold2;
set tmphold2;
qend=intnx('qtr',report_dt,0,'E');
run;

proc sort data=tmphold2; by crsp_portno qend descending report_dt; run;
proc sort data=tmphold2 nodupkey; by crsp_portno qend; run;

proc sql;
create table tmphold 
as select a.*
from tmphold a inner join tmphold2 b 
on a.crsp_portno=b.crsp_portno
and a.report_dt=b.report_dt;
quit;

data tmphold; set tmphold; qend=intnx('qtr',report_dt,0,'E'); run;

proc sql;
create table storage.etfholdings_nofill
as select a.*, b.permno as stkperm, b.nbr_shares, b.report_dt
from mktetf(where=(qend>'1jan2000'd and not missing(crsp_portno) and not missing(qend)) keep=crsp_portno qend index_fund_flag) a 
left join tmphold(keep=crsp_portno qend report_dt permno nbr_shares) b 
on a.crsp_portno=b.crsp_portno
and a.qend=b.qend;
quit;


proc sort data= storage.etfholdings_nofill(where=(not missing(stkperm))); by qend stkperm; run;
proc means data=storage.etfholdings_nofill noprint; by qend stkperm; 
var nbr_shares; output out=etfholdings sum=shares; run;

proc sql;
create table etfratio
as select a.qend, a.stkperm as permno, a.shares, a.shares/b.shrout as etfratio
from etfholdings(keep=qend stkperm shares) a left join crsp_m b 
on a.stkperm=b.permno
and intck('month',a.qend, b.date)=0;
quit;

data etfratio; set etfratio;  year=year(qend); run; 
proc sort data=etfratio; by year; run;

proc means data=etfratio noprint; by year; var etfratio; output out=etfsummary mean=etfratio; run; 




