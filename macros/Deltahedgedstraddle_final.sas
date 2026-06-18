%macro deltahedgedstraddle;
*%expfridays();
%let start=1jan1996;
%let end=31dec2022;

options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;

%crspmerge(s=d,start=&START,end=&END,sfvars=permno date bid ask ret,
sevars=exchcd shrcd ticker,filters=permno in (84398));
proc sort data=crsp_d; by date; run;
data spy; set crsp_d; keep date ret;  run;
/*ret=(bid+ask)/(lag(bid)+lag(ask))-1;
proc sql;
create table spy
as select a.*, b.qret
from spy a left join storage.spy b
on a.date=b.date;
quit;
data spy; set spy; if not missing(qret) then ret=qret; run;
*/

data spxprcall;
set storage.spxprc(where=(year(date)<2023)) storage.spxprc2324(where=(year(date)=2023));
run;

data options(rename=(strike=StrikePrice expdate=ExpirationDay call_vega=CallVega 
put_vega=PutVega call_delta=CallDelta put_delta=PutDelta));
set spxprcall;
where am_settlement=1 and intck('month',date,expdate)<=1 and date<'1jan2023'd and call_ask>call_bid and put_ask>put_bid
 and call_bid>0 and put_bid>0;
CallPrice=mean(call_bid, call_ask);
PutPrice=mean(put_bid,put_ask);
sprd=((call_ask-call_bid)*abs(put_delta)+(put_ask-put_bid)*call_delta)/(callprice*abs(put_delta)+putprice*call_delta);
monthend=intnx('month',date,0,'E');
keep date strike expdate call_vega call_delta put_vega put_delta callprice 
putprice sprd call_volume put_volume call_open put_open monthend;
run;


proc sql;
create table options
as select a.*
from (select *, intnx('week',expirationday,0,'E') as expweekend from options ) a 
inner join storage.expfridays(where=(expdate>'1jan1996'd)) b
on a.expweekend=b.expdate;
quit;

proc sql;
create table options
as select distinct a.*, b.spindx as StockPrice, abs(b.spindx - a.StrikePrice) as moneyness
from options(where=( not missing(callprice) and not missing(putprice))) a left join crspa.dsp500(where=(caldt>='1jan1996'd)) b
on a.date=b.caldt;
quit;

proc sql;
create table exp30
as select distinct date, expirationday
from options(keep=date expirationday);
quit;
proc sort data=exp30; by date descending  expirationday; run;
proc sort data=exp30 nodupkey; by date; run;

proc sql;
create table options
as select a.*, b.expirationday as exp30
from options a left join exp30 b 
on a.date=b.date;
quit;


proc sort data=options(where=(not missing(calldelta) and calldelta>=.4 and 
calldelta<=.6 and expirationday=exp30 and (call_open>0 or call_volume>0) and ( put_open>0 or put_volume>0) 
 )) out=chosenopt;
    by Date ExpirationDay moneyness;
run;
proc sort data=chosenopt nodupkey; by Date ExpirationDay; run;

proc sort data=chosenopt; by monthend date; run;
proc sort data=chosenopt nodupkey out=chosenopt2; by monthend; run;

proc sql;
create table selected_pairs
as select a.*, b.calldelta as inicalldelta, b.putdelta as iniputdelta, b.date as resetday
from options a, chosenopt2 b 
where a.monthend=b.monthend
and a.strikeprice=b.strikeprice
and a.expirationday=b.expirationday;
quit;

data missingdays; set crsp.dsi; keep date; where '3jan1996'd<date<'1jan2023'd; run;
proc sql;
create table missingdays(where=(missing(optdate)))
as select a.date, b.date as optdate, intnx('month',a.date,0,'E') as monthend
from missingdays a left join (select distinct date from selected_pairs where not missing(callprice) and not missing(putprice)) b 
on a.date=b.date;
quit; 
proc sort data=missingdays; by monthend date; run;
proc sort data=missingdays nodupkey; by monthend ; run;

proc sql;
create table selected_pairs
as select a.*, b.date as maxdate
from selected_pairs a left join missingdays b 
on a.monthend=b.monthend;
quit;
data selected_pairs(where=(date<maxdate)); set selected_pairs; if missing(maxdate) then maxdate=intnx('month',date,1,'E');run;
proc sort data= selected_pairs; by date; run;


proc sort data=options(where=(not missing(calldelta) and  expirationday=exp30 and calldelta>=.4 and 
calldelta<=.6 and expirationday=exp30 and (call_open>0 or call_volume>0) and ( put_open>0 or put_volume>0) )) out=chosenopt;
    by Date ExpirationDay moneyness;
run;
proc sort data=chosenopt nodupkey; by Date ExpirationDay; run;

proc sql;
create table chosenopt3
as select a.*
from chosenopt a, missingdays b 
where a.date=b.date;
quit;

proc sql;
create table selected_pairs_missing
as select a.*, b.calldelta as inicalldelta, b.putdelta as iniputdelta, b.date as resetday
from options a, chosenopt3 b 
where a.date>=b.date
and a.monthend=b.monthend
and a.strikeprice=b.strikeprice
and a.expirationday=b.expirationday;
quit;

data selected_pairs; set selected_pairs selected_pairs_missing; if date=resetday then reset=1; else reset=0; run;



proc sql;
create table dates 
as select distinct date 
from selected_pairs
order by date;
run;

data dates; set dates ; where date>='1jan1996'd; keep date lagdate; lagdate=lag(date); run;

data selected_pairs2; set selected_pairs; 
callposition=-iniputdelta;
putposition=inicalldelta;
run;

proc sql;
create table  selected_pairs2
as select a.*, a.callposition*(b.callprice-a.callprice)+a.putposition*(b.putprice-a.putprice) as straddlepl
from selected_pairs2 a left join dates c 
on a.date=c.lagdate
left join options b 
on a.strikeprice=b.strikeprice
and a.expirationday=b.expirationday
and c.date=b.date;
quit;

proc sql;
create table selected_pairs2
as select a.*, b.spindx as nextstockprice
from selected_pairs2 a left join dates c 
on a.date=c.lagdate
left join crspa.dsp500(keep=caldt spindx where=(caldt>'1jan1996'd)) b
on c.date=b.caldt;
quit;

proc sql;
create table selected_pairs2
as select a.*, b.reset as nextreset
from selected_pairs2 a left join dates c 
on a.date=c.lagdate
left join selected_pairs2(keep=date reset) b
on c.date=b.date;
quit;

data selected_pairs2; set selected_pairs2; 
*or (nextreset=1 and abs(nextstockprice/strikeprice-1)>.025);
if missing(straddlepl)  then do;
   if nextstockprice>strikeprice then straddlepl=callposition*(nextstockprice-strikeprice-callprice)+putposition*(-putprice);
   else straddlepl=callposition*(-callprice)+putposition*(strikeprice-nextstockprice-putprice);
end;
run;

proc sql;
create table selected_pairs2
as select a.*, b.rf as RiskFreeRate
from selected_pairs2 a left join ff.factors_daily b 
on a.date=b.date;
quit;
proc sql;
create table selected_pairs2(where=(not missing(straddlepl)))
as select a.*, b.ret as StockReturn
from selected_pairs2 a left join spy b 
on a.date=b.date;
quit;

proc sort data=selected_pairs2; by date; run;
data storage.dhstraddlereturns;
    set selected_pairs2(keep=date sprd callposition putposition straddlepl CallDelta StrikePrice PutDelta CallPrice PutPrice RiskFreeRate ExpirationDay Reset StockPrice StockReturn);
    by Date;
    retain TotalCost PreStockPosition Debt PreCallPrice PrePutPrice PreStockPrice Prestraddlepl;
    /* Initialization on the first day */
    if _N_ = 1 then do;
        /* Identify closest-to-the-money options with shortest expiration */     
        StockPosition = -(CallDelta*callposition + PutDelta*putposition); /* Ensure delta-neutrality */
        PreStockPosition=StockPosition;   
        TotalCost = CallPrice*callposition + PutPrice*putposition +StockPosition*StockPrice;
        Debt=TotalCost;
        PreCallPrice=CallPrice;
        PrePutPrice=PutPrice;
        PreStockPrice=StockPrice;
        PreStraddlePl=StraddlePL;
    end;
    else if Reset=1 then do;
        Interest = Debt * RiskFreeRate;
        StockPL = PreStockPosition * PreStockPrice* StockReturn;
        DailyReturn = (PreStraddlePL + StockPL - Interest) / TotalCost;
        
        StockPosition = -(CallDelta*callposition + PutDelta*putposition); /* Ensure delta-neutrality */
        PreStockPosition=StockPosition;   
        TotalCost = CallPrice*callposition + PutPrice*putposition +StockPosition*StockPrice;
        Debt=TotalCost;
        PreCallPrice=CallPrice;
        PrePutPrice=PutPrice;
        PreStockPrice=StockPrice;
        PreStraddlePl=StraddlePL;

    end;
    
    else do;
        /* Calculate daily returns assuming zero-cost financing */
        Interest = Debt * RiskFreeRate;
        StockPL = PreStockPosition * PreStockPrice* StockReturn;
        
        /* Total daily return */
        DailyReturn = (PreStraddlePL + StockPL - Interest) / TotalCost;

        /* Update delta-neutral stock position */
        StockPosition = -(CallDelta*callposition + PutDelta*putposition);
        Debt=Debt+Interest+(StockPosition-PreStockPosition)*StockPrice;
        PreStockPosition=StockPosition;  
        TotalCost=TotalCost*(1+DailyReturn);
        PreStraddlePl=StraddlePL;
    end;
    prestrike=lag(strikeprice);
    preexpiration=lag(expirationday);
    format expirationday yymmdd10.;
    stradret=dailyreturn;
    keep Date  stradret;
run;
* reset sprd prestrike preexpiration StockPosition TotalCost Debt StockPrice StockReturn StrikePrice CallPrice PutPrice Reset ExpirationDay;
%mend;

/*
proc means data=storage.dhstraddlereturns(where=(date>'1jan2001'd)); var dailyreturn; run;
data tmp; set storage.dhstraddlereturns; keep date reset dailyret; run;

proc sql;
create table tmp 
as select a.*, b.sprd as closesprd
from straddle_calc(where=(reset=1)) a left join options b 
on a.prestrike=b.strikeprice
and a.preexpiration=b.expirationday
and a.date=b.date;
quit;
data tmp; set tmp; if missing(closesprd) then closesprd=0; run;
proc means data=tmp(where=('1jan1996'd<date<'1jan2005'd)); var closesprd sprd; run;

data tmp; 
set straddle_calc;
monthend=intnx('month',date,0,'E');
run;
proc sql;
create table tmp
as select distinct monthend, exp(sum(log(1+dailyreturn)))-1 as ret
from tmp 
group by monthend;
quit;
proc means data=tmp; var ret; run;


proc sql;
create table tmp
as select a.*, b.dvix, b.mktrf
from storage.dhstraddlereturns a left join storage.vixfactorday1 b 
on a.date=b.futdate;
quit;

proc reg data=tmp(where=(date<'1jan2001'd)); 
model dailyreturn=dvix mktrf;
run;

proc means data=tmp; var res ;run;


data tmp; 
set straddle_calc;
monthend=intnx('month',date,0,'E');
run;
proc sql;
create table tmp
as select distinct monthend, exp(sum(log(1+dailyreturn)))-1 as ret
from tmp 
group by monthend;
quit;

proc sql;
create table cboe
as  select distinct date, vix, vxo from cboe.cboe;
quit;

data cboe; set cboe; monthend=intnx('month',date,0,'E');
if date<'22sep2003'd then vix=vxo; 
run;

proc sort data=cboe; by monthend descending date; run;
proc sort data=cboe out=cboem nodupkey; by monthend; run;

data cboem; set cboem;  lagvix=lag(vix); lagvix2=lag2(vix); date=monthend; keep date vix lagvix lagvix2; run;

proc reg data=cboem  noprint;
model vix=lagvix;
OUTPUT OUT=storage.vixres R=vixres ;
run;

data spret;
set crspa.dsp500;
monthend=intnx('month',caldt,0,'E');
retsqr=sprtrn**2;
keep monthend date retsqr;
run;
proc sort data=spret; by monthend; run;
proc means data=spret noprint; by monthend; var retsqr; output out=rvmonth sum=rv; run;
data rvmonth; set rvmonth; 
rv=rv*10000/_freq_*252;
lagrv=lag(rv); run;

proc sql;
create table cboem
as select a.*, b.rv, b.lagrv, a.lagvix**2 as lagvixsqr
from cboem a left join rvmonth b
on a.date=b.monthend;
quit;

proc reg data=cboem  noprint;
model rv=lagvixsqr lagrv;
OUTPUT OUT=storage.rvres R=rvres ;
run;

proc sql;
create table tmp 
as select a.*, b.vixres, b.vix-b.lagvix as dvix
from tmp a left join storage.vixres b 
on a.monthend=b.date;
quit;
proc sql;
create table tmp 
as select a.*, b.rvres
from tmp a left join storage.rvres b 
on a.monthend=b.date;
quit;

proc sql;
create table tmp 
as select a.*, b.mktrf 
from tmp a left join ff.factors_monthly(where=(date>'1jan1996'd)) b 
on intck('month',a.monthend,b.date)=0;
quit;

proc reg data=tmp; 
model ret=rvres mktrf;
run;
*/
