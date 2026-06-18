/*
storage.sp100(where=(cp_flag="C") keep=cp_flag date exdate strike_price best_bid best_offer 
volume open_interest delta impl_volatility rename=(best_bid=call_bid best_offer=call_ask volume=call_volume open_interest=call_open delta=call_delta impl_volatility=call_iv))
*/


 
options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;



%crspmerge(s=m,start=1jan1996,end=1jan1999,sfvars=permno date ret prc shrout cfacpr,
sevars=exchcd shrcd dlret dlstcd ticker );

data tmp; set crsp_m; where ticker="OEX"; run;


libname storage '/scratch/ou/wangtong';

data oex0;
set storage.sp100(keep=cp_flag date exdate strike_price delta);
where intck('month',date,exdate)=1 and cp_flag="C" ;
run;

proc sql;
create table oex0
as select *, abs(delta-0.5) as deltadiff
from oex0
group by date
having exdate=max(exdate);
quit;


proc sql;
create table oex0
as select *
from oex0 
group by date
having deltadiff=min(deltadiff);
quit;


proc sql;
create table oex
as select a.*, b.stradret as spxret, b.date as spxdate
from storage.oexdailystraddle a right join storage.dailystraddle b 
on a.date=b.date;
quit;
data tmp; set oex; where missing(stradret); run;


proc corr data=oex; var spxret stradret; run;

proc sort data=storage.dailystraddle out=tmp nodupkey; by date; run;



data tmp; set strikes1; where futdate in ('20jul2017'd ); run;


data tmp; set storage.sp100; where strike_price=1090000 and date in ('20jul2017'd '19jul2017'd) and exdate='18Aug2017'd ; run;







data storage.oexprc(drop=strike_price rename=(exdate=expdate));
merge 
storage.sp100(where=(cp_flag="C") keep=root cp_flag date exdate strike_price best_bid best_offer 
volume open_interest delta impl_volatility rename=(root=call_root best_bid=call_bid best_offer=call_ask volume=call_volume open_interest=call_open delta=call_delta impl_volatility=call_iv)) 
storage.sp100(where=(cp_flag="P") keep=root cp_flag date exdate strike_price best_bid best_offer volume open_interest delta impl_volatility rename=(best_bid=put_bid best_offer=put_ask
volume=put_volume open_interest=put_open delta=put_delta impl_volatility=put_iv root=put_root));
by date exdate strike_price;
if date<'24nov1997'd then strike=strike_price/2000;
else strike=strike_price/1000;
if date<'24nov1997'd then do; 
  call_bid=call_bid/2;
  put_bid=put_bid/2;
  call_ask=call_ask/2;
  put_ask=put_ask/2;
end;

run;

proc sql;
create table storage.oexprc
as select distinct a.*, abs(b.close) as spindex, 1 as cfadj
from storage.oexprc(where=(not missing(call_bid) and not missing(put_bid))) a left join storage.oexprice(keep=date close) b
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


proc sort data=strikes1 nodupkey; by date; run;



proc sql;
create table oexdailystraddle
as select a.*, b.date as spxdate, b.stradret as spxret
from storage.oexdailystraddle a right join storage.dailystraddle b 
on a.date=b.date;
quit;

data oexdailystraddle; set oexdailystraddle;
if missing(stradret) then do; date=spxdate; stradret=spxret; end;
drop spxdate spxret;
run;