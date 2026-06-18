libname mydata '/home/ou/wangt657/data';
/* different investment objective codes cover different time period. These codes are assigned

   by various institutions and cover a range of time periods and funds: Strategic Insight

   objective codes are available between 1992 and 1999, Lipper classifications are present

   from the end of 1999 through 2008, Wiescat codes begin in early 2008, and Wiesenberger

   codes run through 1993. */

/* CRSP policies to exclude: note that it is available through 1990 only */
%let crsp_policy_to_exclude='C & I','Bal','Bonds','Pfd','B & P','GS','MM','TFM';

/* lipper classes to include */

%let lipper_class=('EIEI','G','LCCE','LCGE','LCVE','MCCE','MCGE','MCVE',

                           'MLCE','MLGE','MLVE','SCCE','SCGE','SCVE');

%let lipper_obj_cd=('CA','EI','G','GI','MC','MR','SG');

/* strategic insight classes to include */

%let si_obj_cd=('AGG','GMC','GRI','GRO','ING','SCG');

/* weisenberger classes to include */

%let wbrger_obj_cd=('G','GCI','IEQ','LTG','MCG','SCG');



 
/* retain latest style for every crsp_fundno */

data fund_style; set crsp.fund_style;

      format lipper_classX $4.lipper_obj_cdX $3. si_obj_cdX $3. wbrger_obj_cdX $5.;

      by crsp_fundno;

      %macro temp (var=);

            retain &var.X;

            if first.crsp_fundno then &var.X = &var;

            else if &var ne '' then &var.X = &var;

      %mend temp;

      %temp(var=lipper_class);

      %temp(var=lipper_obj_cd);

      %temp(var=si_obj_cd);

      %temp(var=wbrger_obj_cd);

run;


data latest_style (rename=(lipper_classX=lipper_class lipper_obj_cdX=lipper_obj_cd

      si_obj_cdX=si_obj_cd wbrger_obj_cdX=wbrger_obj_cd)); set fund_style;

      drop lipper_class lipper_obj_cd si_obj_cd wbrger_obj_cd;

      by crsp_fundno;

      if last.crsp_fundno;

      keep crsp_fundno lipper_classX lipper_obj_cdX si_obj_cdX wbrger_obj_cdX crsp_obj_cd;

run;

 

/* keep most recent name of every share class */

data names; set crsp.fund_names (where=(fund_name ne ''));

      by crsp_fundno;

      if last.crsp_fundno;

      keep crsp_fundno fund_name index_fund_flag;

run;

/* domestic equity mutual funds: this borrows from return_gap.sas sample program on

   WRDS, http://goo.gl/DB1iz (you have to be a WRDS member to access that link) */

data funds; set fund_style (keep=crsp_fundno si_obj_cd wbrger_obj_cd policy lipper_class

      lipper_obj_cd where=(policy not in (&crsp_policy_to_exclude)));

      long_way = 1;

      dummy = 0;

      if lipper_class in &lipper_class or lipper_obj_cd in (&lipper_obj_cd) then output;

      else if missing(lipper_class)=1 and missing(lipper_obj_cd)=1 and

            si_obj_cd in &si_obj_cd then output;

      else if missing(lipper_class)=1 and missing(lipper_obj_cd)=1 and missing(si_obj_cd)=1

            and wbrger_obj_cd in &wbrger_obj_cd then output;

      /* note that these are unnecessary: for all but seven funds, crsp_fundnos are

         identified as equity funds without these statements, and none of the seven

         funds that have all dummy = 1 (and no dummy = 0) cases is a domestic

         diversified equity funds, so actually that merging to get avrcs is not needed */

      /* else if missing(lipper_class)=1 and missing(lipper_obj_cd)=1 and missing(si_obj_cd)=1

            and missing(wbrger_obj_cd)=1 and policy='CS' then do;

            dummy = 1; output;end;

      else if missing(lipper_class)=1 and missing(lipper_obj_cd)=1 and missing(si_obj_cd)=1

            and missing(wbrger_obj_cd)=1 and missing(policy)=1 and 80<=avrcs<=105 then do;

            dummy = 1; output; end; */

      keep crsp_fundno long_way;

run;


proc sort data = funds nodupkey; by crsp_fundno; run;


/* shorter way of identifying objectives using crsp_obj_cd variable */

data funds2; set crsp.fund_style;

      if substr(crsp_obj_cd,1,1) = 'E'; /* equity */

      if substr(crsp_obj_cd,2,1) = 'D'; /* domestic */

      if substr(crsp_obj_cd,3,1) in ('C','Y'); /* cap-based or style */

      if substr(crsp_obj_cd,3,2) not in ('YH','YS'); /* exclude hedged, short */

      if si_obj_cd ne 'OPI'; /* exclude option income */

      short_way = 1;

      keep crsp_fundno short_way;

run;

 

proc sort data = funds2 nodupkey; by crsp_fundno; run;

 

/* there are only 85 funds that don't overlap between long way and short way: all

   of them are in the CRSP sample (the one obtained using crsp_obj_cd) but not in mine:

   all of them appear to have changed style to international or are otherwise international */

data funds3; merge funds funds2 latest_style names;

      by crsp_fundno;

      if long_way = 1 or short_way = 1;

      if long_way = short_way then delete;

run;

 

/* look for funds that have flip-flopped their style */

proc sql;

      create table funds4 as select a.*, b.crsp_obj_cd

      from funds as a left join fund_style (keep=crsp_fundno crsp_obj_cd begdt) as b

      on a.crsp_fundno = b.crsp_fundno

      order by a.crsp_fundno, begdt;

quit;

 

data funds4; set funds4;

      if substr(crsp_obj_cd,1,3) not in ('EDC','EDY') then flipper = 1;

      else flipper = 0;

run;

 

proc sql;

      create table funds5 as select crsp_fundno, max(flipper) as flipper from funds4

      group by crsp_fundno;

quit;

 

/* identify index and target date funds and drop them from the sample */

data funds6; merge funds5 (in=in1) names;

      by crsp_fundno;

      if in1;

run;

 

proc sql;

      create table funds7 (drop=index_fund_flag) as select * from funds6 group by crsp_fundno

      having count(index_fund_flag) = 0;

quit;

 

data funds8; set funds7;

      format namex $140.;

      namex = lowcase(fund_name);

      if max(index(namex,'index'), index(namex,'s&p')) = 0;

      if max(index(namex,'idx'), index(namex,'dfa'), index(namex,'program')) = 0;

      if max(indexw(namex,'etf'),index(namex,'exchange traded'),

            index(namex,'exchange-traded')) = 0;

      if max(index(namex,'target'),index(namex,'2005'),index(namex,'2005'),

            index(namex,'2010'),index(namex,'2015'),index(namex,'2020'),index(namex,'2025'),

            index(namex,'2030'),index(namex,'2035'),index(namex,'2040'),

            index(namex,'2045'),index(namex,'2050'),index(namex,'2055')) = 0;

      drop namex fund_name;

run;

 

/* group into funds using mflinks and exclude flippers: drops sample slightly. there are

   some unusual observations where some share classes change style while other share

   classes in the same fund do not (e.g., wficn=100001) */

proc sql;

      create table equity_funds (where=(wficn ne .)) as

      select b.wficn, a.crsp_fundno from funds8 as a left join mydata.mflink1 as b

      on a.crsp_fundno=b.crsp_fundno

      group by b.wficn having max(flipper) = 0 order by crsp_fundno;

quit;


/* delete unneeded datasets */

proc datasets nowarn nolist nodetails;

      delete funds funds2-funds8 fund_style latest_style names;

run; quit;




data tmpsum; set crspq.fund_summary2;
qend=intnx('qtr',caldt,0,'E'); 
if missing(tna_latest) then tna_latest=0;
format qend yymmdd10.;
keep crsp_fundno crsp_portno qend caldt; 
run;

proc sort data=tmpsum; by crsp_fundno qend descending caldt; run;
proc sort data=tmpsum nodupkey; by crsp_fundno qend ; run;



libname storage '/scratch/ou/wangtong';
data tmpret; set crspq.daily_nav_ret; qend=intnx('qtr',caldt,-1,'E'); run;

proc sql;
create table mfret
as select a.*
from tmpret a inner join 
equity_funds b 
on a.crsp_fundno=b.crsp_fundno;
quit;

proc sql;
create table mfq
as select distinct crsp_fundno, intnx('qtr',qend,1,'E') as qend
from mfret;
quit;

proc sql;
create table mfq
as select a.*, b.crsp_portno
from mfq a left join tmpsum b 
on a.qend=b.qend
and a.crsp_fundno=b.crsp_fundno;
quit;

proc sql;
create table mfq(where=(not missing(optno)))
as select a.crsp_fundno, intnx('qtr',a.qend,-1,'E') as qend, b.crsp_portno as optno
from mfq(where=(not missing(crsp_portno))) a left join storage.mfoptions(where=(not missing(crsp_portno))) b 
on a.qend=b.qend
and a.crsp_portno=b.crsp_portno;
quit;


proc sql;
create table mfret
as select a.*, b.optno
from mfret a left join mfq b 
on a.qend=b.qend
and a.crsp_fundno=b.crsp_fundno;
quit;

data mfret ;set mfret; where missing(optno);run;


data monthlyret; set crsp.monthly_tna_ret_nav; qend=intnx('qtr',caldt,0,'E');
proc sort data=monthlyret; by crsp_fundno qend descending caldt; run;
proc sort data=monthlyret nodupkey out=quarterlyret; by crsp_fundno qend; run;
 


proc sql;
create table quarterlyret
as select a.*, b.wficn
from quarterlyret a left join equity_funds b 
on a.crsp_fundno=b.crsp_fundno
order by a.qend, b.wficn;
quit;

proc means data=quarterlyret(where=(not missing(wficn))) noprint; by qend wficn; var mtna; output out=quatertna sum=mtna; run;

 
 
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
create table mfret
as select a.*, b.r_me/100 as r_me, b.r_ia/100 as r_ia, b.r_roe/100 as r_roe, b.r_eg/100 as r_eg
from mfret a left join storage.q5day b 
on a.caldt=b.date;
quit;


%include '/home/ou/wangt657/Daynightreturn/Macros/winsor.sas';
%winsor(mfret, mfretwin, crsp_fundno, dret 
, winsor, .5 99.5);


proc sort data=mfretwin; by crsp_fundno qend; run;
proc reg data=mfretwin(where=(not missing(ret) and not missing(dret) and not missing(umd))) 
edf outest=tmp2 noprint;
by crsp_fundno qend;
model dret=ret mktrf smb hml umd;
run;/*smb hml umd */


proc sql;
create table tmp2
as select a.*, b.mtna
from tmp2 a left join quarterlyret b on 
a.crsp_fundno=b.crsp_fundno
and a.qend=b.qend;
quit; 

proc sql;
create table tmp2
as select a.*, b.wficn
from tmp2 a inner join 
equity_funds b 
on a.crsp_fundno=b.crsp_fundno;
quit;

proc sql;
create table tmp2
as select a.*, b.mtna as porttna
from tmp2 a left join quatertna b 
on a.qend=b.qend
and a.wficn=b.wficn;
quit; 


proc sort data=tmp2; by qend; run;
proc means data=tmp2(where=(qend>'1jan2001'd and _edf_>=39 and not missing(mtna) and porttna>=10 ))
 noprint;
by qend; weight mtna;  var ret mktrf smb hml umd; output out=tmp3 mean=ret mktrf smb hml umd; run;

data tmp3; set tmp3; format qend yymmdd10.; run;

proc model data=tmp3(where=(qend>='1jan2001'd and _freq_>1000 ));
  instruments /intonly;
   ret = a0;
   mktrf=a1;
   smb=a2;
   hml=a3;
   umd=a4;
   fit ret mktrf smb hml umd/ gmm kernel=(bart, 5, 0) vardef=n;
   ods output ParameterEstimates=AverageLoadings;  
run;

proc sql;
create table tmppred
as select a.*, b.ret as lagret, b.mktrf as lagmktrf, b.smb as lagsmb,
 b.hml as laghml, b.umd as lagumd, b._edf_ as lagedf
from tmp2 a left join tmp2 b 
on a.crsp_fundno=b.crsp_fundno
and intck('qtr', b.qend,a.qend)=1;
quit;

%winsor(tmppred, tmppredwin, qend, lagret lagmktrf lagsmb laghml lagumd 
, winsor, .5 99.5);

 %include '/home/ou/wangt657/mymacros/crsreg.sas'; 
 
 %crsreg(tmppredwin, ret, qend,  lagret lagmktrf lagsmb laghml lagumd,
 mfcrs1, 3, 0 1 2, mtna, qend>'1jan2001'd and _edf_>=39 and lagedf>=39 and not missing(mtna) and porttna>=10, 3, enddate='1jan2024'd, begindate='1jan2001'd, nedf=500, showstar=0, digit=4);

 %crsreg(tmppredwin, mktrf, qend,  lagret lagmktrf lagsmb laghml lagumd,
 mfcrs2, 3, 0 1 2, mtna, qend>'1jan2001'd and _edf_>=39 and lagedf>=39 and not missing(mtna) and porttna>=10, 3, enddate='1jan2024'd, begindate='1jan2001'd, nedf=500, showstar=0, digit=4);

 %crsreg(tmppredwin, smb, qend,  lagret lagmktrf lagsmb laghml lagumd,
 mfcrs3, 3, 0 1 2, mtna, qend>'1jan2001'd and _edf_>=39 and lagedf>=39 and not missing(mtna) and porttna>=10, 3, enddate='1jan2024'd, begindate='1jan2001'd, nedf=500, showstar=0, digit=4);

 %crsreg(tmppredwin, hml, qend,  lagret lagmktrf lagsmb laghml lagumd,
 mfcrs4, 3, 0 1 2, mtna, qend>'1jan2001'd and _edf_>=39 and lagedf>=39 and not missing(mtna) and porttna>=10, 3, enddate='1jan2024'd, begindate='1jan2001'd, nedf=500, showstar=0, digit=4);

 %crsreg(tmppredwin, umd, qend,  lagret lagmktrf lagsmb laghml lagumd,
 mfcrs5, 3, 0 1 2, mtna, qend>'1jan2001'd and _edf_>=39 and lagedf>=39 and not missing(mtna) and porttna>=10, 3, enddate='1jan2024'd, begindate='1jan2001'd, nedf=500, showstar=0, digit=4);

proc sort data=estmfcrs1; by ind _name_; run;
proc sort data=estmfcrs2; by ind _name_; run;
proc sort data=estmfcrs3; by ind _name_; run;
proc sort data=estmfcrs4; by ind _name_; run;
proc sort data=estmfcrs5; by ind _name_; run;

data predcrs;
merge estmfcrs1(drop=parameter rename=(coef=coef1)) 
estmfcrs2(drop=parameter paraname rename=(coef=coef2))
estmfcrs3(drop=parameter paraname rename=(coef=coef3))
estmfcrs4(drop=parameter paraname rename=(coef=coef4))
estmfcrs5(drop=parameter paraname rename=(coef=coef5));
by ind _name_;
run;


proc reg data=mfretwin(where=(not missing(ret) and not missing(dret) and not missing(umd))) 
edf outest=tmp2 noprint;
by crsp_fundno qend;
model dret=ret mktrf smb hml umd rmw cma;
run;

proc sql;
create table tmp2
as select a.*, b.mtna
from tmp2 a left join quarterlyret b on 
a.crsp_fundno=b.crsp_fundno
and a.qend=b.qend;
quit; 

proc sql;
create table tmp2
as select a.*, b.wficn
from tmp2 a inner join 
equity_funds b 
on a.crsp_fundno=b.crsp_fundno;
quit;

proc sql;
create table tmp2
as select a.*, b.mtna as porttna
from tmp2 a left join quatertna b 
on a.qend=b.qend
and a.wficn=b.wficn;
quit; 


proc sort data=tmp2; by qend; run;
proc means data=tmp2(where=(qend>'1jan2001'd and _edf_>=37 and not missing(mtna) and porttna>=10 ))
 noprint;
by qend; weight mtna;  var ret mktrf smb hml umd rmw cma; output out=tmp3 mean=ret mktrf smb hml umd  rmw cma; run;

data tmp3; set tmp3; format qend yymmdd10.; run;

proc model data=tmp3(where=(qend>='1jan2001'd and _freq_>1000 ));
  instruments /intonly;
   ret = a0;
   mktrf=a1;
   smb=a2;
   hml=a3;
   umd=a4;
   rmw=a5;
   cma=a6;
   fit ret mktrf smb hml umd rmw cma/ gmm kernel=(bart, 5, 0) vardef=n;
   ods output ParameterEstimates=AverageLoadingsff6;  
run;


proc reg data=mfretwin(where=(not missing(ret) and not missing(dret) and not missing(r_ia))) 
edf outest=tmp2 noprint;
by crsp_fundno qend;
model dret=ret mktrf r_me r_ia r_roe r_eg;
run;

proc sql;
create table tmp2
as select a.*, b.mtna
from tmp2 a left join quarterlyret b on 
a.crsp_fundno=b.crsp_fundno
and a.qend=b.qend;
quit; 

proc sql;
create table tmp2
as select a.*, b.wficn
from tmp2 a inner join 
equity_funds b 
on a.crsp_fundno=b.crsp_fundno;
quit;

proc sql;
create table tmp2
as select a.*, b.mtna as porttna
from tmp2 a left join quatertna b 
on a.qend=b.qend
and a.wficn=b.wficn;
quit; 


proc sort data=tmp2; by qend; run;
proc means data=tmp2(where=(qend>'1jan2001'd and _edf_>=38 and not missing(mtna) and porttna>=10 ))
 noprint;
by qend; weight mtna;  var ret mktrf r_me r_ia r_roe r_eg; output out=tmp3
 mean=ret mktrf r_me r_ia r_roe r_eg; run;

data tmp3; set tmp3; format qend yymmdd10.; run;

proc model data=tmp3(where=(qend>='1jan2001'd and _freq_>1000 ));
  instruments /intonly;
   ret = a0;
   mktrf=a1;
   r_me=a2;
   r_ia=a3;
   r_roe=a4;
   r_eg=a5;
   fit ret mktrf r_me r_ia r_roe r_eg/ gmm kernel=(bart, 5, 0) vardef=n;
   ods output ParameterEstimates=AverageLoadingsq5;  
run;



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
as select distinct a.*,  exp(sum(log(1+b.r_me/100)))-1 as r_me, exp(sum(log(1+b.r_ia/100)))-1 as r_ia,
exp(sum(log(1+b.r_roe/100)))-1 as r_roe,  exp(sum(log(1+b.r_eg/100)))-1 as r_eg
from factorswk a 
left join storage.q5day b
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


data expanded;
   set mfretwin(keep=crsp_fundno caldt);
   do lag_days = 0 to 6;
      lagdate = caldt - lag_days;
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
b.cma, b.mktrf, b.ret, b.dvix, b.ndate as ndf, b.r_me, b.r_roe, b.r_ia, b.r_eg
from mfretwinwk a left join factorswk b
on a.caldt=b.date;
quit; 

data mfretwinwk; set mfretwinwk; where ndf=nd;  qend=intnx('qtr',caldt,-1,'E'); run;

proc sort data=mfretwinwk; by crsp_fundno qend; run;
proc reg data=mfretwinwk(where=(not missing(ret) and not missing(dret) and not missing(umd))) 
edf outest=tmp2 noprint;
by crsp_fundno qend;
model dret=ret mktrf smb hml umd;
run;


proc sql;
create table tmp2
as select a.*, b.mtna
from tmp2 a left join quarterlyret b on 
a.crsp_fundno=b.crsp_fundno
and a.qend=b.qend;
quit; 

proc sql;
create table tmp2
as select a.*, b.wficn
from tmp2 a inner join 
equity_funds b 
on a.crsp_fundno=b.crsp_fundno;
quit;

proc sql;
create table tmp2
as select a.*, b.mtna as porttna
from tmp2 a left join quatertna b 
on a.qend=b.qend
and a.wficn=b.wficn;
quit; 


proc sort data=tmp2; by qend; run;
proc means data=tmp2(where=(qend>'1jan2001'd and _edf_>=39 and not missing(mtna) and porttna>=10 ))
 noprint;
by qend; weight mtna;  var ret mktrf smb hml umd; output out=tmp3 mean=ret mktrf smb hml umd; run;

data tmp3; set tmp3; format qend yymmdd10.; run;

proc model data=tmp3(where=(qend>='1jan2001'd and _freq_>1000 ));
  instruments /intonly;
   ret = a0;
   mktrf=a1;
   smb=a2;
   hml=a3;
   umd=a4;
   fit ret mktrf smb hml umd/ gmm kernel=(bart, 5, 0) vardef=n;
   ods output ParameterEstimates=AverageLoadingswk;  
run;


proc export data=AverageLoadings
 outfile="&workpath/tables/&tablefolder/Mutual_Fund_Factor_Loadings.xlsx"
dbms=xlsx replace; run;

proc export data=AverageLoadingswk
 outfile="&workpath/tables/&tablefolder/Mutual_Fund_Factor_Loadingswk.xlsx"
dbms=xlsx replace; run;

proc export data=AverageLoadingsff6
 outfile="&workpath/tables/&tablefolder/Mutual_Fund_Factor_Loadingsff6.xlsx"
dbms=xlsx replace; run;
proc export data=AverageLoadingsq5
 outfile="&workpath/tables/&tablefolder/Mutual_Fund_Factor_Loadingsq5.xlsx"
dbms=xlsx replace; run;

proc export data=predcrs
 outfile="&workpath/tables/&tablefolder/Mutual_Fund_Factor_Loadings_Auto.xlsx"
dbms=xlsx replace; run;



