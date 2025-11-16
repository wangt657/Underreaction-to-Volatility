
data tmphold; 
set crspq.holdings;
where report_dt>'1jan2000'd ;
keep crsp_portno report_dt permno nbr_shares security_name;
run; 

proc means data=tmphold noprint; by crsp_portno report_dt; var nbr_shares; output out=tmphold2 mean=shares; run;

data tmphold2;
set tmphold2;
where _freq_>=10 and shares>=100;
qend=intnx('qtr',report_dt,0,'E');
run;

proc sort data=tmphold2; by crsp_portno qend descending report_dt; run;
proc sort data=tmphold2 nodupkey; by crsp_portno qend; run;

proc sql;
create table tmphold 
as select a.*
from tmphold a inner join tmphold2 b 
on a.crsp_portno=b.crsp_portno
and a.report_dt=b.report_dt;
quit;

data storage.tmphold; set tmphold; run;
data storage.tmphold; set storage.tmphold; qend=intnx('qtr',report_dt,0,'E'); run;





proc sql;
create table tmph
as select distinct report_dt, crsp_portno 
from storage.tmphold;
quit;

data tmpsum;
set crspq.fund_summary2;
ncusip8=substr(ncusip,1,8);
keep ticker ncusip8 lipper_obj_cd caldt crsp_portno crsp_fundno index_fund_flag tna_latest tna_latest_dt;
run;

proc sort data=tmpsum; by crsp_fundno descending caldt; run;

data tmpsum; 
length recent_index_fund_flag $1 recent_lipper_obj_cd $2;  /* set lengths first */
set tmpsum; by crsp_fundno; retain portpre recentdate recent_index_fund_flag recent_lipper_obj_cd;
  if first.crsp_fundno then do; portpre=.; recentdate=.; recent_index_fund_flag=""; recent_lipper_obj_cd=""; end;
  if not missing(crsp_portno) then do; portpre = crsp_portno; recentdate=caldt; end;
  if index_fund_flag^="" then recent_index_fund_flag=index_fund_flag; 
  if lipper_obj_cd^="" then recent_lipper_obj_cd=lipper_obj_cd;
  format recentdate  yymmdd10. ;
run;

data portmap;set crspq.portnomap; keep crsp_fundno crsp_portno begdt enddt; run;
proc sort data=portmap nodupkey; by crsp_fundno crsp_portno begdt enddt; run;

proc sql;
create table tmpsum 
as select a.*, b.crsp_fundno as fundno2
from tmpsum a left join portmap b 
on a.portpre=b.crsp_portno
and b.begdt<=a.caldt<=b.enddt;
quit;

data tmpsum; set tmpsum; 
if (missing(fundno2) or fundno2=crsp_fundno) and missing(crsp_portno) then crsp_portno=portpre;
lipper_obj_cd=recent_lipper_obj_cd;
index_fund_flag=recent_index_fund_flag;
qend=intnx('qtr',caldt,0,'E');
format qend yymmdd10.;
run;

proc sort data=tmpsum; by qend crsp_fundno crsp_portno descending tna_latest_dt; run;
proc sort data=tmpsum nodupkey; by qend crsp_fundno crsp_portno; run;


data tmpsum;
set tmpsum(keep=caldt crsp_portno tna_latest crsp_fundno lipper_obj_cd);
if lipper_obj_cd in ("CA" "EI" "G" "GI" "MC" "MR" "SG" "SP" "BM" "CG" "CS" "FS" "H" "ID" "NR" "RE" "TK" "TL" "S" "UT")
 then stockfund=1; else stockfund=0;
run;
proc sort data=tmpsum; by crsp_portno caldt; run;
proc means data=tmpsum noprint; by crsp_portno caldt; var tna_latest stockfund; output out=tmpsum2 
sum(tna_latest)=tna max(stockfund)=stockfund; run;

proc sql;
create table tmph2
as select a.*, b.tna, b.caldt, count(*) as n
from tmph a left join tmpsum2(where=(not missing(tna) and stockfund=1 and not missing(crsp_portno))) b 
on intck('qtr',a.report_dt,b.caldt)=0
and a.crsp_portno=b.crsp_portno
group by a.crsp_portno, a.report_dt;
quit;

data tmph2; set tmph2; where not missing(tna); run;

proc sql;
create table tmpholdtna 
as select a.*, b.caldt
from storage.tmphold a inner join tmph2 b 
on a.crsp_portno=b.crsp_portno 
and a.report_dt=b.report_dt;
quit; 

data storage.holdtna; set tmpholdtna; report_dt=caldt; drop qend caldt; run;

data storage.tna; set tmpsum2; where not missing(crsp_portno) and not missing(tna) and stockfund=1;
 report_dt=caldt; keep report_dt tna crsp_portno; run;
  
data storage.holdtna; set storage.holdtna; where report_dt>='1jan1999'd; run;
  
data storage.tna; set storage.tna; where report_dt>='1jan1999'd; run;
  
data holdmiss; set storage.holdtna; where missing(permno) ;run;

proc sql;
create table holdmiss
as select a.*, b.permno
from holdmiss(drop=permno) a left join storage.matchedpermno b 
on a.report_dt=b.report_dt
and a.security_name=b.security_name; 
quit;  

data storage.holdtna; 
set storage.holdtna(where=(not missing(permno)))
holdmiss(where=(not missing(permno)));
run;
  
options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;
%crspmerge(s=m,start=1jan1999,end=31Dec2022,sfvars=permno date prc,
sevars=exchcd shrcd shrout);
 
proc sql;
create table qtrs
as select distinct report_dt 
from storage.tna; quit;

proc sql;
create table storage.stocks
as select a.permno, abs(a.prc*a.shrout)/1000 as size, abs(a.prc) as prc, b.report_dt
from crsp_m a left join qtrs b 
on intck('month',a.date,b.report_dt)=0;
quit;

%build_vw_and_compare_qtr(
    holdings   = storage.holdtna,
    stock_info = storage.stocks,
    fund_tna   = storage.tna,
    out_complete = complete_holdings_qtr,   /* observed + imputed on TNA dates */
    out_vw       = vw_positions_qtr,        /* VW dollars/shares + transparency */
    out_compare  = comparison_by_portno_qtr /* avg |nbr - vw|/nbr by fund×qtr */
);

data storage.complete_holdings_qtr; set complete_holdings_qtr; where qtr_dt>'1jan1999'd; run;
data storage.vw_positions_qtr; set vw_positions_qtr; where qtr_dt>'1jan1999'd; run;
data storage.comparison_by_portno_qtr; set comparison_by_portno_qtr; where qtr_dt>'1jan1999'd; run;


/*======================================================================
  Quarter-align, fill using nearest observed holdings, TNA-only grid
  --------------------------------------------------------------------
  Inputs:
    holdings   : report_dt (any date; ≤1 row per fund×permno×calendar quarter), 
                 crsp_portno, permno, nbr_shares
    stock_info : report_dt (quarter-end or any date; ≤1 per permno×calendar quarter),
                 permno, size, prc
    fund_tna   : report_dt (≤1 per fund×calendar quarter), crsp_portno, tna

  Behavior:
    - Aligns all three inputs to qtr_dt = intnx('qtr',report_dt,0,'e').
    - Only fills/imputes for fund×qtr_dt present in fund_tna.
    - Imputation copies composition (permnos) from nearest observed qtr (ties -> earlier).
======================================================================*/

%macro build_vw_and_compare_qtr(
    holdings   = holdings,
    stock_info = stock_info,
    fund_tna   = fund_tna,
    out_complete = complete_holdings_qtr,   /* observed + imputed on TNA dates */
    out_vw       = vw_positions_qtr,        /* VW dollars/shares + transparency */
    out_compare  = comparison_by_portno_qtr /* avg |nbr - vw|/nbr by fund×qtr */
);

options compress=yes reuse=yes;

/* --- 0) Quarter-align; preserve original holdings report_dt ------------------------- */
data _h;
  set &holdings;
  qtr_dt = intnx('qtr', report_dt, 0, 'e');
  hold_report_dt = report_dt;  /* actual holdings date */
  format qtr_dt hold_report_dt yymmdd10.;
run;

data _s;
  set &stock_info;
  qtr_dt = intnx('qtr', report_dt, 0, 'e');
  format qtr_dt yymmdd10.;
run;

data _tna;
  set &fund_tna;
  qtr_dt = intnx('qtr', report_dt, 0, 'e');
  tna_report_dt = report_dt;
  format qtr_dt tna_report_dt yymmdd10.;
run;

/* Keep at most one row per fund×permno×quarter if any dup slipped through */
proc sort data=_h; by crsp_portno permno qtr_dt report_dt; run;
data _h;
  set _h;
  by crsp_portno permno qtr_dt;
  if last.qtr_dt;
run;

proc sort data=_h;   by crsp_portno qtr_dt permno; run;
proc sort data=_s;   by qtr_dt permno;            run;
proc sort data=_tna; by crsp_portno qtr_dt;       run;

/* --- 1) Grid from TNA only ---------------------------------------------------------- */
proc sql noprint;
  create table _grid as
  select distinct crsp_portno, qtr_dt from _tna;
  create table _obs_pairs as
  select distinct crsp_portno, qtr_dt from _h;
quit;

proc sort data=_grid;      by crsp_portno qtr_dt; run;
proc sort data=_obs_pairs; by crsp_portno qtr_dt; run;

data _grid_flag;
  merge _grid(in=g) _obs_pairs(in=o);
  by crsp_portno qtr_dt;
  in_observed = o;
  if g;
run;

/* --- 2) Find nearest observed holdings quarter (ties -> prior/earlier) -------------- */
data _prior;
  set _grid_flag;
  by crsp_portno qtr_dt;
  retain last_seen;
  if first.crsp_portno then last_seen = .;
  if in_observed then last_seen = qtr_dt;
  prior_dt = last_seen;
  keep crsp_portno qtr_dt prior_dt;
run;

proc sort data=_grid_flag out=_grid_flag_r; by crsp_portno descending qtr_dt; run;
data _next_r;
  set _grid_flag_r;
  by crsp_portno descending qtr_dt;
  retain next_seen;
  if first.crsp_portno then next_seen = .;
  if in_observed then next_seen = qtr_dt;
  next_dt = next_seen;
  keep crsp_portno qtr_dt next_dt;
run;
proc sort data=_next_r; by crsp_portno qtr_dt; run;

data _grid_with_source;
  merge _grid_flag(in=g) _prior _next_r;
  by crsp_portno qtr_dt;
  if g;

  if in_observed then source_dt = qtr_dt;
  else do;
    prior_dist = ifn(prior_dt>., qtr_dt - prior_dt, .);
    next_dist  = ifn(next_dt >., next_dt  - qtr_dt, .);
    if       not missing(prior_dist) and missing(next_dist) then source_dt = prior_dt;
    else if  missing(prior_dist)     and not missing(next_dist) then source_dt = next_dt;
    else if  not missing(prior_dist) and not missing(next_dist) then
      source_dt = ifn(prior_dist <= next_dist, prior_dt, next_dt);
    else source_dt = .;
  end;

  keep crsp_portno qtr_dt in_observed source_dt;
run;

/* Map each observed fund×qtr to its actual holdings report_dt */
proc sql noprint;
  create table _h_key as
  select distinct crsp_portno, qtr_dt, hold_report_dt as source_report_dt
  from _h;
quit;

/* --- 3) Build imputed composition + transparency fields ----------------------------- */
data _targets_missing;
  set _grid_with_source;
  if not in_observed and not missing(source_dt);
run;

/* imputed rows: copy permnos from source_dt; impute_days = |qtr_dt - source_report_dt| */
proc sql;
  create table _imputed as
  select  t.crsp_portno,
          t.qtr_dt,
          h.permno,
          . as nbr_shares format=best32.,
          1 as imputed_flag,
          k.source_report_dt,
          abs(intck('day', k.source_report_dt, t.qtr_dt)) as impute_days
  from _targets_missing as t
  inner join _h as h
    on  h.crsp_portno = t.crsp_portno
    and h.qtr_dt      = t.source_dt
  left join _h_key as k
    on  k.crsp_portno = t.crsp_portno
    and k.qtr_dt      = t.source_dt
;
quit;

/* observed rows ON THE TNA GRID: carry their own source_report_dt and days offset */
proc sql;
  create table _observed_on_grid as
  select h.crsp_portno, h.qtr_dt, h.permno, h.nbr_shares,
         0 as imputed_flag,
         h.hold_report_dt as source_report_dt,
         abs(intck('day', h.hold_report_dt, h.qtr_dt)) as impute_days
  from _h as h
  inner join _grid as g
    on h.crsp_portno = g.crsp_portno and h.qtr_dt = g.qtr_dt
;
quit;

/* ensure both inputs are sorted by the BY keys */
proc sort data=_observed_on_grid; by crsp_portno qtr_dt permno; run;
proc sort data=_imputed;          by crsp_portno qtr_dt permno; run;

data &out_complete;
  set _observed_on_grid _imputed;
  by crsp_portno qtr_dt permno;
  format source_report_dt yymmdd10.;
run;

/* --- 4) Join stock size/price; compute weights (size in millions → scale cancels) ---- */
proc sort data=&out_complete out=_ch; by crsp_portno qtr_dt permno; run;

proc sql;
  create table _ch_s as
  select c.crsp_portno, c.qtr_dt, c.permno,
         c.nbr_shares, c.imputed_flag, c.source_report_dt, c.impute_days,
         s.size, s.prc
  from _ch as c
  left join _s as s
    on c.qtr_dt = s.qtr_dt and c.permno = s.permno
;
quit;

/* sum only positive size to match weight rule */
proc summary data=_ch_s(where=(size>0)) nway;
  class crsp_portno qtr_dt;
  var size;
  output out=_sumsize(drop=_type_ _freq_) sum=size_sum;
run;

/* drop bad ids, sort both sides, then BY-merge */
data _ch_s;
  set _ch_s;
  if missing(permno) then delete;
  if missing(qtr_dt)  then delete;
run;

proc sort data=_ch_s;    by crsp_portno qtr_dt; run;
proc sort data=_sumsize; by crsp_portno qtr_dt; run;

data _with_w;
  merge _ch_s _sumsize;
  by crsp_portno qtr_dt;

  if size > 0 and size_sum > 0 then weight = size / size_sum;
  else weight = .;

  abs_prc = abs(prc);
run;

/* --- 5) Bring in TNA; compute VW dollars/shares with correct units ------------------ */
/* tna in millions $ → vw_dollars_mil in millions $; vw_dollars in $; vw_shares in units */
proc sql;
  create table &out_vw as
  select w.crsp_portno, w.qtr_dt, w.permno,
         w.imputed_flag, w.source_report_dt, w.impute_days,
         w.nbr_shares, w.size, w.prc, w.weight,
         t.tna,                                /* millions $ */
         case when w.weight is not null and t.tna is not null
              then (w.weight * t.tna) end        as vw_dollars_mil,
         case when w.weight is not null and t.tna is not null
              then (w.weight * t.tna * 1e6) end  as vw_dollars,
         case when w.weight is not null and t.tna is not null and w.abs_prc > 0
              then (w.weight * t.tna * 1e6) / w.abs_prc end as vw_shares
  from _with_w as w
  left join _tna as t
    on w.crsp_portno = t.crsp_portno and w.qtr_dt = t.qtr_dt
  order by crsp_portno, qtr_dt, permno
;
quit;

/* --- 6) Compare on observed quarters (where nbr_shares exists) ---------------------- */
data _cmp_base;
  set &out_vw;
  if not missing(nbr_shares) and nbr_shares > 0 and not missing(vw_shares) then
    abs_rel_err = abs(nbr_shares - vw_shares) / nbr_shares;
  if not missing(abs_rel_err);
  keep crsp_portno qtr_dt permno abs_rel_err;
run;

proc summary data=_cmp_base nway;
  class crsp_portno qtr_dt;
  var abs_rel_err;
  output out=&out_compare(drop=_type_ _freq_) mean=avg_abs_rel_err;
run;

/* --- 7) Clean up -------------------------------------------------------------------- */
proc datasets lib=work nolist;
  delete _h _s _tna _grid _obs_pairs _grid_flag
         _prior _grid_flag_r _next_r _grid_with_source _h_key
         _targets_missing _imputed _observed_on_grid
         _ch _ch_s _sumsize _with_w _cmp_base;
quit;

%mend;



 









