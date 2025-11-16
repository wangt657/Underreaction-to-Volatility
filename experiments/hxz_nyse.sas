%macro hxz_nyse;

%let msevars= shrcd exchcd siccd;
%let msfvars =  prc ret shrout;
%let exchlist= 1 2;
    
%include '/wrds/crsp/samples/crspmerge.sas';
   
%crspmerge(s=m,start=01jan1980,end=30jun2023,
sfvars=&msfvars,sevars=&msevars,filters=exchcd in (1 2 3));
    
 proc sql; create table crsp_m
 as select a.*, b.dlret,
  sum(1,ret)*sum(1,dlret)-1 as retadj "Return adjusted for delisting",
  abs(a.prc)*a.shrout as MEq 'Market Value of Equity'
 from Crsp_m a left join crsp.msedelist(where=(missing(dlret)=0)) b
 on a.permno=b.permno and
    intnx('month',a.date,0,'E')=intnx('month',b.DLSTDT,0,'E')
 order by a.date, a.permco, MEq;
quit;

data crsp_m (drop = Meq); set crsp_m;
  by date permco Meq;
  retain ME;
  if first.permco and last.permco then do;
    ME=meq;
  output; /* most common case where a firm has a unique permno*/
  end;
  else do ;
    if  first.permco then ME=meq;
    else ME=sum(meq,ME);
    if last.permco then output;
  end;
run;
    
/* There should be no duplicates*/
proc sort data=crsp_m nodupkey; by permno date;run;
    
proc sql;
create table mom
as select distinct a.permno, a.date, exp(sum(log(1+b.ret)))-1 as mom, count(b.date) as nmom
from crsp_m(keep=permno date exchcd where=(exchcd in (&exchlist))) a left join crsp_m(keep=permno date ret) b 
on a.permno=b.permno
and 2<=intck('month',b.date,a.date)<=13
group by a.permno,a.date;
quit;

proc sql;
create table crsp_m
as select a.*, b.mom, b.nmom
from crsp_m(where=(exchcd in (&exchlist))) a left join mom(where=(nmom=12)) b 
on a.permno=b.permno
and a.date=b.date;
quit;
    
proc sql;
create table crsp_m
as select a.*, b.eg
from crsp_m(drop=prc dlret) a left join storage.mon_eg_2023 b 
on a.permno=b.permno
and intck('month',b.date,a.date)=0;
quit; 

proc sql;
create table crsp_m
as select a.*, b.roe
from crsp_m a left join storage.mon_roe_2023 b 
on a.permno=b.permno
and intck('month',b.date,a.date)=0;
quit; 

data crsp_m ;set crsp_m; if month(date)>6 then year=year(date); else year=year(date)-1; run;

proc sql;
create table  crsp_m
as select a.*, b.ia
from crsp_m a left join storage.jun_ia_2023 b
on a.permno=b.permno
and a.year=b.form_year;
quit; 
   

proc sql;
create table crsp_m
as select a.*, b.me
from crsp_m(drop=shrout me) a left join crsp_m(keep=permno date me) b 
on a.permno=b.permno
and intck('month',b.date,a.date)=1;
quit;

proc sort data=crsp_m; by date; run;
proc univariate data=crsp_m noprint;
  where exchcd=1 and shrcd in (10,11) and (not (6000 <= siccd <= 6999));
  var ME eg roe ia; * ME is Market Equity at the end of June;
  by date; /*at june;*/
  output out=nyse_breaks median = SIZEMEDN pctlpre=ME eg roe ia pctlpts=30 70;
run;
proc univariate data=crsp_m noprint;
  where exchcd=1 and shrcd in (10,11) and nmom=12;
  var mom; * ME is Market Equity at the end of June;
  by date; /*at june;*/
  output out=nyse_breaks2 pctlpre=mom pctlpts=30 70;
run;


proc sql;
  create table crsp_m2 as
  select a.*, b.sizemedn, b.eg30, b.eg70, b.roe30, b.roe70, b.ia30, b.ia70
  from crsp_m as a, nyse_breaks as b
  where a.date=b.date;
quit;
proc sql;
  create table crsp_m2 as
  select a.*,  b.mom30, b.mom70
  from crsp_m2 as a, nyse_breaks2 as b
  where a.date=b.date;
quit;

data crsp_m2 ; set crsp_m2; 

 if eg <= eg30 then           egport = 'Leg';
 else if eg30 < eg <= eg70 then egport = 'Meg' ;
 else if eg  > eg70 then          egport = 'Heg';
 else egport='';
 if missing(eg) then egport='';
 
 if roe <= roe30 then           roeport = 'Lroe';
 else if roe30 < roe <= roe70 then roeport = 'Mroe' ;
 else if roe  > roe70 then          roeport = 'Hroe';
 else roeport='';
 if missing(roe) then roeport='';
 
 if ia <= ia30 then           iaport = 'Lia';
 else if ia30 < ia <= ia70 then iaport = 'Mia' ;
 else if ia  > ia70 then          iaport = 'Hia';
 else iaport='';
 if missing(ia) then iaport='';
 
 if mom <= mom30 then           momport = 'Lmom';
 else if mom30 < mom <= mom70 then momport = 'Mmom' ;
 else if mom  > mom70 then          momport = 'Hmom';
 else momport='';
 if missing(mom) then momport='';
 
 if 0 <= ME <= sizemedn     then sizeport = 'S';
 else if ME > sizemedn      then sizeport = 'B';
 else sizeport='';
 
keep permno date sizeport egport roeport iaport momport retadj me exchcd shrcd siccd nmom;
run;

proc sort data=crsp_m2; by date sizeport egport; run;
proc means data=crsp_m2 noprint;
 where me>0 and  exchcd in (1,2,3)
      and shrcd in (10,11) and (not (6000 <= siccd <= 6999));
 by date sizeport egport;
 var retadj;
 weight me;
 output out=vwret (drop= _type_ _freq_ ) mean=vwret n=n_firms;
run;

proc sort data=crsp_m2; by date sizeport roeport; run;
proc means data=crsp_m2 noprint;
 where me>0 and  exchcd in (1,2,3)
      and shrcd in (10,11) and (not (6000 <= siccd <= 6999));
 by date sizeport roeport;
 var retadj;
 weight me;
 output out=vwretb (drop= _type_ _freq_ ) mean=vwret n=n_firms;
run;


proc sort data=crsp_m2; by date sizeport momport; run;
proc means data=crsp_m2 noprint;
 where me>0 and  exchcd in (1,2,3)
      and shrcd in (10,11) and nmom=12;
 by date sizeport momport;
 var retadj;
 weight me;
 output out=vwretc (drop= _type_ _freq_ ) mean=vwret n=n_firms;
run;

proc sort data=crsp_m2; by date sizeport iaport; run;
proc means data=crsp_m2 noprint;
 where me>0 and  exchcd in (1,2,3)
      and shrcd in (10,11) and (not (6000 <= siccd <= 6999));
 by date sizeport iaport;
 var retadj;
 weight me;
 output out=vwretd (drop= _type_ _freq_ ) mean=vwret n=n_firms;
run;



proc transpose data=vwret(keep=date sizeport egport vwret)
 out=vwret2 (drop=_name_ _label_);
 by date ;
 ID sizeport egport;
 Var vwret;
run;

proc transpose data=vwretb(keep=date sizeport roeport vwret)
 out=vwretb2 (drop=_name_ _label_);
 by date ;
 ID sizeport roeport ;
 Var vwret;
run;

proc transpose data=vwretc(keep=date sizeport momport vwret)
 out=vwretc2 (drop=_name_ _label_);
 by date ;
 ID sizeport momport ;
 Var vwret;
run;

proc transpose data=vwretd(keep=date sizeport iaport vwret)
 out=vwretd2 (drop=_name_ _label_);
 by date ;
 ID sizeport iaport ;
 Var vwret;
run;

data hxz_factors_eg;
set vwret2;
 WH = (bheg + sheg)/2  ;
 WL = (sleg + bleg)/2 ;
 WHML = WH - WL;
 WB = (bleg + bmeg + bheg)/3 ;
 WS = (sleg + smeg + sheg)/3 ;
 WSMB = WS - WB;
 label WH   = 'WRDS High'
       WL   = 'WRDS Low'
       WHML = 'WRDS HML'
       WS   = 'WRDS Small'
       WB   = 'WRDS Big'
       WSMB = 'WRDS SMB';
run;

data hxz_factors_roe;
set vwretb2;
 WH = (bhroe + shroe)/2  ;
 WL = (slroe + blroe)/2 ;
 WHML = WH - WL;
 WB = (blroe + bmroe + bhroe)/3 ;
 WS = (slroe + smroe + shroe)/3 ;
 WSMB = WS - WB;
 label WH   = 'WRDS High'
       WL   = 'WRDS Low'
       WHML = 'WRDS HML'
       WS   = 'WRDS Small'
       WB   = 'WRDS Big'
       WSMB = 'WRDS SMB';
run;


data hxz_factors_ia;
set vwretd2;
 WH = (bhia + shia)/2  ;
 WL = (slia + blia)/2 ;
 WHML = WH - WL;
 WB = (blia + bmia + bhia)/3 ;
 WS = (slia + smia + shia)/3 ;
 WSMB = WS - WB;
 label WH   = 'WRDS High'
       WL   = 'WRDS Low'
       WHML = 'WRDS HML'
       WS   = 'WRDS Small'
       WB   = 'WRDS Big'
       WSMB = 'WRDS SMB';
run;

data storage.umd_nyse;
set vwretc2;
 WH = (bhmom + shmom)/2  ;
 WL = (slmom + blmom)/2 ;
 umd = WH - WL;
 monthend=intnx('month',date,0,'E');
run;

proc sql;
create table storage.hxz_nyse
as select a.date, a.whml as eg, a.wsmb as meeg, b.whml as roe, b.wsmb as meroe
from hxz_factors_eg a left join hxz_factors_roe b 
on a.date=b.date;
quit;
proc sql;
create table storage.hxz_nyse
as select a.*, -1*b.whml as ia, b.wsmb as meia
from storage.hxz_nyse a left join hxz_factors_ia b 
on a.date=b.date;
quit;

data storage.hxz_nyse;
set storage.hxz_nyse;
me=mean(meroe,meeg,meia);
monthend=intnx('month',date,0,'E');
drop meroe meeg meia;
run;


%sysmacdelete crspmerge;
%mend hxz_nyse;
