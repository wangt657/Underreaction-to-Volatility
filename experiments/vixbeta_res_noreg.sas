%macro vixbeta_res_noreg(beginyear, endyear);

ods exclude all;
ods noresults;

options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;

%let START=01JAN&beginyear;  
%let END  =31DEC&endyear;
%let sfilter = (exchcd in (1 2 3) and shrcd in (10,11));
%let msfvars = permno date ret;
%let msevars = exchcd shrcd;

%crspmerge(s=d,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

proc sql;
create table vixfactor
as select *, intnx('month',futdate,0,'E') as rankdate
from storage.vixfactorday1;
quit;

proc sql;
create table vixfactor2
as select a.rankdate, b.futdate, b.dvix, b.mktrf
from (select distinct rankdate from vixfactor) a left join vixfactor b 
on intck('month',b.futdate,a.rankdate) in (0)
order by a.rankdate;
quit;

proc reg data=vixfactor2 noprint;
by rankdate;
model dvix=mktrf;
output out=vixres
r=dvixres;
run;

data vixres; set vixres; where intck('month',futdate,rankdate)=0; run;

proc sql;
create table _crsp2
as select a.*,  b.dvixres, b.dvix, intnx('month',a.date,0,'E') as rankdate
from crsp_d(where=(not missing(ret) and ret>=-1)) a left join vixres b
on a.date=b.futdate
order by a.permno, rankdate;
quit;

proc sql;
create table _crsp2
as select a.*, b.date as eadate
from _crsp2 a left join storage.eadates b 
on a.permno=b.permno
and a.date=b.date;
quit;

proc sql;
create table _crsp2
as select a.*, b.earank
from _crsp2 a left join storage.sueretts b 
on a.date=b.date;
quit;

proc sql;
create table _crsp2
as select a.*, b.lagdayret
from _crsp2 a left join storage.spy b 
on a.date=b.date;
quit;

proc sort data=_crsp2; by permno rankdate; run;

proc reg data=_crsp2(where=(lagdayret>0 and not missing(dvixres))) noprint edf outest=vixpos;
      model ret=dvixres;
	  by permno rankdate;
run;
proc reg data=_crsp2(where=(lagdayret<=0 and not missing(dvixres))) noprint edf outest=vixneg;
      model ret=dvixres;
	  by permno rankdate;
run;


/*
proc means data=_crsp2(where=(lagdayret^=0 )) noprint; by permno rankdate; var ret; output out=vixpos mean=retpos; run;

proc means data=_crsp2(where=(lagdayret<=0 )) noprint; by permno rankdate; var ret; output out=vixneg mean=retneg; run;
*/
data storage.vixbetanoreg;
merge vixpos(keep=permno rankdate dvixres  rename=(dvixres=dvixpos)) 
vixneg(keep=permno rankdate dvixres rename=(dvixres=dvixneg));
by permno rankdate;
run;
/*
data storage.vixbetanoreg;
merge vixpos(keep=permno rankdate retpos _freq rename=(_freq_=np)) 
vixneg(keep=permno rankdate retneg _freq_ rename=(_freq_=nn));
by permno rankdate;
run;
*/

%let beginyear0=%eval(&beginyear-1); 
%let START=01JAN&beginyear0;  
%let END  =31DEC&endyear;
%let sfilter = (exchcd in (1 2 3) and shrcd in (10,11));
%let msfvars = permno date prc shrout;
%let msevars = exchcd shrcd;

%crspmerge(s=m,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

proc sql;
create table storage.vixbetanoreg
as select distinct a.*, abs(b.prc*b.shrout) as meone, abs(b.prc) as filterprc, b.exchcd
from storage.vixbetanoreg a left join (select *, intnx('month',date,0,'E') as monthend from crsp_m) b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;


ods exclude none;
ods results;

PROC DATASETS LIB=work NOlist MEMTYPE=view kill;RUN; QUIT;
PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;


%mend;


libname storage '/scratch/ou/wangtong';
%vixbeta_res_noreg(1986, 2020);




