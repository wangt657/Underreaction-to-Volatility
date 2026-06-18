%macro oexstraddles;

/********use Option Metrics to calculate oex straddle returns *******/
data storage.oexprice25;
set storage.oexprice storage.oexhistory(where=('1jan2024'd>date>'28feb2023'd) keep=date close); 
run;

data storage.oexprice25;
set storage.oexprice25;
close=abs(close);
run;

proc sort data=storage.sp100; by cp_flag date exdate strike_price root; run;

data oexprcold(drop=strike_price rename=(exdate=expdate));
merge 
storage.sp100(where=(cp_flag="C" and date<'1jan2001'd) keep=root optionid cp_flag date exdate strike_price best_bid best_offer 
volume open_interest delta impl_volatility rename=(optionid=cid best_bid=call_bid best_offer=call_ask volume=call_volume open_interest=call_open delta=call_delta impl_volatility=call_iv)) 
storage.sp100(where=(cp_flag="P" and date<'1jan2001'd) keep=root optionid cp_flag date exdate strike_price best_bid best_offer volume open_interest delta impl_volatility rename=(optionid=pid best_bid=put_bid best_offer=put_ask
volume=put_volume open_interest=put_open delta=put_delta impl_volatility=put_iv));
by date exdate strike_price ;
if date<'24nov1997'd then strike=strike_price/2000;
else strike=strike_price/1000;
if date<'24nov1997'd then do; 
  call_bid=call_bid/2;
  put_bid=put_bid/2;
  call_ask=call_ask/2;
  put_ask=put_ask/2;
end;
run;
/*
data oexprcnew(drop=strike_price rename=(exdate=expdate));
merge 
storage.sp100(where=(cp_flag="C" and date>='1jan2001'd) keep=root optionid cp_flag date exdate strike_price best_bid best_offer 
volume open_interest delta impl_volatility rename=(optionid=cid best_bid=call_bid best_offer=call_ask volume=call_volume open_interest=call_open delta=call_delta impl_volatility=call_iv)) 
storage.sp100(where=(cp_flag="P" and date>='1jan2001'd) keep=root optionid cp_flag date exdate strike_price best_bid best_offer volume open_interest delta impl_volatility rename=(optionid=pid best_bid=put_bid best_offer=put_ask
volume=put_volume open_interest=put_open delta=put_delta impl_volatility=put_iv));
by date exdate strike_price root;
strike=strike_price/1000;
if date<'24nov1997'd then do; 
  call_bid=call_bid/2;
  put_bid=put_bid/2;
  call_ask=call_ask/2;
  put_ask=put_ask/2;
end;
run;*/


data oexprcnew(drop=strike_price rename=(exdate=expdate));
merge 
storage.sp100(where=(cp_flag="C" and ss_flag="0" and '1jan2023'd>date>='1jan2001'd) keep=root ss_flag optionid cp_flag date exdate strike_price best_bid best_offer 
volume open_interest delta impl_volatility rename=(optionid=cid best_bid=call_bid best_offer=call_ask volume=call_volume open_interest=call_open delta=call_delta impl_volatility=call_iv)) 
storage.sp100(where=(cp_flag="P" and ss_flag="0" and '1jan2023'd>date>='1jan2001'd) keep=root ss_flag optionid cp_flag date exdate strike_price best_bid best_offer volume open_interest delta impl_volatility rename=(optionid=pid best_bid=put_bid best_offer=put_ask
volume=put_volume open_interest=put_open delta=put_delta impl_volatility=put_iv));
by date exdate strike_price root;
strike=strike_price/1000;
drop root ss_flag;
run;


proc sort data=storage.spx_oex_2324; by secid cp_flag date exdate strike_price root; run;

data oexprcnew2(drop=strike_price rename=(exdate=expdate));
merge 
storage.spx_oex_2324(where=(secid=109764 and ss_flag="0" and cp_flag="C" and call_bid>0 and year(date)=2023) keep=secid root ss_flag optionid cp_flag date exdate strike_price best_bid best_offer 
volume open_interest delta impl_volatility rename=(optionid=cid best_bid=call_bid best_offer=call_ask volume=call_volume open_interest=call_open delta=call_delta impl_volatility=call_iv)) 
storage.spx_oex_2324(where=(secid=109764 and ss_flag="0" and cp_flag="P" and put_bid>0 and year(date)=2023) keep=secid root ss_flag optionid cp_flag date exdate strike_price best_bid best_offer volume open_interest delta impl_volatility rename=(optionid=pid best_bid=put_bid best_offer=put_ask
volume=put_volume open_interest=put_open delta=put_delta impl_volatility=put_iv));
by date exdate strike_price root;
strike=strike_price/1000;
drop root ss_flag secid;
run;


data storage.oexprc; set oexprcold oexprcnew oexprcnew2; where  
(call_ask-call_bid)/(call_ask+call_bid)*2<0.5 and (put_ask-put_bid)/(put_ask+put_bid)*2<0.5 ;
run;

proc sql;
create table storage.oexprc
as select distinct a.*, abs(b.close) as spindex, 1 as cfadj
from storage.oexprc(where=(not missing(call_bid) and not missing(put_bid))) a left join storage.oexprice25(keep=date close) b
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
 and call_ask-call_bid>0 and put_ask-put_bid>0 and (call_open>0 or put_open>0);
if spindex>strike then do callintv=spindex-strike; putintv=0; end;
else do callintv=0; putintv=strike-spindex; end;
openint=sum(call_open,put_open);
run;


proc sql;
create table strikes1
as select b.*, (b.put_ask+b.put_bid)/2 as putprc, (b.call_ask+b.call_bid)/2 as callprc
from storage.oexprice25(keep=date close) a left join tmpspx(where=(put_ask^=. and call_ask^=. and put_bid^=. and call_bid^=.)) b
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
left join storage.oexprc(where=(intck('month',date,expdate)<=1 and ((call_ask-call_bid)/(call_ask+call_bid)*2<1 or call_ask-call_bid<1) and ( (put_ask-put_bid)/(put_ask+put_bid)*2<1 or put_ask-put_bid<1))) c
on a.adjstrike=c.strike*c.cfadj
and a.expdate=c.expdate
and b.futdate=c.date
and a.cid=c.cid
and a.pid=c.pid;
quit;

proc sort data=strikes1; by date; run;

data storage.oexdailystraddle(where=(stradret^=.)); set strikes1; stradret=endprc*endcfadj/startprc/cfadj-1; date=futdate;  keep date stradret iv; run;

proc sql;
create table storage.oexdailystraddle
as select a.*, b.date as spxdate, b.stradret as spxret
from storage.oexdailystraddle a right join storage.dailystraddle b 
on a.date=b.date;
quit;

data storage.oexdailystraddle; set storage.oexdailystraddle;
if missing(stradret) then do; date=spxdate; stradret=spxret; end;
drop spxdate spxret;
run;
%mend;