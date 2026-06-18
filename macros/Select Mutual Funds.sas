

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
  
libname mydata '/home/ou/wangt657/data';
proc sql;

      create table equity_funds (where=(wficn ne .)) as

      select b.wficn, a.crsp_fundno from funds8 as a left join mydata.mflink1 as b

      on a.crsp_fundno=b.crsp_fundno

      group by b.wficn having max(flipper) = 0 order by crsp_fundno;

quit;

 


data returns1; merge equity_funds (in=in1) crsp.monthly_tna_ret_nav (drop=mnav);

      by crsp_fundno;

      if in1 = 1;

      if wficn ne .;

      if mtna < 0 then mtna = .;

      mtna = mtna + 0;

      mret = mret + 0;


      retain tna;

      if first.crsp_fundno or mtna ne . then tna = mtna;

      rename caldt=date;

      drop mtna;

run;

 

proc sql;

      create table returns2 as select a.*, b.exp_ratio

      from returns1 (rename=(tna=mtna)) as a left join crsp.fund_fees as b

      on a.crsp_fundno=b.crsp_fundno and date between b.begdt and b.enddt

      order by crsp_fundno, date;

quit;

 


data returns2; set returns2;

      by crsp_fundno date;

      if exp_ratio = -99 then exp_ratio=.;

      weight = lag(mtna);

      if first.crsp_fundno then weight = mtna;

      rret=sum(mret,exp_ratio/12);
      
      date=intnx('month',date,0,'E');
      format date yymmdd10.;

      drop exp_ratio;

run;
/*keep quarter end month */


data tmpsum; set crspq.fund_summary2;qend=intnx('qtr',caldt,0,'E'); 
if missing(tna_latest) then tna_latest=0;
keep crsp_fundno crsp_portno index_fund_flag tna_latest per_com caldt qend; 
run;

proc sort data=tmpsum; by crsp_fundno qend descending caldt; run;
proc sort data=tmpsum nodupkey; by crsp_fundno qend ; run;

data tmpsum; set tmpsum; caldt=qend; run;

proc sql;
create table mfund_woptions
as select a.caldt, a.crsp_fundno
from tmpsum a, storage.mfoptions b 
where a.crsp_portno=b.crsp_portno
and a.caldt=b.qend;
quit;

proc sql;
create table returns3(where=(noptfund=0))
as select a.*, count(b.crsp_fundno) as noptfund
from returns2 a left join mfund_woptions b 
on a.crsp_fundno=b.crsp_fundno
and intck('qtr',b.caldt,a.date)=0
group by a.wficn, a.date;
quit;


data tmpret; set crspq.daily_nav_ret; mend=intnx('month',caldt,0,'E'); run;

proc sql;
create table returnsdaily
as select a.*, b.weight, b.wficn
from tmpret a left join returns3 b 
on a.crsp_fundno=b.crsp_fundno
and a.mend=b.date;
quit;

data returnsdaily; set returnsdaily; where weight^=.; run;


/*aggregate share classes*/ 


proc sort data = returns3; by wficn date; run;

data multiclass1 oneclass; set returns3;

      by wficn date;

      if first.date=0 or last.date=0 then output multiclass1;

      else output oneclass;

run;

 
proc sql;

      create table multiclass2

      as select wficn, date, sum(mret*weight)/sum(weight) as mret,

      sum(mtna) as mtna, sum(rret*weight)/sum(weight) as rret

      from multiclass1 group by wficn, date;

quit;

 
data returns; set oneclass (drop=weight) multiclass2;

      rename mret=ret mtna=tna;

      drop crsp_fundno;

run;

proc sort data = returns nodupkey; by wficn date; run;




proc sort data = returnsdaily; by wficn caldt; run;

data multiclass1 oneclass; set returnsdaily;

      by wficn caldt;

      if first.caldt=0 or last.caldt=0 then output multiclass1;

      else output oneclass;

run;

 
proc sql;

      create table multiclass2

      as select wficn, caldt, sum(dret*weight)/sum(weight) as dret

      from multiclass1 group by wficn, caldt;

quit;

 
data returns_daily; set oneclass (keep=wficn caldt dret) multiclass2;

run;

 
proc sort data = returns_daily nodupkey; by wficn caldt; run;


proc sql;
create table returns_daily
as select a.*, b.tna 
from returns_daily a left join returns(where=(month(date) in (3 6 9 12))) b 
on a.wficn=b.wficn
and intck('qtr', b.date, a.caldt)=1;
quit;
 

proc datasets nowarn nolist nodetails;

      delete funds funds2-funds8 fund_style latest_style names;

run; quit;

proc datasets nowarn nolist nodetails;

      delete multiclass1 multiclass2 oneclass returns1 returns2;

quit;




proc sql;
create table returns_daily1
as select a.*, b.ret, b.mktrf, b.dvix
from returns_daily(where=(tna>15)) a left join storage.vixportd(where=(port="port5_1" )) b 
on a.caldt=b.futdate;
quit;

proc sql;
create table returns_daily1
as select a.*, b.smb, b.hml, b.umd, b.rmw, b.cma, intnx('qtr',a.caldt,0,'E') as qend
from returns_daily1 a left join ff.fivefactors_daily b 
on a.caldt=b.date;
quit;

proc sort data=returns_daily1; by wficn qend; run;
proc reg data=returns_daily1(where=(not missing(ret) and not missing(dret) and not missing(umd))) 
edf outest=tmp2 noprint;
by wficn qend;
model dret=mktrf ret  smb hml umd ;
run;


ods exclude all;          /* suppress all displayed output */
proc model data=tmp2(where=(qend>'1jan2000'd and _edf_>50 ));
   parms a0;
   ret = a0;
   fit ret / white;
    *weight tna_latest;
   ods output ParameterEstimates=pe_white;  /* capture coef + t, etc. */
run;
quit;
ods exclude none;         /* re-enable output */





proc reg data=returns_daily1(where=(not missing(ret) and not missing(dret) and not missing(umd))) edf 
outest=tmp2 noprint;
by wficn qend;
model dret=mktrf dvix smb hml umd ;
run;



ods exclude all;          /* suppress all displayed output */
proc model data=tmp2(where=(qend>'1jan1986'd and _edf_>50));
   parms a0;
   dvix= a0;
   fit dvix / white;
   * weight tna_latest;
   ods output ParameterEstimates=pe_white;  /* capture coef + t, etc. */
run;
quit;
ods exclude none;         /* re-enable output */


