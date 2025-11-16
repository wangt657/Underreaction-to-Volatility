
options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;

%let START=01JAN2015;  
%let END  =31DEC2020;
%let sfilter = (exchcd in (1 2 3) and shrcd in (10,11));
%let msfvars = permno date ret;
%let msevars = exchcd shrcd;

%crspmerge(s=d,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);


/* Extract daily stock returns from CRSP */
data daily_returns;
    set crsp_d (keep=permno date ret);
    where date >= '01JAN2015'd and date <= '31DEC2020'd; /* Adjust date range as needed */
run;

/* Create a variable for the day of the week */
data daily_returns;
    set daily_returns;
    dow = weekday(date); /* 1=Sunday, 2=Monday, ..., 7=Saturday */
run;

/* Filter for Wednesdays and create a week identifier */
data wednesdays;
    set daily_returns;
    if dow = 4; /* Wednesday */
    week_id + 1;
run;

/* Merge the week identifier back to the daily returns */
proc sql;
    create table daily_returns_with_week as
    select a.*, b.week_id, intnx('week', b.date, 1, 'same') as weekend
    from daily_returns as a
    left join wednesdays as b
    on a.permno = b.permno and a.date > b.date and a.date <= intnx('week', b.date, 1, 'same');
quit;

/* Calculate cumulative daily returns for each week */
proc sql;
    create table weekly_returns as
    select distinct permno,  weekend, exp(sum(log(1 + ret))) - 1 as weekly_return
    from daily_returns_with_week
    group by permno, weekend;
quit;

/* Remove intermediate datasets */
proc datasets library=work nolist;
    delete daily_returns wednesdays daily_returns_with_week;
quit;

proc import dbms=csv datafile="/home/ou/wangt657/Underreaction to volatility/Python/weeklyreturns.csv" 
out=weeklyreturns_comp replace;run;

proc sql;
create table tmp
as select a.*, b.weekly_return as weekly_return2
from weekly_returns a left join weeklyreturns_comp b 
on a.permno=b.permno
and a.weekend=b.week_ending;
quit;

data tmp2; set tmp; 
where year(weekend)<2021 and not missing(weekly_return) and not missing(weekly_return2) and abs(weekly_return-weekly_return2)>.0001;
format weekend yymmdd10.;
run;


/* Export the weekly returns to a CSV file */
proc export data=weekly_returns
    outfile='/home/username/weekly_returns.csv'
    dbms=csv
    replace;
run;


data check_returns;
    set crsp.dsf;
    where permno=15525;
run;


data check_name;
    set crsp.stocknames;
    where permno=15525;
run;

data recentdata; 
set weeklyreturns_comp;
where intnx('week.3', '30jun2017'd, -51)<week_ending<= intnx('week.3', '30jun2017'd, 1);
run; 

proc sort data=recentdata; by week_ending;run;
proc transpose data=recentdata out=recentdata2; 
by week_ending;
var weekly_return;
id permno;
run;


proc import dbms=csv datafile="/home/ou/wangt657/Underreaction to volatility/Python/pairwise_correlations_june.csv" 
out=allcorrs replace;run;

proc import dbms=csv datafile="/home/ou/wangt657/Underreaction to volatility/Python/pairwise_correlationstry.csv" 
out=allcorrs replace;run;


proc import dbms=csv datafile="/home/ou/wangt657/Underreaction to volatility/Python/chunk_2018-12-31.csv" 
out=chunk replace;run;

proc corr data=recentdata2(keep=_10001 _14127 _77447 _12209); run;

data tmp;
set allcorrs;
where date='30jun2017'd and permno1 in (10001);
run;

where intnx('week.3', date, -53)<week_ending<= intnx('week.3', date, -1)