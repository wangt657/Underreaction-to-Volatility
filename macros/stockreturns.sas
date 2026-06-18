%macro stockreturns(iniwkret, inimsf, startyear, endyear0, stkfilters=exchcd in (1 2 3) and shrcd in (10 11), caladjret=0);
%local endyear START END;

options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;

%let endyear=%eval(&endyear0+1);
%let START=01JAN&startyear;   
%let END  =31Dec&endyear;  

/*  If iniwkret=1, then create weekly data. */

%if &iniwkret=1 %then %do;

%crspmerge(s=d,start=&START.,end=&END.,sfvars=permno date ret,
sevars=exchcd shrcd,filters=&stkfilters and ret>-1 and not missing(ret));

proc sort data=crsp_d; by permno descending date; run;

/* Calculate 5-day returns at the daily frequency;*/

data crsp_d;
set crsp_d;
by permno;
lagret=lag5(ret);
futdate=lag4(date);
retain cumret n;
if first.permno then do; cumret=1+ret; n=1; end;
else do; 
  cumret=cumret*(1+ret);
  n=n+1;
  if n>5 then cumret=cumret/(1+lagret);
end;
run;

proc sort data=crsp_d; by permno date; run;

data wsfret(drop=cumret date lagret);
set crsp_d(drop=ret n);
by permno;
begindate=lag(date);
ret=cumret-1;
if first.permno then begindate=.;
format begindate yymmdd10.;
format futdate yymmdd10.;
run;

data dates;
set crsp.dsi;
where "&START."D<=date<="&END."D;
keep date ind;
ind=_n_;
run;

proc sql;
create table dates
as select distinct a.date, b.date as futdate, a.ind
from dates a left join dates b
on a.ind+5=b.ind;
quit;

/* Only keep the 5-day returns where no trading day is skipped;*/

proc sql;
create table storage.weeklyret(rename=(begindate=date))
as select a.*
from wsfret a inner join dates b
on a.begindate=b.date
and a.futdate=b.futdate;
quit;

%end;

/* If inimsf=1, then create monthly data;*/

%if &inimsf=1 %then %do;

%crspmerge(s=m,start=&START.,end=&END.,sfvars=permno date ret prc shrout,
sevars=exchcd shrcd dlret dlstcd);

data crsp_m; set crsp_m;
if missing(dlret) and (dlstcd=500 or (520<=dlstcd<=584)) then dlret=-0.3;
if ret<-1 then ret=.;
run;

data crsp_m(drop=ret2 dlret prc shrout);
set crsp_m(rename=(ret=ret2));
where not missing(ret2) or not missing(dlret);
ret=sum(1,ret2)*sum(1,dlret)-1;
me=abs(prc)*shrout;
lagmonthend=intnx('month',date,-1,'E');
monthend=intnx('month',date,0,'E');
run;


proc sql;
create table crsp_m
as select a.*, b.me
from crsp_m(drop=me) a left join crsp_m b
on a.permno=b.permno
and a.lagmonthend=b.monthend;
quit;

%if &caladjret=1 %then %do;
proc sql;
create table crsp_m
as select a.*, b.mktbeta
from crsp_m a left join storage.beta_welch b 
on a.permno=b.permno
and a.lagmonthend=b.rankdate;
quit;

data mktret;
set ff.factors_monthly;
where year(date)>=&startyear;
monthend=intnx('month',date,0,'E');
mktret=mktrf+rf;
keep monthend mktret; 
run;

proc sql;
create table crsp_m
as select a.*, a.ret-a.mktbeta*b.mktret as mktadjret
from crsp_m a left join mktret b 
on a.monthend=b.monthend;
quit;


proc sql;
    create table storage.msfret
    as select distinct a.monthend, a.permno, intnx('month',b.date,0,'E') as date, 
    b.ret, b.mktadjret, b.me, intck('month',a.monthend,b.date) as lead
    from (select distinct intnx('month',date,0,'E') format yymmdd10. as monthend, permno from crsp_m
    where &stkfilters) as a
    left join 
    crsp_m(where=(not missing(me)) keep=date permno ret mktadjret me) as b
    on a.permno=b.permno
    and 1<=intck('month',a.monthend,b.date)<=12;
quit;
%end;
%else %do;
proc sql;
    create table storage.msfret
    as select distinct a.monthend, a.permno, intnx('month',b.date,0,'E') as date, 
    b.ret,  b.me, intck('month',a.monthend,b.date) as lead
    from (select distinct intnx('month',date,0,'E') format yymmdd10. as monthend, permno from crsp_m
    where &stkfilters) as a
    left join 
    crsp_m(where=(not missing(me)) keep=date permno ret me) as b
    on a.permno=b.permno
    and 1<=intck('month',a.monthend,b.date)<=12;
quit;

%end;

data storage.msfret;
set storage.msfret;
where not missing(lead);
run;


%end;


PROC DATASETS LIB=work NOlist MEMTYPE=view kill;RUN; QUIT;
PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;

%mend;
