libname storage '/scratch/ou/wangtong';
%let vegabound=0;
%let start=1jan1986;
%let end=31dec2022;

options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;

%crspmerge(s=d,start=&START,end=&END,sfvars=permno date bid ask,
sevars=exchcd shrcd ticker,filters=permno in (84398));
proc sort data=crsp_d; by date; run;
data spy; set crsp_d; keep date ret; ret=(bid+ask)/(lag(bid)+lag(ask))-1; run;
proc sql;
create table spy
as select a.*, b.qret
from spy a left join storage.spy b
on a.date=b.date;
quit;
data spy; set spy; if not missing(qret) then ret=qret; run;

data options(rename=(strike=StrikePrice expdate=ExpirationDay call_vega=CallVega 
put_vega=PutVega call_delta=CallDelta put_delta=PutDelta));
set storage.spxprc;
where intck('month',date,expdate)<=1 and date<'1jan2023'd;
CallPrice=mean(call_bid, call_ask);
PutPrice=mean(put_bid,put_ask);

keep date strike expdate call_vega call_delta put_vega put_delta callprice putprice;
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
from options(where=(not missing(callprice) and not missing(putprice))) a left join crspa.dsp500(where=(caldt>='1jan1996'd)) b
on a.date=b.caldt;
quit;

/* Step 2: Identify closest-to-money and shortest-expiration options per day */

proc sql;
create table exp30
as select distinct date, expirationday, abs(expirationday-date-60) as diff30
from options(keep=date expirationday);
quit;
proc sort data=exp30; by date diff30; run;
proc sort data=exp30 nodupkey; by date; run;

proc sql;
create table options
as select a.*, b.expirationday as exp30
from options a left join exp30 b 
on a.date=b.date;
quit;


proc sort data=options(where=(expirationday=exp30)) out=tmp;
    by Date ExpirationDay moneyness;
run;
proc sort data=tmp nodupkey; by Date ExpirationDay; run;

proc sql;
create table options
as select a.*, a.ExpirationDay-a.date as T, b.StrikePrice as NewStrike, b.ExpirationDay as NewExpirationDay, 
b.CallPrice as NewCallPrice, b.PutPrice as NewPutPrice,
b.CallDelta as NewCallDelta, b.PutDelta as NewPutDelta, b.CallVega as NewCallVega, b.PutVega as NewPutVega
from options a left join tmp b 
on a.date=b.date;
quit;


proc sort data=options;
    by Date ExpirationDay moneyness;
run;
data options; set options; if missing(CallVega) then CallVega=0; if missing(PutVega) then PutVega=0; run;

/* Step 3: Construct one observation per day */
data selected_pairs;
    set options;
    by Date;
    retain SelectedStrike SelectedExpirationDay StartVega PairSwitch daypre dayind inicalldelta iniputdelta;
    Reset=0;
    /* Initialization */
    if _n_=1 then do; dayind=1; daypre=date; end;
    /* Identify closest-to-expiration, closest-to-money option pair on the first day */
    if dayind = 1 and date=daypre then do;
        if missing(SelectedStrike) and ExpirationDay=exp30 then do;
        SelectedStrike = StrikePrice;
        SelectedExpirationDay = ExpirationDay;
        StartVega = (CallVega + PutVega) / 2;
        IniCallDelta=CallDelta;
        IniPutDelta=PutDelta;
        Reset=1;
        output;
        end;
    end;
    
    else if first.Date then do;
        dayind=dayind+1;
   
        if StrikePrice=SelectedStrike and ExpirationDay=SelectedExpirationDay then do;
            PairSwitch=0;
            if (CallVega + PutVega)/2 < &vegabound*StartVega or month(date)^=month(daypre) then do;           
                 StrikePrice=NewStrike;
                 ExpirationDay=NewExpirationDay;
                 CallPrice=NewCallPrice;
                 PutPrice=NewPutPrice;
                 CallDelta=NewCallDelta;
                 PutDelta=NewPutDelta;
                 CallVega=NewCallVega;
                 PutVega=NewPutVega;
                 T=NewExpirationDay-date;
                 SelectedStrike = StrikePrice;
                 SelectedExpirationDay = ExpirationDay;
                 StartVega=(CallVega + PutVega)/2; 
                  IniCallDelta=CallDelta;
                  IniPutDelta=PutDelta;
                       
                 Reset=1;
            end;
            daypre=date;
            output;
        end;

        else PairSwitch=1;
   end;

   else do;
        If PairSwitch=1 then do;
            if StrikePrice=SelectedStrike and ExpirationDay=SelectedExpirationDay then do;
               PairSwitch=0;
               if (CallVega + PutVega)/2 <  &vegabound*StartVega   or  month(date)^=month(daypre)  then do;           
                 StrikePrice=NewStrike;
                 ExpirationDay=NewExpirationDay;
                 CallPrice=NewCallPrice;
                 PutPrice=NewPutPrice;
                 CallDelta=NewCallDelta;
                 PutDelta=NewPutDelta;
                 CallVega=NewCallVega;
                 PutVega=NewPutVega;
                 T=NewExpirationDay-date;
                 SelectedStrike = StrikePrice;
                 SelectedExpirationDay = ExpirationDay;
                 StartVega=(CallVega + PutVega)/2; 
                 IniCallDelta=CallDelta;
                 IniPutDelta=PutDelta;
                 
                 Reset=1;
               end;
                    daypre=date;
               output;               
            end;
         end;
     end;
     if last.date and PairSwitch=1 then do;
                 StrikePrice=NewStrike;
                 ExpirationDay=NewExpirationDay;
                 CallPrice=NewCallPrice;
                 PutPrice=NewPutPrice;
                 CallDelta=NewCallDelta;
                 PutDelta=NewPutDelta;
                 CallVega=NewCallVega;
                 PutVega=NewPutVega;
                 T=NewExpirationDay-date;
                 SelectedStrike = StrikePrice;
                 SelectedExpirationDay = ExpirationDay;
                 StartVega=(CallVega + PutVega)/2; 
                 IniCallDelta=CallDelta;
                 IniPutDelta=PutDelta;            
                 Reset=1;
                 output;
     end;

run;
/*
data tmp; set crsp.dsi; keep date; where '1jan2023'd>date>='1jan1996'd; run;
proc sql;
create table tmp
as select a.date, b.*
from tmp a left join selected_pairs b 
on a.date=b.date;
quit;
data tmp2; set tmp; where missing(strikeprice); run;
proc sql;
create table tmp2
as select a.date, b.*
from tmp2 a left join options b 
on a.date=b.date;
quit;
*/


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
as select a.*, b.rf as RiskFreeRate
from selected_pairs2 a left join ff.factors_daily b 
on a.date=b.date;
quit;
proc sql;
create table selected_pairs2
as select a.*, b.ret as StockReturn
from selected_pairs2 a left join spy b 
on a.date=b.date;
quit;

proc sort data=selected_pairs2; by date; run;
data straddle_calc;
    set selected_pairs2(keep=date callposition putposition straddlepl CallDelta StrikePrice PutDelta CallPrice PutPrice RiskFreeRate ExpirationDay Reset StockPrice StockReturn);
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
        StockPosition = -(CallDelta*callposition + PutDelta*putposition); /* Ensure delta-neutrality */
        PreStockPosition=StockPosition;   
        TotalCost = CallPrice*callposition + PutPrice*putposition +StockPosition*StockPrice;
        Debt=TotalCost;
        PreCallPrice=CallPrice;
        PrePutPrice=PutPrice;
        PreStockPrice=StockPrice;
        PreStraddlePl=StraddlePL;
        Interest = Debt * RiskFreeRate;
        StockPL = PreStockPosition * PreStockPrice* StockReturn;
        DailyReturn = (PreStraddlePL + StockPL - Interest) / TotalCost;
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
    format expirationday yymmdd10.;
    keep Date DailyReturn StockPosition TotalCost Debt StockPrice StockReturn StrikePrice CallPrice PutPrice Reset ExpirationDay;
run;

data tmp;set straddle_calc; where missing(dailyreturn); run;
proc means data=straddle_calc; var dailyreturn; run;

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
from straddle_calc a left join storage.vixfactorday1 b 
on a.date=b.futdate;
quit;

proc reg data=tmp; 
model dailyreturn=dvix mktrf;
run;



