
proc sql;
create table storage.spxprc
as select distinct a.*, b.spindx as spindex
from storage.spxprc a left join crspa.dsp500(where=(caldt>='1jan1996'd)) b
on a.date=b.caldt;
quit;


%let nday=1;

proc sql;
create table tmpspx
as select a.*
from (select *, intnx('week',expdate,0,'E') as expweekend from storage.spxprc where not missing(call_delta) and 0.4<=call_delta<=0.6 and intck('month',date,expdate) in (1 2) ) a 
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
as select b.*, (b.put_ask+b.call_ask-b.put_bid-b.call_bid)/(b.put_ask+b.call_ask+b.put_bid+b.call_bid)*2 as startspread, (b.put_ask+b.put_bid)/2 as putprc, (b.call_ask+b.call_bid)/2 as callprc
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
left join storage.spxprc(where=(cp_flag="P" and intck('month',date,expdate)<=1)) c
on a.strike=c.strike
and a.expdate=c.expdate
and b.futdate=c.date;
quit;

proc sort data=strikes1; by date; run;

data dailystraddle(where=(stradret^=.)); 
set strikes1; stradret=endprc/startprc-1; date=futdate; 
endspread=(endpspread+endcspread)/endprc;
keep date stradret startspread endcspread endpspread endcbid endpbid endspread; run;


proc sort data=cboe.cboe nodupkey out=cboe; by date; run;
data cboe; set cboe; dvix=vix/lag(vix)-1; dvxo=vxo/lag(vxo)-1; if missing(dvix) then dvix=dvxo; run;

proc sql;
create table cboe
as select a.date, a.dvix, b.*, abs(a.dvix-b.stradret) as diff
from cboe(where=('1jan2023'd>date>'1jan1996'd)) a left join dailystraddle b
on a.date=b.date;quit;

proc sort data=cboe(keep=date dvix stradret diff startspread endcspread endpspread endspread); by diff; run;

proc sort data=cboe; by endspread; run;