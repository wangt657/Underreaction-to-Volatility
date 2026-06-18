options nocenter number ps=70 ls=150 mprint notes;
options dlcreatedir;

/*** USER SETTINGS ***/
%let outdir       = /scratch/ou/wangtong; 
/*%sysfunc(pathname(WORK));*/  /* change to permanent folder if desired */
%let minTradeDays = 60;
%let startYear    = 2015;
%let endYear      = 2025;

%let nSweeps      = 1000;
%let nDrop        = 200;
%let seed         = 1234;

/*** LIBNAMES ***/
libname out  "&outdir";
libname temp "&outdir";

proc datasets lib=temp nolist;
  delete exch splits dsi dsf1 dsf2 pys dsf dsf0 daterange _prcbase _prcstats _pys_sorted pys_filt;
quit;

/*** CRSP LIBNAME (WRDS users: set to your CRSP location; some WRDS setups predefine CRSP) ***/
/* Example WRDS-style (adjust as needed):
libname crsp "/wrds/crsp/sasdata/a_stock";
*/
%put NOTE: Ensure libname CRSP is assigned to the CRSP SAS library containing DSF/DSENAMES/DSI.;

/* --- WRDS-safe Hasbrouck library install (patches libname THIS ".") --- */
%let imldir = %sysfunc(pathname(WORK));   /* writable */
libname this "&imldir";

filename rg_raw "&imldir/RollGibbsLibrary02_raw.sas";
filename rg_fix "&imldir/RollGibbsLibrary02_fix.sas";

/* Download */
proc http
  url="https://pages.stern.nyu.edu/~jh4/Research/GibbsCurrent/Programs/RollGibbsLibrary02.sas"
  method="GET"
  out=rg_raw;
run;

/* Patch: force ANY libname THIS assignment to point to &imldir */
data _null_;
  infile rg_raw lrecl=32767 truncover;
  file   rg_fix lrecl=32767;
  length line $32767;
  input;
  line = _infile_;

  /* If the line assigns libname this ..., override it */
  if prxmatch('/^\s*libname\s+this\b/i', line) then
    line = cats('libname this "', symget('imldir'), '"; /* patched for WRDS */');

  put line;
run;

/* Confirm the patched file contains the correct libname THIS line */
data _null_;
  infile rg_fix lrecl=32767 truncover;
  input;
  if prxmatch('/^\s*libname\s+this\b/i', _infile_) then do;
    put "PATCHED LINE: " _infile_;
    stop;
  end;
run;
/* Compile IML modules into THIS.IMLSTOR */
%include rg_fix;

/* Sanity check */
proc datasets lib=this;
quit;



/*** 2) Build CRSP daily sample with split/exchange-change breaks (Hasbrouck driver logic) ***/

/* Exchange-change intervals (from DSENAMES) */
data temp.exch;
  set crsp.dsenames (rename=(exchcd=exchcd0));
  by permno notsorted exchcd0;
  retain startDate exchcd;
  if first.exchcd0 then do; startDate=namedt; exchcd=exchcd0; end;
  if last.exchcd0 then do;
    endDate=nameendt;
    year = year(startDate);
    output;
    keep permno year startDate endDate exchcd shrcd;
    format startDate endDate date9.;
  end;
run;

/* Identify splits by big jumps in CFACPR (Hasbrouck uses 20% threshold) */
data temp.splits;
  set crsp.dsf;
  by permno notsorted cfacpr;
  year   = year(date);
  cfacpr0 = lag(cfacpr);
  if first.permno then cfacpr0=.;
  r = cfacpr/cfacpr0;
  if r>1.20 or r<0.8 then output;
  keep permno year date cfacpr;
run;

/* Market index cumulative log-return pm from DSI (Hasbrouck uses vwretd) */
proc sort data=crsp.dsi out=temp.dsi0;
  by date;
run;

data temp.dsi;
  set temp.dsi0;
  logret = log(1+vwretd);
  retain pm 0;

  if vwretd = . then do;
    /* keep pm unchanged; still output if you want */
    output;
  end;
  else do;
    pm = sum(pm, logret);
    output;
  end;

  keep date vwretd pm;
run;

/* Base DSF with year */
data temp.dsf_year / view=temp.dsf_year;
  set crsp.dsf;
  year = year(date);
run;

/* Merge in exchange changes + splits; create kSample segments within year */
data temp.dsf0;
  merge temp.dsf_year (in=in1)
        temp.exch (in=in2 rename=(startDate=date exchcd=exchcd0 shrcd=shrcd0))
        temp.splits(in=in3 keep=permno year date);
  by permno year date;

  retain kSample exchcd shrcd;

  if first.year then kSample=1;
  if first.permno then do; exchcd=.; shrcd=.; end;

  if in2 then do; exchcd=exchcd0; shrcd=shrcd0; end;

  /* break sample if exchange changes or split occurs within the year */
  if not first.year and (in2 or in3) then kSample=kSample+1;

  TradeDay = (prc>0); /* CRSP convention: negative prc often indicates midpoint/quote */

  if in1 then output;
  keep permno year kSample date prc cfacpr exchcd shrcd ret retx TradeDay;
run;

/* Add first/last date per permno-year-kSample */
proc sort data=temp.dsf0;
  by permno year kSample date;
run;

data temp.dateRange;
  set temp.dsf0;
  by permno year kSample;
  retain firstDate;
  if first.kSample then firstDate=date;
  if last.kSample then do;
    lastDate=date;
    output;
  end;
  keep permno year kSample firstDate lastDate;
  format firstDate lastDate date9.;
run;

data temp.dsf0;
  merge temp.dsf0 temp.dateRange;
  by permno year kSample;
run;

/* Merge in pm (market cumulative log return) by date */
proc sql;
  create table temp.dsf1 as
  select a.*, b.pm
  from temp.dsf0 as a, temp.dsi as b
  where a.date=b.date
  order by permno, year, date;
quit;

/* Construct log-price path p and initialize q (trade direction) as in Hasbrouck driver */
data temp.dsf2;
  set temp.dsf1;
  by permno;

  retain p 0;
  prcLast = lag(prc);
  if first.permno then do; p=0; prcLast=.; end;

  /* cumulative log-price from daily returns */
  p = sum(p, log(1+ret));

  /* initialize q:
     - if prc<0 => treat as non-trade midpoint => q=0
     - else q = sign change in abs(prc), defaulting to +1 if dp missing/zero
  */
  dp = abs(prc) - abs(prcLast);

  q = 1;
  if prc<0 then q=0;
  else do;
    q = sign(dp);
    if dp=. or dp=0 then q=1;
  end;

  if p^=. and pm^=. and q^=. then output;
run;

/* Count trading days per sample */
proc means data=temp.dsf2 noprint;
  var TradeDay;
  output sum=nTradeDays out=temp.pys(drop=_type_ rename=(_freq_=nDays));
  id exchcd shrcd cfacpr firstDate lastDate;
  by permno year kSample;
run;

/* Keep only what IML needs */
data temp.dsf(index=(pys=(permno year kSample)));
  set temp.dsf2;
  keep permno year kSample p pm q;
run;


/**************************************************************************************
STEP 3 (UPDATED): Run Hasbrouck/Generalized Roll Gibbs to estimate stock-level cost c
Using Step 2 outputs:
  - temp.dsf   : permno year kSample p pm q   (indexed on permno year kSample)  :contentReference[oaicite:5]{index=5}
  - temp.pys   : segment metadata incl shrcd exchcd firstDate lastDate nTradeDays :contentReference[oaicite:6]{index=6}
  - temp.dsf0  : daily file incl prc TradeDay etc for price screens              :contentReference[oaicite:7]{index=7}

Requires Step 1:
  - this.imlstor : IML item store containing RollGibbsBeta etc.
**************************************************************************************/
%macro gibbs_tc_step3(
    /* Date range (SAS date literals) */
    startDate='01JAN1972'd,
    endDate  ='31DEC2021'd,

    /* Universe filters (blank => no filter) */
    shrcdList=10 11,
    exchcdList=1 2 3,

    /* Segment quality */
    minTradeDays=60,

    /* Price screen (blank minAbsPrc => no price screen) */
    minAbsPrc=5,
    prcScreenOn=MEDIAN,     /* MEDIAN or MIN */

    /* Gibbs controls */
    nSweeps=1000,
    nDrop=200,
    seed=1234,

    /* Input datasets from Step 2 */
    dsf0=temp.dsf0,         /* must include permno year kSample date prc */
    pys =temp.pys,          /* must include permno year kSample shrcd exchcd firstDate lastDate nTradeDays */
    dsf =temp.dsf,          /* must include permno year kSample p pm q */

    /* Output */
    outlib=out,
    outds =crsp_gibbs_effective_costs
);

  %local prcVar;
  %let prcVar = absprc_med;
  %if %upcase(&prcScreenOn)=MIN %then %let prcVar = absprc_min;

  /***** 3.1 Price stats (abs(prc)) within each permno-year-kSample *****/
  data temp._prcbase;
    set &dsf0(keep=permno year kSample date prc);
    if date < &startDate or date > &endDate then delete;
    if prc <= 0 then delete;
    absprc = abs(prc);
  run;

  proc summary data=temp._prcbase nway;
    class permno year kSample;
    var absprc;
    output out=temp._prcstats(drop=_type_ _freq_)
           min    = absprc_min
           median = absprc_med;
  run;

  /***** 3.2 Filter segments *****/
  proc sort data=&pys out=temp._pys_sorted;
    by permno year kSample;
  run;

  proc sort data=temp._prcstats;
    by permno year kSample;
  run;

  data temp.pys_filt;
    merge temp._pys_sorted(in=a) temp._prcstats(in=b);
    by permno year kSample;
    if a;

    /* segments fully inside [startDate,endDate] */
    if firstDate < &startDate then delete;
    if lastDate  > &endDate   then delete;

    if nTradeDays < &minTradeDays then delete;

    %if %length(&shrcdList) %then %do;
      if shrcd not in (&shrcdList) then delete;
    %end;

    %if %length(&exchcdList) %then %do;
      if exchcd not in (&exchcdList) then delete;
    %end;

    %if %length(&minAbsPrc) %then %do;
      if missing(&prcVar) then delete;
      if &prcVar < &minAbsPrc then delete;
    %end;
  run;

  proc sql;
    select count(*) as n_segments_kept from temp.pys_filt;
  quit;

  /***** 3.3 Run Gibbs in IML *****/
options nonotes;
proc datasets lib=&outlib nolist;
  delete gibbsOut;
quit;
proc datasets lib=&outlib nolist;
  delete gibbsOut &outds;
quit;
proc iml;
  call randseed(&seed);

  reset storage=this.imlstor;
  load;

  /* RAND() shim for WRDS IML (Hasbrouck calls RAND("uniform") etc.) */
  start RAND(dist);
    d = upcase(trim(left(dist)));
    x = j(1,1,.);

    if d = "UNIFORM" then call randgen(x, "Uniform");
    else if d = "NORMAL" then call randgen(x, "Normal");
    else do;
      print "Unsupported RAND distribution:" dist;
      stop;
    end;

    return(x);
  finish;

    use temp.pys_filt;
      read all var {permno year kSample} into sample;
    close temp.pys_filt;

    nSamples = nrow(sample);
    print "Number of segments to run =" nSamples;

    outSet   = j(1,7,.);
    varnames = {'permno','year','kSample','c','beta','varu','sdu'};
    create &outlib..gibbsOut from outSet [colname=varnames];

    do iSample=1 to nSamples;
      thisPermno  = sample[iSample,1];
      thisYear    = sample[iSample,2];
      thisKSample = sample[iSample,3];

      if mod(iSample,500)=1 then do;
        t = time(); ctime = putn(t,'time.');
        print ctime iSample "/" nSamples thisPermno thisYear thisKSample;
      end;

      use &dsf where(permno=thisPermno & year=thisYear & kSample=thisKSample);
        read all var {p pm q} into x;
      close &dsf;

      if nrow(x) < 5 then continue;

      nSweeps = &nSweeps;
      nDrop   = &nDrop;

      regDraw  = 1;
      varuDraw = 1;
      qDraw    = 1;

      call RollGibbsBeta(parmOut,
                         x[,1], x[,2], x[,3],
                         nSweeps, regDraw, varuDraw, qDraw,
                         0,0,0,0);

      /* parmOut columns: (c, beta, varu) */
      p2 = parmOut[(nDrop+1):nSweeps,];
      p2 = p2 || sqrt(p2[,3]);            /* add sdu */
      pm = p2[+,] / (nSweeps-nDrop);      /* 1x4: c beta varu sdu */

      outSet = thisPermno || thisYear || thisKSample || pm;  /* 1x7 */
      append from outSet;
    end;

    close &outlib..gibbsOut;
  quit;
  options notes;

  /***** 3.4 Merge + conversions *****/
  proc sort data=&outlib..gibbsOut;   by permno year kSample; run;
  proc sort data=temp.pys_filt;       by permno year kSample; run;

  data &outlib..&outds;
    merge &outlib..gibbsOut(in=a) temp.pys_filt(in=b);
    by permno year kSample;
    if a;

    tc_oneway_pct  = 100*(exp(c)-1);
    tc_spread_pct  = 100*(exp(c)-exp(-c));

    tc_oneway_bps  = 10000*(exp(c)-1);
    tc_spread_bps  = 10000*(exp(c)-exp(-c));
  run;

%mend;


%gibbs_tc_step3(
  startDate='01JAN2015'd,
  endDate  ='31DEC2025'd,
  shrcdList=10 11,
  exchcdList=1 2 3,
  minAbsPrc=1,
  prcScreenOn=MEDIAN,
  minTradeDays=60,
  nSweeps=1000,
  nDrop=200,
  seed=1234,
  outlib=out,
  outds=tc_2015_2025
);