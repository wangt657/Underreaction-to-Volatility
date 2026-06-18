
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


proc sort data=tmpsum; by crsp_fundno qend descending caldt; run;
proc sort data=tmpsum nodupkey; by crsp_fundno qend ; run;

data tmpsum; set tmpsum; caldt=qend; run;


data monthlyret; set crsp.monthly_tna_ret_nav; qend=intnx('qtr',caldt,-1,'E');
mend=intnx('month',caldt,0,'E'); run;


proc sql;
create table monthlyret
as select a.*
from monthlyret a, tmpsum b 
where a.crsp_fundno=b.crsp_fundno
and a.qend=b.qend;
quit;

proc sort data=monthlyret; by crsp_fundno qend descending caldt; run;
proc sort data=monthlyret nodupkey out=quarterlyret; by crsp_fundno qend; run;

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
from monthlyret a left join storage.vixportm1(where=(port="port5_1" )) b 
on a.mend=b.retdate;
quit;

proc means data=storage.vixportm1(where=(port="port3" )); var ret mktrf; run;

%include '/home/ou/wangt657/Daynightreturn/Macros/winsor.sas';
%winsor(monthlyret2, monthlyretwin, crsp_fundno, mret
, winsor, 0.5 99.5);


data monthlyretwin; set monthlyretwin; where not missing(mret); year=year(caldt); run;

proc sort data=monthlyretwin; by crsp_fundno year; run;
proc reg data=monthlyretwin(where=(not missing(ret) and not missing(mret)
 and not missing(smb) and abs(mret)<3)) 
edf outest=tmp2 noprint;
by crsp_fundno year;
model mret=ret mktrf smb hml umd;
run;

proc sql;
create table tmp2 
as select a.*, b.mtna
from tmp2 a left join quarterlyret b 
on a.crsp_fundno=b.crsp_fundno
and a.year-year(b.caldt)=1
group by a.crsp_fundno, a.year 
having b.caldt=max(caldt);
quit;


proc sort data=tmp2; by year; run;
proc means data=tmp2(where=( _edf_=6 and not missing(mtna) and mtna>5 ))
 noprint;
by year; weight mtna;  var mktrf; output out=tmp3 mean=ret; run;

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



data tmp; set crspq.daily_nav_ret; run;