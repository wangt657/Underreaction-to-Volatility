%macro quotereturns();


options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;
%crspmerge(s=d,start=1jan1992,end=31Dec2020,sfvars=permno date bid ask prc ret,
sevars=exchcd shrcd tsymbol ticker ncusip divamt facpr);

data crsp_d;
set crsp_d;
if missing(tsymbol) then tsymbol=ticker;
run;

/*
proc sql;
create table storage.imball(where=(not missing(permno)))
as select distinct a.*, b.permno
from storage.imballraw a left join crsp_d(keep=date tsymbol permno) b
on a.date=b.date
and a.symbol=b.tsymbol;
quit;
*/

proc sql;
create table openclosequotes(where=(not missing(permno)))
as select a.*, b.permno
from storage.openclosequotes_vol a left join crsp_d(keep=date ncusip tsymbol permno) b 
on a.date=b.date
and a.cusip8=b.ncusip
and a.symbol=b.tsymbol;
quit;


data dates;  set crsp.dsi; where date>='1jan1992'd; lagdate=lag(date); run;

proc sql;
create table openclosequotes
as select distinct a.*, c.closequote as lagclose, c.closespread as lagspread, c.openquote as lagopen, 
c.openspread as lagospread
from openclosequotes a left join dates b 
on a.date=b.date
left join openclosequotes c 
on a.symbol=c.symbol
and b.lagdate=c.date;
quit;

proc sql;
create table crsp_d
as select distinct permno, date, facpr,  sum(divamt) as divamt
from crsp_d 
group by permno,date;
quit;


proc sql;
create table openclosequotes
as select distinct a.*, b.facpr, b.divamt
from openclosequotes a left join crsp_d b
on a.date=b.date
and a.permno=b.permno;
quit;

data storage.openclosereturns_vol;
set openclosequotes;

nightret1=sum(abs(openquote)*sum(1,facpr), divamt)/abs(lagclose)-1;
nightret2=sum(abs(closequote2)*sum(1,facpr), divamt)/abs(lagclose)-1;
nightret3=sum(abs(closequote3)*sum(1,facpr), divamt)/abs(lagclose)-1;

dayret1=closequote/openquote-1;
dayret2=closequote/closequote2-1;
dayret3=closequote/closequote3-1;

if openspread<0 then openspread=99;
if lagspread<0 then lagspread=99;
if closespread<0 then closespread=99;
if closespread2<0 then closespread2=99;
if closespread3<0 then closespread3=99;


nightspread1=max(openspread, lagspread);
dayspread1=max(closespread, openspread);

nightspread2=max(closespread2, lagspread);
dayspread2=max(closespread, closespread2);

nightspread3=max(closespread3, lagspread);
dayspread3=max(closespread, closespread3);

drop symbol facpr divamt openspread lagspread closespread lagospread lagopen openquote closequote closequote2 closequote3
closespread2 closespread3;
run;


data storage.spy_vol;
set storage.openclosereturns_vol;
where permno=84398;
run;

%mend;



