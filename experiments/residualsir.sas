%include '/home/ou/wangt657/Short Volume Daily/Macros/shortint.sas';
libname storage '/scratch/ou/wangtong';

%shortint(1jan1986, 31Dec2022);

data storage.shortint;
set storage.shortint;
where date>'1oct2007'd or (date<'1oct2007'd and day(date)<20);
*where day(date)<20;
run;

options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;
%let sfilter = (shrcd in (10,11) and exchcd in (1 2 3));

%crspmerge(s=d,start=1jan1986,end=31Dec2022,sfvars=permno date cfacshr vol prc ,
sevars=exchcd shrcd shrout facshr, filters=&sfilter);

data crsp_d; set crsp_d; voladj=vol*cfacshr; me=abs(prc*shrout); prc=abs(prc); run;

proc sql;
create table shortint
as select a.*,  a.shortint*b.cfacshr as shortintadj, b.exchcd, b.shrcd, a.shortint/b.shrout as sir, b.voladj
from storage.shortint a left join crsp_d b 
on a.permno=b.permno
and a.date=b.date;
quit;


data shortint; set shortint; 
monthend=intnx('month',date,0,'E');
run;

proc sort data=shortint; by permno date; run;
proc sort data=shortint nodupkey; by permno monthend; run;



%include "/home/ou/wangt657/WRDS macros/institutionalholding.sas";

options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;
%let sfilter = (shrcd in (10,11) and exchcd in (1 2 3));

%crspmerge(s=m,start=1jan1986,end=31Dec2022,sfvars=permno date ret prc vol,
sevars=exchcd shrcd shrout, filters=&sfilter);


proc sql;
create table mom
as select distinct a.permno, a.date, exp(sum(log(1+b.ret)))-1 as mom, count(b.date) as n
from crsp_m(keep=permno date) a left join crsp_m(keep=permno date ret) b 
on a.permno=b.permno
and 0<intck('month', b.date, a.date)<=12
group by a.permno, b.date;
quit;

  proc sql;
  create table momentum
  as select distinct a.permno, a.date, exp(sum(log(1+b.ret)))-1 as mom, count(b.date) as nmom
  from crsp_m(keep=permno date) a left join crsp_m(keep=permno date ret) b
  on a.permno=b.permno
  and 1<=intck('month',b.date,a.date)<=12
  group by a.permno, a.date;
  quit;


%include "/home/ou/wangt657/Daynightreturn/Macros/fundamentals_annual.sas";

%fundamentals_annual(1985);

data momentum;
set momentum; 
monthend=intnx('month',date,1,'E');
if month(monthend)>6 then lagyear=year(monthend)-1;
if month(monthend)<=6 then lagyear=year(monthend)-2;
run;

proc sql;
create table momentum
as select a.*, b.beme
from momentum a left join storage.annualfundamentals b 
on a.permno=b.permno
and a.lagyear=year(b.datadate);
quit;

proc sql;
create table momentum
as select a.*, log(abs(b.shrout*b.prc)) as logme, b.vol/b.shrout as to
from momentum a left join crsp_m b 
on a.permno=b.permno
and a.date=b.date;
quit;

data momentum; set momentum; 
qend=intnx('qtr',monthend,-1,'E');
run;


proc sql;
create table controldata
as select a.*, b.logio
from momentum a left join storage.iodata b 
on a.permno=b.permno
and a.qend=b.rdate;
quit;

data controldata; set controldata; 
monthend=intnx('month',date,0,'E');
run;

proc sql;
create table shortint
as select a.*, b.logio, b.logme, log(b.to) as logto, b.to, b.mom, b.nmom
from shortint a left join controldata b 
on a.permno=b.permno
and a.monthend=b.monthend;
quit;

proc sort data=shortint; by monthend; run;

proc reg data=shortint(where=(nmom=12)) noprint;
by monthend;
model sir=logio logme logto mom;
output out=storage.shortintres
r=sirres;
run;

data storage.shortintreg;
set shortint;
run;


data shortint;
set storage.shortintreg;
run;












