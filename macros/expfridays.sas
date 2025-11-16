%macro expfridays(begindate='1jan1996'd);
*output, expdate is the end of the week given by intnx;
/*%include 'C:\HOME\sas\my macros\expfridays.sas';*/
/************* Monthly calendar *************/
proc format;
   value dow
   1='Sun' 2='Mon' 3='Tue' 4='Wed' 5='Thu' 6='Fri' 7='Sat'
;
run;

%let beg_yr=%sysfunc(mdy(1,1,1926));
%let end_yr=%sysfunc(today());

data calendar;
   format date mmddyy8. dow dow.;
   do date=&beg_yr to &end_yr;
      month = month(date); 
      year = year(date); 
      dow = weekday(date);
      monthname = strip(upcase(put(date,monname9.)))||' '||put(year(date),z4.); 
      dom = input(put(date,day2.), 2.); 
      week = intnx('week',date,0,'e');
      output;
   end;
run;

data fridaylist;
retain monthpre yearpre indpre;
monthpre=month;
yearpre=year;

set calendar(where=(weekday(date)=6));
if _n_=1
or month^=monthpre
or year^=yearpre
then ind=1;
else ind=indpre+1;
indpre=ind;
monthpre=month;
yearpre=year;
run;


data expfridays(keep=date expdate year month monthend);
set fridaylist(where=(ind=3));
expdate=intnx('week',date,0,'E');
monthend=intnx('month',date,0,'E');
year=year(date);
month=month(date);
run;

proc sql;
create table tmp
as select distinct date
from ff.factors_daily;
quit;

data tmp;
set tmp;
year=year(date);
month=month(date);
run;

/**** add the first trading day after each expdate ****/
Proc sql;
create table expfridays
as select a.*, b.date as tradeday1
from expfridays a left join tmp b
on a.year=b.year
and a.month=b.month
and 0<b.date-a.date<=7
group by a.date
having b.date=min(b.date);
quit;

/**** add the last trading day before each expdate ****/
proc sql;
create table expfridays
as select a.*, b.date as lasttd
from expfridays a left join tmp b
on a.year=b.year
and a.month=b.month
and 0<=a.date-b.date<=5
group by a.date
having b.date=max(b.date);
quit;

data storage.expfridays;
set expfridays;
where expdate>=&begindate;
run;

proc sql;
drop table calendar, fridaylist;
quit;

%mend;
