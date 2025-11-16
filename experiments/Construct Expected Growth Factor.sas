%fundamentals_annual(1963);


options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;

%let START=01JUL1963;  
%let END  =31DEC2018;
%let sfilter = (exchcd in (1 2 3) and shrcd in (10,11));
%let msfvars = permno date   ret;
%let msevars = exchcd shrcd ;

%crspmerge(s=m,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);
 
proc sql;
create table crsp_m2
as select a.*, b.gvkey, b.cop, log(b.tobinq) as logq, b.inv, b.datadate, b.yendme
from crsp_m a left join storage.annualfundamentals b 
on a.permno=b.permno
and intck('month',b.datadate,a.date)>=3
group by a.permno,a.date
having b.datadate=max(b.datadate);
quit;

proc sql;
create table crsp_m2
as select a.*, b.inv-a.inv as dinv
from crsp_m2 a left join storage.annualfundamentals b
on a.permno=b.permno
and intck('qtr',a.datadate,b.datadate)=4;
quit;

proc sql;
create table crsp_m2
as select a.*, b.droe, b.droe2
from crsp_m2 a left join storage.compqtr(where=(not missing(rdq))) b 
on a.gvkey=b.gvkey
and a.date-30>b.datadate>=a.datadate
and b.rdq<=a.date
group by a.permno,a.date
having b.datadate=max(b.datadate);
quit;

proc sql;
create table crsp_m2
as select a.*, b.droe as droeback, b.droe2 as droe2back
from crsp_m2 a left join storage.compqtr(where=(missing(rdq))) b 
on a.gvkey=b.gvkey
and b.datadate<=a.datadate
group by a.permno,a.date
having b.datadate=max(b.datadate);
quit;

data crsp_m2; set crsp_m2;
 if missing(droe) then droe=droeback;
 if missing(droe2) then droe2=droe2back; 
run;


%include '/home/ou/wangt657/Daynightreturn/Macros/winsor.sas';

%winsor(crsp_m2, crsp_win, date, dinv cop logq droe droe2 yendme, winsor, 1 99);

data crsp_win; set crsp_win; 
if missing(droe) then droe=0; 
if missing(droe2) then droe2=0; 
run;

proc reg data=crsp_win noprint outest=egcoef;
by date;
weight yendme;
model dinv=cop logq droe2;
run;

proc means data=egcoef(where=(date>'1jan1975'd)); var cop logq droe2; run;



data compqtr;
set comp.fundq(keep=gvkey datadate cusip indfmt datafmt consol popsrc
   seqq txditcq PSTKq ibq rdq);
by gvkey;
where indfmt='INDL' and datafmt='STD' and consol='C' and popsrc='D'
  and datadate>="1jan1963"d;
 
  BE = sum(seqq, txditcq, -pstkq); /* Deferred taxes  and Investment Tax Credit */
  year = year(datadate);
  label BE = "Book Value of Equity";
 
 label datadate = "Fiscal Year End Date";
 keep gvkey datadate year ibq be seqq  rdq;
run;


proc sql;
create table compqtr
as select a.*, a.ibq/b.be as roe, a.ibq/b.seqq as roe2
from compqtr a left join compqtr b 
on a.gvkey=b.gvkey
and intck('qtr',b.datadate,a.datadate)=1;
quit;

proc sql;
create table storage.compqtr
as select a.*, a.roe-b.roe as droe, a.roe2-b.roe2 as droe2
from compqtr a left join compqtr b 
on a.gvkey=b.gvkey
and intck('qtr',b.datadate,a.datadate)=4;
quit;
