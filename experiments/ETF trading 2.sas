PROC IMPORT 
    DATAFILE="/scratch/ou/wangtong/SPYSHO.xlsx"  /* Specifies the path to your text file */
    OUT=spysho                /* Names the new SAS dataset */
    DBMS=xlsx                         /* Specifies the file type (use CSV for comma, TAB for tab, DLM for other delimiters) */
    REPLACE;                         /* Overwrites the dataset if it already exists */
    GETNAMES=YES;                    /* Tells SAS the first row contains variable names */
RUN;

data spysho;
set spysho;
shares_num=input(shares, 12.);
assets_num=input(assets, best32.);
FORMAT assets_num COMMA20.2;
drop shares assets;
run;

proc sort data=spysho; by descending date; run;
data spysho; set spysho; dshares=(lag(shares_num)-(shares_num))/(shares_num); lagdate=lag(date); run;
proc sort data=spysho; by  date; run;
data spysho; set spysho; lagdate=lag(date); run;


proc sort data=cboe.cboe nodupkey out=cboe; by date; run; 
data cboe; set cboe; dvix=vix-lag(vix); dvxo=vxo-lag(vxo); lagdate=lag(date);run;

proc sql;
create table cboe 
as select a.date, a.lagdate, a.dvix, a.dvxo, b.mktrf
from cboe a left join ff.factors_daily b 
on a.date=b.date;
quit;

proc sql;
create table spysho
as select distinct a.*, exp(sum(log(1+b.mktrf)))-1 as mktrf, sum(b.dvix) as dvix, count(b.date) as n
from spysho a left join cboe b 
on b.date<=a.date and b.lagdate>=a.lagdate 
group by a.date;
quit;


data spysho; set spysho; if dvix>0 then dvixp=dvix; else dvixp=0; run;

proc model data=spysho(where=(n<=2));
	   instruments mktrf dvix dvixp;
	   dshares=b0+b1*mktrf+b2*dvix+b3*dvixp;
	   fit dshares/ gmm kernel=(bart,6,0) vardef=n;
	   ods output ParameterEstimates=estimates;
run;	


data dates; set crsp.dsi; where date>'1jan2006'd; n=_n_; keep date n; run;
proc sql;
create table dates as select a.date, b.date as lagdate5
from dates a left join dates b 
on a.n-5=b.n;
quit;


proc sql;
create table etfshow
as select distinct a.date,  count(b.date) as nd, 
 sum(b.dvix) as dvix, exp(sum(log(1+b.mktrf)))-1 as mktrf,
 exp(sum(log(1+b.dshares)))-1 as dshares
from dates a left join spysho(where=(n<=2)) b 
on a.lagdate5<b.date<=a.date
group by  a.date;
quit;


data etfshow; set etfshow; if dvix>0 then dvixp=dvix; else dvixp=0; run;


    proc model data=etfshow(where=(4<=nd<=5));
	   instruments mktrf dvix dvixp;
	   dshares=b0+b1*mktrf+b2*dvix+b3*dvixp;
	   fit dshares/ gmm kernel=(bart,6,0) vardef=n;
	   ods output ParameterEstimates=estimates;
	run;	
	





PROC IMPORT 
    DATAFILE="/scratch/ou/wangtong/ETF_SHO.xlsx"  /* Specifies the path to your text file */
    OUT=etfsho                /* Names the new SAS dataset */
    DBMS=xlsx                         /* Specifies the file type (use CSV for comma, TAB for tab, DLM for other delimiters) */
    REPLACE;                         /* Overwrites the dataset if it already exists */
    GETNAMES=YES;                    /* Tells SAS the first row contains variable names */
RUN;

data spysho2; set etfsho; where ticker="SPY"; run;
proc sort data=spysho2; by date; run;
data spysho2; set  spysho2; dshares=(shrout-lag(shrout))/lag(shrout); lagdate=lag(date); run;

proc sql;
create table tmp
as select a.*, b.dshares as blmd
from spysho a left join spysho2 b 
on a.date=b.date
and a.lagdate=b.lagdate;
quit;

proc corr data=tmp; var dshares blmd; run;

data tmp; set tmp; diff=dshares-blmd; run;
proc sort data=tmp; by diff; run;







options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;
%crspmerge(s=m,start=1jan2000,end=31Dec2021,sfvars=permno date prc,
sevars=exchcd shrcd shrout ncusip ticker);

data etf;
set crsp_m; 
where shrcd=73 and exchcd in (1 2 3 4);
size=abs(prc*shrout);
run;

/*-----------------------------------------------------------
  %topN_share
  Inputs:
    dsin    = input dataset with monthly stock observations
    datevar = SAS date variable (month-end date)
    sizevar = market cap variable
    n       = number of top stocks to include each month
    out     = output dataset (default: work.topN_share)

  Output columns in &out:
    &datevar      - month-end date
    total_mcap    - total market cap that month
    topN_mcap     - sum of market cap of top N stocks that month
    pct_topN      - percentage share = 100 * topN_mcap / total_mcap
-----------------------------------------------------------*/
%macro topN_share(dsin=, datevar=date, sizevar=size, n=10, out=work.topN_share);

  /* 1) Total market cap per month */
  proc summary data=&dsin nway;
    class &datevar;
    var &sizevar;
    output out=_totals(drop=_type_ _freq_) sum(&sizevar)=total_mcap;
  run;

  /* 2) Sort by month and descending size */
  proc sort data=&dsin out=_sorted;
    by &datevar descending &sizevar;
  run;

  /* 3) Accumulate top N market cap within each month */
  data _topn(keep=&datevar topN_mcap);
    set _sorted;
    by &datevar;

    size_clean = coalesce(&sizevar, 0);

    retain rank_in_month cum_top;
    if first.&datevar then do;
      rank_in_month = 0;
      cum_top       = 0;
    end;

    rank_in_month + 1;
    if rank_in_month <= &n then cum_top + size_clean;

    if last.&datevar then do;
      topN_mcap = cum_top;
      output;
    end;
  run;

  /* Ensure BY-order before merge */
  proc sort data=_topn; by &datevar; run;
  proc sort data=_totals; by &datevar; run;

  /* 4) Merge and compute percentage */
  data &out;
    merge _totals _topn;
    by &datevar;
    if total_mcap > 0 then pct_topN = (topN_mcap / total_mcap);
    else pct_topN = .;
    format pct_topN percent8.2;
  run;

  /* 5) Clean up */
  proc datasets lib=work nolist; delete _totals _sorted _topn; quit;

%mend;

/* Example */
%topN_share(dsin=work.etf, datevar=date, sizevar=size, n=80, out=work.top10_share);

data tmp;
set
crspq.fund_summary2;
keep ticker ncusip lipper_obj_cd caldt;
run;

proc sql;
create table etf
as select a.*, b.lipper_obj_cd ,substr(b.ncusip,1,8) as ncusip2
from etf a left join tmp b 
on a.ticker=b.ticker
and intck('qtr',b.caldt,a.date)=0;
quit;

data mktetf; 
set etf;
where ncusip=ncusip2 and lipper_obj_cd in ("CA" "EI" "G" "GI" "MC" "MR" "SG" "SP" "BM" "CG" "CS" "FS" "H" "ID" "NR" "RE" "TK" "TL" "S" "UT");
run;

%topN_share(dsin=work.mktetf, datevar=date, sizevar=size, n=60, out=work.top10_share);

data indetf; 
set etf;
where ncusip=ncusip2 and lipper_obj_cd in ("BM" "CG" "CS" "FS" "H" "ID" "NR" "RE" "TK" "TL" "S" "UT");
run;

%topN_share(dsin=work.indetf, datevar=date, sizevar=size, n=40, out=work.top10_share);




