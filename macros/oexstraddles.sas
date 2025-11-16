%macro oexstraddles;

data storage.oexprice;
set storage.oexprice;
close=abs(close);
run;

proc sort data=storage.sp100; by cp_flag date exdate strike_price; run;

data storage.oexprc(drop=strike_price rename=(exdate=expdate));
merge 
storage.sp100(where=(cp_flag="C") keep=cp_flag date exdate strike_price best_bid best_offer 
volume open_interest delta impl_volatility rename=(best_bid=call_bid best_offer=call_ask volume=call_volume open_interest=call_open delta=call_delta impl_volatility=call_iv)) 
storage.sp100(where=(cp_flag="P") keep=cp_flag date exdate strike_price best_bid best_offer volume open_interest delta impl_volatility rename=(best_bid=put_bid best_offer=put_ask
volume=put_volume open_interest=put_open delta=put_delta impl_volatility=put_iv));
by date exdate strike_price;
strike=strike_price/1000;
run;

proc sql;
create table storage.oexprc
as select distinct a.*, abs(b.close) as spindex, b.cfadj
from storage.oexprc(where=(not missing(call_bid) and not missing(put_bid))) a left join storage.oexprice(keep=date close cfadj) b
on a.date=b.date;
quit;

proc sql;
create table tmpspx
as select a.*
from (select *, intnx('week',expdate,0,'E') as expweekend from storage.oexprc where not missing(call_delta) and 0.4<=call_delta<=0.6 and intck('month',date,expdate) in (1) ) a 
inner join storage.expfridays(where=(expdate>'1jan1996'd)) b
on a.expweekend=b.expdate;
quit;
*call_open>0 and put_open>0 and call_volume>0 and put_volume>0 and;
data tmpspx;
set tmpspx;
where  call_bid>0 and put_bid>0
 and call_ask-call_bid>0 and put_ask-put_bid>0;
if spindex>strike then do callintv=spindex-strike; putintv=0; end;
else do callintv=0; putintv=strike-spindex; end;
run;


proc sql;
create table strikes1
as select b.*, (b.put_ask+b.put_bid)/2 as putprc, (b.call_ask+b.call_bid)/2 as callprc
from storage.oexprice(keep=date close) a left join tmpspx(where=(put_ask^=. and call_ask^=. and put_bid^=. and call_bid^=.)) b
on a.date=b.date
group by a.date, b.expdate
having abs(b.strike-a.close)=min(abs(b.strike-a.close));
quit;

data strikes1; set strikes1; adjstrike=strike*cfadj; format expdate yymmdd10.;run;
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
on a.ind+1=b.ind;
quit;

proc sql;
create table strikes1
as select a.*, b.futdate, a.callprc*abs(a.put_delta)+a.putprc*a.call_delta as startprc, 
(c.call_ask+c.call_bid)/2*abs(a.put_delta)+(c.put_ask+c.put_bid)/2*a.call_delta as endprc,
c.call_ask-c.call_bid as endcspread, c.put_ask-c.put_bid as endpspread, c.call_bid as endcbid, c.put_bid as end_pbid,
mean(c.call_iv, c.put_iv) as iv, c.cfadj as endcfadj
from strikes1 a left join dates b
on a.date=b.date
left join storage.oexprc(where=(intck('month',date,expdate)<=1)) c
on a.adjstrike=c.strike*c.cfadj
and a.expdate=c.expdate
and b.futdate=c.date;
quit;

proc sort data=strikes1; by date; run;

data storage.oexdailystraddle(where=(stradret^=.)); set strikes1; stradret=endprc*endcfadj/startprc/cfadj-1; date=futdate;  keep date stradret iv; run;

%mend;