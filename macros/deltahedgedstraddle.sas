/* Step 1: Input data */
data options;
    input Date :yymmdd10. StockPrice CallPrice PutPrice StrikePrice ExpirationDay RiskFreeRate 
          CallDelta PutDelta CallVega PutVega;
    format Date yymmdd10.;
    datalines;
/* Sample Data: Date | StockPrice | CallPrice | PutPrice | StrikePrice | ExpirationDay | RiskFreeRate | CallDelta | PutDelta | CallVega | PutVega */
2024-06-01 100 5 4 100 2024-06-15 0.02 0.55 -0.45 0.10 0.12
2024-06-02 101 6 3.8 100 2024-06-15 0.02 0.57 -0.43 0.095 0.11
/* Add more sample rows */
;
run;

/* Step 2: Prepare and initialize necessary variables */
data straddle_calc;
    set options;
    by Date;
    retain CallCost PutCost TotalCost StraddleVega StartVega AverageVega StockPosition PreStockPosition PrevStockPrice Debt;
    /* Initialization on the first day */
    if _N_ = 1 then do;
        /* Identify closest-to-the-money options with shortest expiration */
        CallCost = CallPrice;
        PutCost  = PutPrice;
        TotalCost = CallCost + PutCost;
        Debt=TotalCost;
        StraddleVega = (CallVega + PutVega) / 2;
        StartVega = StraddleVega;
        StockPosition = -(CallDelta + PutDelta) * 0.5; /* Ensure delta-neutrality */
        PrevStockPrice = StockPrice;
        PreStockPosition=StockPosition;      
    end;
    else do;
        /* Calculate daily returns assuming zero-cost financing */
        Interest = Debt * RiskFreeRate / 365;
        StraddleValue = CallPrice + PutPrice;
        StockReturn = StockPosition * (StockPrice - PrevStockPrice);

        /* Total daily return */
        DailyReturn = (StraddleValue - TotalCost + StockReturn - Interest) / TotalCost;

        /* Monitor Vega decay */
        StraddleVega = (CallVega + PutVega) / 2;

        /* If Vega falls to half of the initial value, reset */
        if StraddleVega <= 0.5 * StartVega then do;
            CallCost = CallPrice;
            PutCost  = PutPrice;
            TotalCost = CallCost + PutCost;
            StraddleVega = (CallVega + PutVega) / 2;
            StartVega = StraddleVega;
        end;

        /* Update delta-neutral stock position */
        StockPosition = -(CallDelta + PutDelta) * 0.5;
        Debt=Debt+Interest+(StockPosition-StockPositionPre)*StockPrice;
        PrevStockPrice = StockPrice;
    end;

    keep Date DailyReturn StraddleVega AverageVega StockPosition;
run;

/* Step 3: Output daily return results */
proc print data=straddle_calc;
    title 'Daily Return of Delta-Neutral Straddles';
run;

/* Step 4: Summarize results */
proc means data=straddle_calc mean stddev;
    var DailyReturn;
    title 'Summary Statistics for Daily Returns';
run;
