/*  Use the python code to select columns
import pandas as pd
df = pd.read_csv("/scratch/ou/wangtong/signed_predictors_dl_wide.csv", 
usecols=["permno", "yyyymm", "NOA","OScore","CompEquIss","Accruals","Mom12m","GP","AssetGrowth","Investment"] )
df.to_csv('/home/ou/wangt657/Underreaction to volatility/Data/mispricing_components.csv', index=False)
*/

data WORK.MISP1;
    %let _EFIERR_ = 0; /* set the ERROR detection macro variable */
    infile '/home/ou/wangt657/Underreaction to volatility/Data/mispricing_components.csv' delimiter = ',' MISSOVER DSD lrecl=32767 firstobs=2;
    informat permno 8.;
    informat yyyymm 6.;
    informat Accruals best32.;
    informat AssetGrowth best32.;
    informat CompEquIss best32.;
    informat GP best32.;
    informat Investment best32.;
    informat Mom12m best32.;
    informat NOA best32.;
    informat OScore best32.;
    format permno 8.;
    format yyyymm 6.;
    format Accruals best12.;
    format AssetGrowth best12.;
    format CompEquIss best12.;
    format GP best12.;
    format Investment best12.;
    format Mom12m best12.;
    format NOA best12.;
    format OScore best12.;
    input
        permno
        yyyymm
        Accruals
        AssetGrowth
        CompEquIss
        GP
        Investment
        Mom12m
        NOA
        OScore;
    if _ERROR_ then call symputx('_EFIERR_',1);  /* set ERROR detection macro variable */
run;


proc import dbms=csv datafile="&workpath/Data/FailureProbability.csv" 
out=misp2 replace;run;

proc sql;
create table misp1
as select a.*, b.failureprobability as fp
from misp1 a left join misp2 b 
on a.permno=b.permno
and a.yyyymm=b.yyyymm;
quit;


