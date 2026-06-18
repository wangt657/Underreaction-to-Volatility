%macro spxstraddlereturn(nday=1);
/*monthly observations from feb 1996 to dec 2019 are complete;
no valid 1month atm option on 00/9/29. use 2month option for this day.
*/

%expfridays(begindate='1jan1986'd);

data spxprcall;
set storage.spxprc(where=(year(date)<2023)) storage.spxprc2324(where=(year(date)=2023));
run;

proc sql;
create table spxprcall
as select distinct a.*, b.spindx as spindex
from spxprcall a left join crspa.dsp500(where=(caldt>='1jan1996'd)) b
on a.date=b.caldt;
quit;

proc sql;
create table tmpspx
as select a.*
from (select *, intnx('week',expdate,0,'E') as expweekend from spxprcall where not missing(call_delta) and 0.4<=call_delta<=0.6 and intck('month',date,expdate) in (1 2) ) a 
inner join storage.expfridays(where=(expdate>'1jan1996'd)) b
on a.expweekend=b.expdate;
quit;

data tmpspx;
set tmpspx;
where ( call_open>0 or call_volume>0 ) and (put_open>0 or put_volume>0) and call_bid>0 and put_bid>0
 and call_ask-call_bid>0 and put_ask-put_bid>0;
if spindex>strike then do callintv=spindex-strike; putintv=0; end;
else do callintv=0; putintv=strike-spindex; end;
run;


proc sql;
create table strikes1
as select b.*, (b.put_ask+b.put_bid)/2 as putprc, (b.call_ask+b.call_bid)/2 as callprc
from crspa.dsp500(where=(caldt>='1jan1996'd)) a left join tmpspx(where=(cp_flag="P" and put_ask^=. and call_ask^=. and put_bid^=. and call_bid^=.)) b
on a.caldt=b.date
group by a.caldt, b.expdate
having abs(b.strike-a.spindx)=min(abs(b.strike-a.spindx));
quit;

data strikes1; set strikes1; format expdate yymmdd10.;run;
proc sort data=strikes1 nodupkey; by date expdate; run;
proc sort data=strikes1 nodupkey; by date; run;

data dates;
set ff.factors_daily;
where date>='1jan1996'd;
keep date ind;
ind=_n_;
run;

proc sql;
create table dates
as select distinct a.date, b.date as futdate
from dates a left join dates b
on a.ind+&nday=b.ind;
quit;

proc sql;
create table strikes1
as select a.*, b.futdate, a.callprc*abs(a.put_delta)+a.putprc*a.call_delta as startprc, 
(c.call_ask+c.call_bid)/2*abs(a.put_delta)+(c.put_ask+c.put_bid)/2*a.call_delta as endprc,
c.call_ask-c.call_bid as endcspread, c.put_ask-c.put_bid as endpspread, c.call_bid as endcbid, c.put_bid as end_pbid 
from strikes1 a left join dates b
on a.date=b.date
left join spxprcall(where=(cp_flag="P" and intck('month',date,expdate)<=1)) c
on a.strike=c.strike
and a.expdate=c.expdate
and b.futdate=c.date;
quit;

proc sort data=strikes1; by date; run;

data storage.dailystraddle(where=(stradret^=.)); set strikes1; stradret=endprc/startprc-1; date=futdate; keep date stradret; run;


proc sql;
create table strikes2
as select a.date, a.futdate, a.strike, a.expdate, a.startprc, b.call_iv, b.put_iv, b.spindex
from strikes1(keep=date futdate endprc strike startprc expdate where=(missing(endprc))) a left join spxprcall(where=(cp_flag="P" and intck('month',date,expdate)<=1)) b 
on a.futdate=b.date
and a.expdate=b.expdate
group by a.futdate
having abs(a.strike-b.strike)=min(abs(a.strike-b.strike)) ;
quit;

proc sql;
create table strikes2 
as select a.*, (1+b.rf)**252-1 as rf 
from strikes2 a left join ff.factors_daily(where=(date>'1jan1996'd)) b 
on a.futdate=b.date;
quit;

data strikes2; set strikes2; 
endcall=blkshclprc(strike, (expdate-futdate)/365, spindex , rf, call_iv);
endput=blkshptprc(strike, (expdate-futdate)/365, spindex , rf, put_iv);
stradret=mean(endcall,endput)/startprc-1;
date=futdate;
keep date stradret;
run;

data storage.dailystraddle; set storage.dailystraddle strikes2(where=(not missing(stradret))); run;


/****************************Monthly*************************************/


proc sql;
create table storage.monthlystraddle
as select distinct monthend, exp(sum(log(1+stradret)))-1 as strad1m
from (select *, intnx('month',date,0,'E') as monthend from storage.dailystraddle)
group by monthend;
quit;

data storage.monthlystraddle;
set storage.monthlystraddle;
format monthend yymmdd10.;
run;


PROC DATASETS LIB=work NOlist MEMTYPE=view kill;RUN; QUIT;
PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;

%mend;
