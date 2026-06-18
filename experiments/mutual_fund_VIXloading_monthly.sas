libname storage '/scratch/ou/wangtong';

data tmpsum; set crspq.fund_summary2;
qend=intnx('qtr',caldt,0,'E'); 
if missing(tna_latest) then tna_latest=0;
format qend yymmdd10.;
keep crsp_fundno crsp_portno index_fund_flag 
tna_latest per_com caldt qend crsp_obj_cd si_obj_cd; 
run;

data tmpsum; set tmpsum;
      if substr(crsp_obj_cd,1,1) = 'E'; /* equity */

      if substr(crsp_obj_cd,2,1) = 'D'; /* domestic */

      if substr(crsp_obj_cd,3,1) in ('C','Y'); /* cap-based or style */

      if substr(crsp_obj_cd,3,2) not in ('YH','YS'); /* exclude hedged, short */

      if si_obj_cd ne 'OPI';
drop si_obj_cd crsp_obj_cd;
run;
      
proc sort data=tmpsum; by crsp_fundno qend descending caldt; run;
proc sort data=tmpsum nodupkey; by crsp_fundno qend ; run;

data tmpsum; set tmpsum; caldt=qend; run;

proc sort data=tmpsum; by caldt crsp_portno descending tna_latest; run;
proc means data=tmpsum noprint; by caldt crsp_portno; var tna_latest; output out=tna sum=tna; run;

data tmpsum1; set tmpsum; where missing(crsp_portno); run;
proc sort data=tmpsum1 nodupkey; by caldt crsp_fundno; run;

data tmpsum2; set tmpsum; where not missing(crsp_portno); run;
proc sort data=tmpsum2 nodupkey; by caldt crsp_portno; run;

proc sql;
create table tmpsum2
as select a.*, b.tna as tna_latest
from tmpsum2(drop=tna_latest) a left join tna b 
on a.caldt=b.caldt
and a.crsp_portno=b.crsp_portno;
quit;

proc sql;
create table tmpsum2
as select a.*, b.crsp_portno as crsp_portno2 
from tmpsum2 a left join storage.mfoptions b 
on a.crsp_portno=b.crsp_portno
and a.caldt=b.qend;
quit;

data mfunds; set tmpsum1 tmpsum2(where=(missing(crsp_portno2))); run;


/************************************************
 FILL MISSING QUARTERS - WHEN ROWS DON'T EXIST
 Method 2: Create complete grid first
************************************************/

/* Step 1: Get all fund-year combinations from your data */
proc sql;
   create table fund_years as
   select distinct 
      crsp_fundno,
      year(qend) as year
   from mfunds;
quit;

/* Step 2: Create complete quarter grid (all 4 quarters per fund-year) */
data complete_grid;
   set fund_years;
   
   do quarter = 1 to 4;
      /* Create proper quarter-end dates */
      if quarter = 1 then qend = intnx('quarter', mdy(1,1,year), 0, 'end');
      else if quarter = 2 then qend = intnx('quarter', mdy(1,1,year), 1, 'end');
      else if quarter = 3 then qend = intnx('quarter', mdy(1,1,year), 2, 'end');
      else if quarter = 4 then qend = intnx('quarter', mdy(1,1,year), 3, 'end');
      
      format qend date9.;
      output;
   end;
run;

/* Step 3: Left join to bring in actual data */
proc sql;
   create table merged as
   select 
      a.crsp_fundno,
      a.qend,
      a.quarter,
      year(a.qend) as year,
      b.tna_latest,
      b.index_fund_flag
   from complete_grid as a
   left join mfunds as b
      on a.crsp_fundno = b.crsp_fundno
      and a.qend = b.qend
   order by crsp_fundno, year, quarter descending;  /* Q4 first */
quit;

/* Step 4: Fill backwards (now all rows exist) */
data filled;
   set merged;
   by crsp_fundno year;
   
   /* Retain all variables to fill */
   retain fill_tna ;
   retain fill_flag ;
   length fill_flag $1;
   
   if first.year then 
      call missing(of fill_:);
   
   /* Numeric */
   if not missing(tna_latest) then fill_tna = tna_latest;
   else tna_latest = fill_tna;
   
   
   /* Character */
   if not missing(index_fund_flag) then fill_flag = index_fund_flag;
   else index_fund_flag = fill_flag;

   
   drop fill_:;
run;

/* Step 5: Resort to normal order */
proc sort data=filled out=mfunds_filled;
   by crsp_fundno year quarter;
run;



data monthlyret; set crsp.monthly_tna_ret_nav; 
where year(caldt)>=1986;
  qend=intnx('qtr',caldt,0,'E');  
keep crsp_fundno mret caldt qend;
run;


proc sql;
create table monthlyret2
as select a.*, b.tna_latest, intnx('month',a.caldt,0,'E') as mend
from monthlyret a inner join 
mfunds_filled(where=(index_fund_flag^="D")) b 
on a.crsp_fundno=b.crsp_fundno
and a.qend=b.qend;
quit;


      %let repfilter= shrcd in (10 11) and  compme>me20 and filterprc>1; 
      %let repdsffilter= shrcd in (10 11);      
      %let g_suffix=robust;

  
  
%portrettable(vixbeta, vixbetaallstk, storage.vixout, ng=5, keepportret=1, portretname=vixportm, 
   begindate="1jan1986"d,enddate="30Nov2023"d, nw=13, datafilter=shrcd in (10 11) and  compme>me20 and filterprc>1,  
   betalist=beme logme, longterm=6, charnw=13,charvw=0, charwtvar=meone, shortversion=0, 
   vintage=2022,fvbsuffix=full,nwkernel=qs,msfretname=msfret,formfvixbeta=0,doublesort=0,nds=5,dsvar=vixbetaneg);
    
    
proc sql;
create table monthlyret2
as select a.*, b.ret as ret, b.mktrf, b.smb, b.hml, b.umd
from monthlyret2 a left join storage.vixportm1(where=(port="port5_1" )) b 
on a.mend=b.retdate;
quit;


%include '/home/ou/wangt657/Daynightreturn/Macros/winsor.sas';
%winsor(monthlyret2, monthlyretwin, crsp_fundno, mret
, winsor, 1 99);


data monthlyretwin; set monthlyretwin;  year=year(caldt); run;

proc sort data=monthlyretwin; by crsp_fundno year; run;
proc reg data=monthlyretwin(where=(not missing(ret) and not missing(mret)
 and not missing(smb) and abs(mret)<3)) 
edf outest=tmp2 noprint;
by crsp_fundno year;
model mret=ret mktrf smb hml umd;
run;


proc sql;
create table tmp3
as select distinct year, count(distinct crsp_fundno) as n
from tmp2
where _edf_>=6
group by year;
quit;


proc sql;
create table tmp2
as select distinct a.*, mean(tna_latest) as tna_latest 
from tmp2 a left join mfunds b 
on a.crsp_fundno=b.crsp_fundno
and a.year=year(b.caldt)
group by a.crsp_fundno, year;
quit;



/* Step 1: Calculate fund means within each year */
proc means data=tmp2(where=( _edf_>=6 and not missing(tna_latest) and tna_latest>15 )) noprint nway;
   class crsp_fundno year;
   var ret mktrf tna_latest;
   output out=fundyear_means mean=avg_ret mktrf tna;
run;

/* Step 2: Average across funds within each year */
proc means data=fundyear_means noprint nway;
   class year;
   var avg_ret mktrf;
   weight tna;
   output out=year_means mean=year_avg_ret mktrf n=n_funds;
run;

/* Step 3: Average across years with Newey-West SEs */
proc model data=year_means(where=(_freq_>300));
   /* Define model: estimating mean */
   instruments /intonly;
   mktrf = alpha;
   
   /* Fit with GMM and Bartlett kernel (= Newey-West) */
   fit mktrf / gmm 
                      kernel=(bart, 5, 0)  /* Bartlett, 5 lags, no prewhitening */
                      vardef=n;
   
   ods output ParameterEstimates=results;
run;
quit;



proc means data=storage.vixportm1(where=(port="port3")); var mktrf ret; run;

data tmp; set fundyear_means; where year=2007; run;
proc sort data=tmp; by avg_ret; run;

data tmp; set monthlyretwin; where crsp_fundno=022169 and year=2007; run;

