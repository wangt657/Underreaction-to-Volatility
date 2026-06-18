/****************************************************************************************
Stock-level transaction costs via Hasbrouck (Roll Gibbs) — WRDS-safe end-to-end script
- Patches Hasbrouck RollGibbsLibrary02.sas to avoid RAND() (disabled on WRDS IML)
- Builds CRSP daily inputs (Step 2)
- Runs Gibbs per permno-year-kSample with screens (Step 3)
****************************************************************************************/

options nocenter number ps=70 ls=150 mprint notes;
options dlcreatedir;

/*** USER SETTINGS ***/
%let outdir       = /scratch/ou/wangtong;   /* MUST exist + be writable on the machine you run on */
%let startYear    = 2000;
%let endYear      = 2023;

%let minTradeDays = 60;

%let nSweeps      = 1000;
%let nDrop        = 200;
%let seed         = 1234;

/*** Derived global date window for Step 2 extraction ***/
%let startDateGlobal = "01JAN&startYear"d;
%let endDateGlobal   = "31DEC&endYear"d;

/*** LIBNAMES ***/
libname out  "&outdir";
libname temp "&outdir";

/* Optional cleanup of prior intermediates in TEMP (TEMP points to &outdir) */
proc datasets lib=temp nolist;
  delete exch splits dsi0 dsi dsf_base dsf0 daterange dsf1 dsf2 pys dsf
         _prcbase _prcstats _pys_sorted pys_filt;
quit;

/*** CRSP LIBNAME (WRDS users: set to your CRSP location; some WRDS setups predefine CRSP) ***/
/* Example WRDS-style (adjust as needed):
libname crsp "/wrds/crsp/sasdata/a_stock";
*/
%put NOTE: Ensure libname CRSP is assigned to the CRSP SAS library containing DSF/DSENAMES/DSI.;


/****************************************************************************************
STEP 1) Download + patch Hasbrouck library to avoid RAND() (disabled in WRDS SAS/IML)
****************************************************************************************/
%let imldir = %sysfunc(pathname(WORK));   /* writable (WORK is always writable) */
libname this "&imldir";

filename rg_raw "&imldir/RollGibbsLibrary02_raw.sas";
filename rg_fix "&imldir/RollGibbsLibrary02_fix.sas";

/* Download the library */
proc http
  url="https://pages.stern.nyu.edu/~jh4/Research/GibbsCurrent/Programs/RollGibbsLibrary02.sas"
  method="GET"
  out=rg_raw;
run;

/*
Patch strategy:
1) Any "libname this ..." inside the downloaded file is forced to &imldir
2) Replace rand(...) with RandWRDS(...)
3) Ensure RandWRDS always has (dist, a, b) arguments:
   - rand('uniform') -> RandWRDS("uniform", ., .)
   - rand('normal')  -> RandWRDS("normal",  ., .)
   - rand('gamma',x) -> RandWRDS("gamma", x, 1)
4) Inject the IML module RandWRDS immediately after EVERY "proc iml;" token.
   (The Hasbrouck file contains one-line proc iml blocks.)
*/
data _null_;
  infile rg_raw lrecl=32767 truncover;
  file   rg_fix lrecl=32767;

  length line rest $32767;
  length semi 8;

  input;
  line = _infile_;

  /* 1) Force libname THIS to &imldir */
  if prxmatch('/^\s*libname\s+this\b/i', line) then
    line = cats('libname this "', symget("imldir"), '"; /* patched for WRDS */');

  /* 2) Replace rand( ... ) with RandWRDS( ... )  */
  line = prxchange('s/\brand\s*\(/RandWRDS(/i', -1, line);

  /* 3a) RandWRDS('uniform') or RandWRDS("uniform") -> RandWRDS("UNIFORM", ., .) */
  line = prxchange('s/RandWRDS\(\s*([''"])\s*(uniform)\1\s*\)/RandWRDS("UNIFORM", ., .)/i', -1, line);
  line = prxchange('s/RandWRDS\(\s*([''"])\s*(normal)\1\s*\)/RandWRDS("NORMAL",  ., .)/i', -1, line);

  /* 3b) RandWRDS('gamma', x) -> RandWRDS("GAMMA", x, 1) */
  line = prxchange('s/RandWRDS\(\s*([''"])\s*gamma\1\s*,\s*([^,]+?)\s*\)/RandWRDS("GAMMA", \2, 1)/i', -1, line);

/* 4) Inject RandWRDS module right after each "proc iml;" */
if prxmatch('/^\s*proc\s+iml\b/i', line) then do;
  semi = index(line, ';');

  if semi > 0 then do;
    /* Write exactly "proc iml;" (and anything up through the first semicolon) */
    put line $varying32767. semi;

    /* Inject WRDS-safe RandWRDS() wrapper */
    put '/* WRDS PATCH: replace RAND() with RandWRDS() using CALL RANDGEN */';
    put 'start RandWRDS(dist, a, b);';
    put '  d = upcase(strip(dist));';
    put '  x = j(1,1,.);';
    put '  if d="UNIFORM" then call randgen(x,"Uniform");';
    put '  else if d="NORMAL" then do;';
    put '    if a=. & b=. then call randgen(x,"Normal");';
    put '    else if b=. then call randgen(x,"Normal", 0, a);';
    put '    else call randgen(x,"Normal", a, b);';
    put '  end;';
    put '  else if d="GAMMA" then do;';
    put '    if b=. then call randgen(x,"Gamma", a);';
    put '    else call randgen(x,"Gamma", a, b);';
    put '  end;';
    put '  else do;';
    put '    print "RandWRDS: unsupported dist=" d;';
    put '    abort;';
    put '  end;';
    put '  return(x);';
    put 'finish;';

    /* Write any remaining text after the first semicolon on the same line */
    rest = substr(line, semi+1);
    if strip(rest) ne '' then put rest;

    return;
  end;
end;

  put line;
run;

proc datasets lib=this nolist;
  delete imlstor;
quit;
/* Compile IML modules into THIS.IMLSTOR */
%include rg_fix;

/* Verify item store content (this is the correct way; PROC CONTENTS won’t work on IML item stores) */
proc iml;
  reset storage=this.imlstor;
  show storage;
quit;

proc iml;
  reset storage=this.imlstor;
  load module=(RandWRDS);
  print "RandWRDS loaded OK";
quit;
/****************************************************************************************
STEP 2) Build CRSP daily sample with split/exchange-change breaks (Hasbrouck driver logic)
Restricted to &startDateGlobal..&endDateGlobal to avoid huge intermediates
****************************************************************************************/
/****************************************************************************************
STEP 2) Build CRSP daily sample with split/exchange-change breaks (WRDS-safe, windowed)

Outputs used by Step 3:
  - temp.dsf0 : permno year kSample date prc exchcd shrcd ret retx TradeDay firstDate lastDate
  - temp.pys  : permno year kSample exchcd shrcd cfacpr firstDate lastDate nTradeDays (segment metadata)
  - temp.dsf  : permno year kSample p pm q   (indexed on permno year kSample)

Relies on:
  - crsp.dsf, crsp.dsenames, crsp.dsi
  - &startDateGlobal, &endDateGlobal defined as SAS date literals
****************************************************************************************/

/*** 2.1 DSF joined to DSENAMES by interval to get exchcd/shrcd for each DSF date ***/
proc sql;
  create table temp.dsf_base as
  select a.permno,
         a.date,
         year(a.date) as year,
         a.prc,
         a.ret,
         a.retx,
         a.cfacpr,
         b.exchcd,
         b.shrcd
  from crsp.dsf as a
  left join crsp.dsenames as b
    on a.permno = b.permno
   and b.namedt <= a.date
   and a.date   <= b.nameendt
  where &startDateGlobal <= a.date
    and a.date <= &endDateGlobal
  order by permno, year, date;
quit;

/*** 2.2 Market cumulative log return pm from DSI (vwretd), windowed ***/
proc sort data=crsp.dsi(where=(&startDateGlobal <= date <= &endDateGlobal))
          out=temp.dsi0;
  by date;
run;

data temp.dsi;
  set temp.dsi0;
  retain pm 0;
  if vwretd ne . then pm = sum(pm, log(1+vwretd));
  keep date pm;
run;

/*** 2.3 Build segments kSample within year:
         break on exchange-change (exchcd) or split proxy (cfacpr jump) ***/
data temp.dsf0;
  set temp.dsf_base;
  by permno year date;

  retain kSample;

  exchcdLag = lag(exchcd);
  cfacprLag = lag(cfacpr);

	if first.permno then kSample = 1;
	if first.year then do;
	  kSample = 1;
	  exchcdLag = .;
	  cfacprLag = .;
	end;

  /* Split flag: big jumps in CFACPR (20% threshold) */
  split = 0;
  if cfacprLag > 0 and cfacpr > 0 then do;
    r = cfacpr / cfacprLag;
    if r > 1.20 or r < 0.8 then split = 1;
  end;

  /* Exchange change flag */
  exchchg = 0;
  if exchcdLag ne . and exchcd ne . and exchcd ne exchcdLag then exchchg = 1;

  /* Break segment inside year */
  if not first.year and (split or exchchg) then kSample + 1;

  TradeDay = (prc > 0); /* CRSP convention: negative prc often indicates midpoint/quote */

  keep permno year kSample date prc cfacpr exchcd shrcd ret retx TradeDay;
run;

proc sort data=temp.dsf0;
  by permno year kSample date;
run;

/*** 2.4 Add firstDate/lastDate per permno-year-kSample ***/
data temp.dateRange;
  set temp.dsf0;
  by permno year kSample date;
  retain firstDate;
  if first.kSample then firstDate = date;
  if last.kSample then do;
    lastDate = date;
    output;
  end;
  keep permno year kSample firstDate lastDate;
  format firstDate lastDate date9.;
run;

data temp.dsf0;
  merge temp.dsf0 temp.dateRange;
  by permno year kSample;
run;

/*** 2.5 Merge in pm by date ***/
proc sql;
  create table temp.dsf1 as
  select a.*, b.pm
  from temp.dsf0 as a
  left join temp.dsi as b
    on a.date = b.date
  order by permno, year, date;
quit;

/*** 2.6 Construct log-price path p and trade direction q (Hasbrouck driver style)
         Robust p accumulation: missing/bad ret does NOT permanently kill p ***/
data temp.dsf2;
  set temp.dsf1;
  by permno year date;

  retain p 0;
  prcLast = lag(prc);
  if first.permno then do; p = 0; prcLast = .; end;

  /* Robust cumulative log-price: only add logret when ret is usable; otherwise skip */
  if ret ne . and ret > -1 then logret = log(1+ret);
  else logret = .;

  p = sum(p, logret);  /* SUM ignores missing logret */

  /* q initialization */
  dp = abs(prc) - abs(prcLast);

  q = 1;
  if prc < 0 then q = 0;
  else do;
    q = sign(dp);
    if dp = . or dp = 0 then q = 1;
  end;

  if p^=. and pm^=. and q^=. then output;
run;

/*** 2.7 Count trading days per segment (for Step 3 screens) ***/
proc means data=temp.dsf2 noprint;
  var TradeDay;
  output sum=nTradeDays out=temp.pys(drop=_type_ rename=(_freq_=nDays));
  id exchcd shrcd cfacpr firstDate lastDate;
  by permno year kSample;
run;

/*** 2.8 Keep only what IML needs; add index for fast WHERE lookups in Step 3 ***/
data temp.dsf(index=(pys=(permno year kSample)));
  set temp.dsf2;
  keep permno year kSample p pm q;
run;


/****************************************************************************************
STEP 3) Run Gibbs with screens
****************************************************************************************/



%macro gibbs_tc_step3(
    /* Date range (SAS date literals) */
    startDate='01JAN2015'd,
    endDate  ='31DEC2025'd,

    /* Universe filters (blank => no filter) */
    shrcdList=10 11,
    exchcdList=1 2 3,

    /* Segment quality */
    minTradeDays=60,

    /* Price screen (blank minAbsPrc => no price screen) */
    minAbsPrc=1,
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
    outds =tc_out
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
    delete gibbsOut &outds;
  quit;

proc iml;
  call streaminit(&seed);

  reset storage=this.imlstor;
  load;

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

    if nDrop >= nSweeps then do;
      print "ERROR: nDrop must be < nSweeps" nDrop nSweeps;
      abort;
    end;

    regDraw  = 1;
    varuDraw = 1;
    qDraw    = 1;

    call RollGibbsBeta(parmOut,
                       x[,1], x[,2], x[,3],
                       nSweeps, regDraw, varuDraw, qDraw,
                       0,0,0,0);

    /* Posterior mean after burn-in */
    nKeepStart = nDrop + 1;
    nRows = nrow(parmOut);
    if nRows < nKeepStart then continue;

    p2  = parmOut[nKeepStart:nRows,];
    den = nrow(p2);
    if den <= 0 then continue;

    /* parmOut columns: (c, beta, varu) */
    p2  = p2 || sqrt(p2[,3]);      /* add sdu */
    pmn = p2[+,] / den;            /* 1x4: c beta varu sdu */

    outSet = thisPermno || thisYear || thisKSample || pmn;  /* 1x7 */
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


/****************************************************************************************
RUN
****************************************************************************************/
%gibbs_tc_step3(
  startDate=&startDateGlobal,
  endDate  =&endDateGlobal,
  shrcdList=10 11,
  exchcdList=1 2 3,
  minAbsPrc=1,
  prcScreenOn=MEDIAN,
  minTradeDays=&minTradeDays,
  nSweeps=&nSweeps,
  nDrop=&nDrop,
  seed=&seed,
  outlib=out,
  outds=tc_00_23
);

/*
proc contents data=storage.tc_2015_2025; run;

proc print data=storage.tc_2015_2025(obs=20);
  var permno year kSample c tc_oneway_bps tc_spread_bps tc_oneway_pct tc_spread_pct;
run;*/