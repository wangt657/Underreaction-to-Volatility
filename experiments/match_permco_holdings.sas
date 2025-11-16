data holdmissperm; 
set storage.holdtna;
where permno=.;
permco=.;
keep report_dt security_name permco;
run;


options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;
%crspmerge(s=m,start=1jan1999,end=31Dec2022,sfvars=permno permco date,
sevars=comnam);



/*======================  CONFIG  ======================*/
%let HOLDINGS = holdmissperm;        /* has: report_dt, security_name, permco (missing for some) */
%let MONTHLY  = crsp_m;         /* has: date (last trading day of month), comnam, permco    */
%let OUT_MATCHED   = matched_holdings;   /* final unique matches (with permco)               */
%let OUT_UNMATCHED = unmatched_holdings; /* still ambiguous or no match                      */
/*======================================================*/

/* Helper macro: build month bucket + normalized name + first 2/3-word keys */
%macro build_name_keys(in=, datevar=, namevar=, out=, keepvars=);
  data &out;
    set &in;
    /* Same calendar month key */
    month_key = intnx('month', &datevar, 0, 'b');

    /* Normalize name: uppercase, non-alnum -> space, squeeze spaces */
    length _nm $400 clean $400;
    _nm   = upcase(&namevar);
    clean = prxchange('s/[^A-Z0-9]+/ /o', -1, _nm);
    clean = compbl(strip(clean));

    /* First 2 & 3 word keys */
    length key2 key3 $100;
    key2 = catx(' ', scan(clean,1,' '), scan(clean,2,' '));
    key3 = catx(' ', scan(clean,1,' '), scan(clean,2,' '), scan(clean,3,' '));

    keep &keepvars month_key clean key2 key3;
  run;
%mend;

/* 1) Distinct targets from holdings where PERMCO is missing */
proc sql;
  create table _targets0 as
  select distinct report_dt, security_name
  from &HOLDINGS
  where missing(permco);
quit;

/* 2) Build join keys on targets (security_name) and monthly (comnam) */
%build_name_keys(in=_targets0,
  datevar=report_dt, namevar=security_name, out=_targets,
  keepvars=report_dt security_name);

%build_name_keys(in=&MONTHLY,
  datevar=date, namevar=comnam, out=_monthly_keys,
  keepvars=date comnam permco);

/* 3) First pass: same month + first 2 words */
proc sql;
  /* Candidates by 2-word key */
  create table _m2 as
  select t.report_dt, t.security_name, m.comnam, m.permco
  from _targets as t
  inner join _monthly_keys as m
    on t.month_key = m.month_key
   and t.key2      = m.key2;

  /* Count candidates per (report_dt, security_name) */
  create table _m2_cnt as
  select report_dt, security_name, count(*) as n2
  from _m2
  group by report_dt, security_name;

  /* Keep only unique (exactly one) by 2-word match */
  create table _m2_unique as
  select a.*
  from _m2 as a
  inner join _m2_cnt as c
    on a.report_dt=c.report_dt and a.security_name=c.security_name
   and c.n2=1;
quit;

/* 4) Second pass: those not uniquely matched by 2 words -> try 3 words */
proc sql;
  /* Need 3-word attempt if 2-word count <> 1 (0 or >1) */
  create table _need3 as
  select t.report_dt, t.security_name, t.month_key, t.key3
  from _targets as t
  left join _m2_cnt as c
    on t.report_dt=c.report_dt and t.security_name=c.security_name
  where coalesce(c.n2,0)<>1;

  /* Candidates by 3-word key */
  create table _m3 as
  select n.report_dt, n.security_name, m.comnam, m.permco
  from _need3 as n
  inner join _monthly_keys as m
    on n.month_key = m.month_key
   and n.key3      = m.key3;

  /* Count and keep only unique by 3-word match */
  create table _m3_cnt as
  select report_dt, security_name, count(*) as n3
  from _m3
  group by report_dt, security_name;

  create table _m3_unique as
  select a.*
  from _m3 as a
  inner join _m3_cnt as c
    on a.report_dt=c.report_dt and a.security_name=c.security_name
   and c.n3=1;
quit;

/* 5) Final matches = unique(2-word) ∪ unique(3-word) */
proc sql;
  create table &OUT_MATCHED as
  select report_dt, security_name, comnam, permco, '2WORD' as match_level length=6 from _m2_unique
  union corr
  select report_dt, security_name, comnam, permco, '3WORD' as match_level length=6 from _m3_unique;
quit;

/* 6) Unmatched = targets that did not land a unique match */
proc sql;
  create table &OUT_UNMATCHED as
  select t.*
  from _targets0 as t
  left join &OUT_MATCHED as u
    on t.report_dt=u.report_dt and t.security_name=u.security_name
  where u.report_dt is null;
quit;

data storage.&OUT_MATCHED; set &OUT_MATCHED; run;


proc sql;
create table matchedpermno
as select a.*, b.permno
from storage.&OUT_MATCHED a left join crsp_m b 
on a.permco=b.permco
and intck('month',a.report_dt,b.date)=0;
quit;

data storage.matchedpermno;
  set matchedpermno;
if index(security_name, '%') = 0
   and not prxmatch('/\b\d{1,2}-[A-Za-z]{3}-\d{4}\b/i', strip(security_name))
   and not prxmatch('/\s+(CALL|PUT|OPTION)\s*$/i', strip(security_name))
   and not prxmatch('/\s*(TRS|CFD|PERP|PFD|ELN|REPO|CP|WARRANT|FRN|AGREEMENT|NTS)\s*$/i', strip(security_name))
   and not prxmatch('/\b(SWAP|REFERENCE|144A|NOTES)\b/i', strip(security_name))
   and not prxmatch('/\d+[\s\.\-\)]*$/', strip(security_name))   /* <-- ends with a number */
   and length(compress(security_name, , 'ka')) <= 30;
  keep report_dt security_name permco permno;
run;



