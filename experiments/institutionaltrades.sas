libname storage '/scratch/ou/wangtong';

%include "/home/ou/wangt657/mymacros/Institutionalholdings.sas";

proc sort data=storage.holdings; by rdate mgrno; run;
proc means data=storage.holdings noprint; by rdate mgrno; var me; output out=tmp sum=me; run;


proc sort data=tmp; by rdate; run;
proc rank data=tmp groups=25 out=holdings; 
by rdate;
var me;
ranks mer;
run;

proc sort data=holdings; by rdate mer; run;

proc rank data=holdings groups=3 out=holdings1; 
by rdate mer;
var _freq_;
ranks nr;
run;

/*
proc sort data=holdings1; by nr; run;
proc means data=holdings1; by nr; var me _freq_; run;
*/


proc sort data=storage.holdings; by mgrno permno rdate; run;

data holdings2; set storage.holdings; rdate=intnx('qtr',rdate,1,'E'); 
lagshares=shares_adj;
keep permno mgrno rdate lagshares;
run;

data trades; 
merge storage.holdings(keep=mgrno permno rdate shares_adj) holdings2;
by mgrno permno rdate;
if missing(shares_adj) then shares_adj=0; 
if missing(lagshares) then lagshares=0;
dshares=shares_adj-lagshares;
absdshares=abs(dshares);
run;

proc sql;
create table trades 
as select a.*, b.nr
from trades a left join holdings1 b 
on a.mgrno=b.mgrno
and a.rdate=b.rdate;
quit;

proc sort data=trades; by permno rdate; run;

proc rank data=trades out=trades groups=5;
by permno rdate;
var absdshares;
ranks sharer;
run;



proc means data=trades noprint;
by permno rdate;
var dshares;
output out=storage.alltrades (drop=_freq_ _type_)
       mean(dshares)=dsharesmean median(dshares)=dsharesmed
       sum(dshares)=dshares skew(dshares)=dsharesskew std(dshares)=dsharessd;       
run;


proc means data=trades(where=(sharer=4)) noprint;
by permno rdate;
var dshares;
output out=storage.largetrades (drop=_freq_ _type_)
       mean(dshares)=dsharesmean median(dshares)=dsharesmed
       sum(dshares)=dshares skew(dshares)=dsharesskew;       
run;

proc means data=trades(where=(sharer<4)) noprint;
by permno rdate;
var dshares;
output out=storage.smalltrades (drop=_freq_ _type_)
       mean(dshares)=dsharesmean median(dshares)=dsharesmed
       sum(dshares)=dshares skew(dshares)=dsharesskew;       
run;
 
 
proc means data=trades(where=(nr=0)) noprint;
by permno rdate;
var dshares;
output out=storage.tradesundiverse (drop=_freq_ _type_)
       mean(dshares)=dsharesmean median(dshares)=dsharesmed
       sum(dshares)=dshares;       
run;


proc means data=trades(where=(nr=2)) noprint;
by permno rdate;
var dshares;
output out=storage.tradesdiverse (drop=_freq_ _type_)
       mean(dshares)=dsharesmean median(dshares)=dsharesmed
       sum(dshares)=dshares;       
run;
 
 
 