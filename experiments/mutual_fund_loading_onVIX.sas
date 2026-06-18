/**************Find MFs Holding Options**************/
data tmp; set crspq.holdings; keep crsp_portno report_dt security_name; run;

data tmp2;
  set tmp;
  *if prxmatch('/\bP\b*$/i', security_name);
  *if prxmatch('/\b(c|p)\b/i', security_name);
  *if indexw(lowcase(security_name),'cp') > 0;
  where upcase(security_name) contains ' PUT ' or upcase(security_name) contains ' CALL ' or upcase(scan(security_name, -1, ' ')) in ('PUT', 'CALL');
run;

proc sql;
create table storage.mfoptions
as select distinct crsp_portno, intnx('qtr',report_dt,0,'E') as qend
from tmp2;
quit;

/***********************************************************/
      %let repfilter= shrcd in (10 11) and  compme>me20 and filterprc>1; 
      %let repdsffilter= shrcd in (10 11);      
      %let g_suffix=robust;
  
        
      %postform_portbeta(Day,vixholdbeta,keepport=1,betadata=vixbetaallstk, portname=vixportd&g_suffix,START=1jan&g_beginyear,
      END=31dec&g_endyear, filters=&repfilter, dsffilters=&repdsffilter);     


data tmpsum; set crspq.fund_summary2;
qend=intnx('qtr',caldt,0,'E'); 
if missing(tna_latest) then tna_latest=0;
format qend yymmdd10.;
keep crsp_fundno crsp_portno index_fund_flag tna_latest per_com caldt qend crsp_obj_cd si_obj_cd; 
run;


data tmpsum; set tmpsum;
      if substr(crsp_obj_cd,1,1) = 'E'; /* equity */

      if substr(crsp_obj_cd,2,1) = 'D'; /* domestic */

      if substr(crsp_obj_cd,3,1) in ('C','Y'); /* cap-based or style */

      if substr(crsp_obj_cd,3,2) not in ('YH','YS'); /* exclude hedged, short */

      if si_obj_cd ne 'OPI';
drop si_obj_cd crsp_obj_cd;
run;

/*
proc sort data=tmpsum;  by qend;  run;
proc means data=tmpsum(where=(not missing(tna_latest) )) noprint; by qend; 
var tna_latest; output out=tmp mean=tna; run;
 
 
data tmpret; set tmpret;  format qend yymmdd10.; run;
proc sort data=tmpret ;by qend crsp_fundno ; run;
proc means data=tmpret noprint; var dret; by qend crsp_fundno ; output out=tmp mean=dret; run;

proc sql;
create table tmp as select
a.*
from tmp a inner join tmpsum b 
on a.crsp_fundno=b.crsp_fundno
and a.qend=b.qend;
quit;

proc means data=tmp noprint; var dret; by qend  ; output out=tmp mean=dret; run;

*/   
      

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


data mfunds; set tmpsum1(in=a) tmpsum2(where=(missing(crsp_portno2)) in=b); 
if b then portdata=1; else portdata=0; run;

/*
proc sql;
create table mfunds
as select a.*, b.crsp_fundno as fundno2
from mfunds a left join returns2 b 
on a.crsp_fundno=b.crsp_fundno
and intck('month', caldt, b.date)=0;
quit;
*/

data tmpret; set crspq.daily_nav_ret; qend=intnx('qtr',caldt,-1,'E'); run;

proc sql;
create table mfret
as select a.*, b.tna_latest
from tmpret a inner join 
mfunds(where=(  index_fund_flag^="D")) b 
on a.crsp_fundno=b.crsp_fundno
and b.caldt=a.qend;
quit;/*not missing(per_com) and per_com>=80 and*/

proc sql;
create table mfret
as select a.*, b.ret/100 as ret, b.mktrf, b.dvix
from mfret a left join storage.vixportdrobust(where=(port="port5_1" )) b 
on a.caldt=b.futdate;
quit;

proc sql;
create table mfret
as select a.*, year(a.qend) as year, b.smb, b.hml, b.umd, b.rmw, b.cma
from mfret a left join ff.fivefactors_daily b 
on a.caldt=b.date;
quit;

proc sql;
create table factorswk
as select distinct a.date,  exp(sum(log(1+b.mktrf)))-1 as mktrf,
exp(sum(log(1+b.smb)))-1 as smb, exp(sum(log(1+b.hml)))-1 as hml,
exp(sum(log(1+b.umd)))-1 as umd, exp(sum(log(1+b.rmw)))-1 as rmw, 
exp(sum(log(1+b.cma)))-1 as cma, count(b.date) as ndate
from ff.fivefactors_daily(keep=date where=(date>'1jan1998'd)) a 
left join ff.fivefactors_daily(where=(date>'1jan1998'd)) b
on a.date-7<b.date<=a.date
group by a.date;
quit;

proc sql;
create table factorswk
as select distinct a.*,  exp(sum(log(1+b.ret/100)))-1 as ret,
sum(b.dvix) as dvix, count(b.futdate) as ndate2
from factorswk a 
left join storage.vixportdrobust(where=(port="port5_1")) b
on a.date-7<b.futdate<=a.date
group by a.date;
quit;



%include '/home/ou/wangt657/Daynightreturn/Macros/winsor.sas';
%winsor(mfret, mfretwin, crsp_fundno, dret 
, winsor, .5 99.5);


data expanded;
   set mfretwin(keep=crsp_fundno caldt);
   
   /* Create 7 lagged dates for each observation */
   do lag_days = 0 to 6;
      lagdate = caldt - lag_days;
      
      /* Keep only if lagdate > date-7 and <= date */
      /* (This is automatically satisfied by our loop) */
      output;
   end;
   
   drop lag_days;
   format lagdate yymmdd10.;
run;

proc sql;
create table mfretwinwk 
as select distinct a.crsp_fundno, a.caldt, exp(sum(log(1+b.dret)))-1 as dret, count(b.caldt) as nd
from expanded a inner join mfretwin(keep=crsp_fundno caldt dret) b 
on a.crsp_fundno=b.crsp_fundno
and a.lagdate=b.caldt
group by a.crsp_fundno, a.caldt;
quit;

proc sql;
create table mfretwinwk
as select a.*, b.smb, b.hml, b.umd, b.rmw, 
b.cma, b.mktrf, b.ret, b.dvix, b.ndate as ndf
from mfretwinwk a left join factorswk b
on a.caldt=b.date;
quit; 

data mfretwinwk; set mfretwinwk; where ndf=nd; year=year(caldt); qend=intnx('qtr',caldt,-1,'E'); run;

proc sort data=mfretwinwk; by crsp_fundno year; run;
proc reg data=mfretwinwk(where=(not missing(ret) and not missing(dret) and not missing(umd))) 
edf outest=tmp2 noprint;
by crsp_fundno year;
model dret=ret mktrf smb hml umd cma rmw;
run;

proc sort data=mfretwin; by crsp_fundno year; run;
proc reg data=mfretwin(where=(not missing(ret) and not missing(dret) and not missing(umd))) 
edf outest=tmp2 noprint;
by crsp_fundno year;
model dret=ret mktrf smb hml umd ;
run;


proc sql;
create table tmp2
as select a.*, tna_latest 
from tmp2 a left join mfunds b 
on a.crsp_fundno=b.crsp_fundno
and a.qend=b.caldt
order by crsp_fundno, qend;
quit;


proc sort data=mfretwin; by crsp_fundno qend; run;
proc reg data=mfretwin(where=(not missing(ret) and not missing(dret) and not missing(umd))) 
edf outest=tmp2 noprint;
by crsp_fundno qend;
model dret=ret mktrf ;
run;/*smb hml umd */

proc sql;
create table tmp2
as select a.*, tna_latest 
from tmp2 a left join mfunds b 
on a.crsp_fundno=b.crsp_fundno
and a.qend=b.caldt
order by crsp_fundno, qend;
quit;


proc sort data=mfretwinwk; by crsp_fundno qend; run;
proc reg data=mfretwinwk(where=(not missing(ret) and not missing(dret) and not missing(umd))) 
edf outest=tmp2 noprint;
by crsp_fundno qend;
model dret=ret mktrf smb hml umd;
run;

proc sql;
create table tmp2
as select a.*, tna_latest 
from tmp2 a left join mfunds b 
on a.crsp_fundno=b.crsp_fundno
and a.qend=b.caldt
order by crsp_fundno, qend;
quit;
/*
proc sql;
create table tmp2
as select distinct a.*, mean(tna_latest) as tna_latest 
from tmp2 a left join mfunds b 
on a.crsp_fundno=b.crsp_fundno
and a.year=year(b.caldt)
group by a.crsp_fundno, year;
quit;
*/

ods exclude all;          /* suppress all displayed output */
proc model data=tmp2(where=(qend>'1jan2000'd and _edf_>30 and not missing(tna_latest) and tna_latest>5 ));
  /* parms a0;*/
  instruments /intonly;
   ret = a0;
   fit ret / gmm kernel=(bart, 10, 0) vardef=n;
   *(bart, 10, 0);
   /*weight tna_latest;*/
   ods output ParameterEstimates=pe_white;  /* capture coef + t, etc. */
run;
quit;
ods exclude none;         /* re-enable output */


proc sort data=tmp2; by qend; run;
proc means data=tmp2(where=(qend>'1jan1986'd and _edf_>45 and not missing(tna_latest) and tna_latest>5 ))
 noprint;
by qend;   var ret; output out=tmp3 mean=ret; run;

data tmp3; set tmp3; format qend yymmdd10.; run;

proc model data=tmp3(where=(_freq_>1000 ));
  /* parms a0;*/
  instruments /intonly;
   ret = a0;
   fit ret / gmm kernel=(bart, 10, 0) vardef=n;
   *(bart, 10, 0);
   /*weight tna_latest;*/
   ods output ParameterEstimates=pe_white;  /* capture coef + t, etc. */
run;







/* Step 1: Calculate fund means within each year */
proc means data=tmp2(where=( _edf_>200 and not missing(tna_latest) and tna_latest>15 )) noprint nway;
   class crsp_fundno year;
   var ret tna_latest;
   output out=fundyear_means mean=avg_ret tna;
run;

/* Step 2: Average across funds within each year */
proc means data=fundyear_means noprint nway;
   class year;
   var avg_ret;
   weight tna;
   output out=year_means mean=year_avg_ret n=n_funds;
run;

/* Step 3: Average across years with Newey-West SEs */
proc model data=year_means(where=(_freq_>500));
   /* Define model: estimating mean */
   instruments /intonly;
   year_avg_ret = alpha;
   
   /* Fit with GMM and Bartlett kernel (= Newey-West) */
   fit year_avg_ret / gmm 
                      kernel=(bart, 5, 0)  /* Bartlett, 5 lags, no prewhitening */
                      vardef=n;
   
   ods output ParameterEstimates=results;
run;
quit;




proc reg data=mfret(where=(not missing(ret) and not missing(dret) and not missing(umd))) edf outest=tmp2 noprint;
by crsp_fundno year;
model dret=mktrf dvix smb hml umd ;
run;

proc sql;
create table tmp2
as select a.*, tna_latest 
from tmp2 a left join mfunds b 
on a.crsp_fundno=b.crsp_fundno
and a.qend=b.caldt;
quit;


ods exclude all;          /* suppress all displayed output */
proc model data=tmp2(where=(qend>'1jan1986'd and _edf_>50 and not missing(tna_latest) and tna_latest>5));
   parms a0;
   dvix= a0;
   fit dvix / white;
   * weight tna_latest;
   ods output ParameterEstimates=pe_white;  /* capture coef + t, etc. */
run;
quit;
ods exclude none;         /* re-enable output */






proc reg data=mfret(where=(not missing(ret) and not missing(dvix) and not missing(umd))) 
edf outest=tmp2 noprint;
by crsp_fundno year;
model dret=dvix  mktrf ;
run;

proc sql;
create table tmp2
as select distinct a.*, mean(tna_latest) as tna_latest 
from tmp2 a left join mfunds b 
on a.crsp_fundno=b.crsp_fundno
and a.year=year(b.caldt)
group by a.crsp_fundno, year;
quit;


ods exclude all;          /* suppress all displayed output qend>'1jan2000'd*/
proc model data=tmp2(where=(year>1990 and _edf_>200 and not missing(tna_latest) and tna_latest>5 ));
  /* parms a0;*/
  instruments /intonly;
   dvix = a0;
   fit dvix / gmm kernel=(bart, 10, 0) vardef=n;
   *(bart, 10, 0);
   /*weight tna_latest;*/
   ods output ParameterEstimates=pe_white;  /* capture coef + t, etc. */
run;
quit;
ods exclude none;         /* re-enable output */



/* Step 1: Calculate fund means within each year */
proc means data=tmp2(where=(year>2000 and _edf_>200 and not missing(tna_latest) and tna_latest>5 )) noprint nway;
   class crsp_fundno year;
   var dvix;
   output out=fundyear_means mean=avg_ret;
run;

/* Step 2: Average across funds within each year */
proc means data=fundyear_means(where=(avg_ret<1)) noprint nway;
   class year;
   var avg_ret;
   output out=year_means mean=year_avg_ret n=n_funds;
run;

/* Step 3: Average across years with Newey-West SEs */
proc model data=year_means(where=(_freq_>1000));
   /* Define model: estimating mean */
   instruments /intonly;
   year_avg_ret = alpha;
   
   /* Fit with GMM and Bartlett kernel (= Newey-West) */
   fit year_avg_ret / gmm 
                      kernel=(bart, 5, 0)  /* Bartlett, 5 lags, no prewhitening */
                      vardef=n;
   
   ods output ParameterEstimates=results;
run;
quit;





