%macro fundamentals_annual(beginyear,endyear);
%*compared to fundamentals.sas, this version only calculate annual items and it follows FF method closely;

%local begdate enddate msevars msfvars;

%let begdate = 01JAN&beginyear;
%let enddate = 31Dec&endyear;

 
data comp;
set comp.funda(keep=gvkey fyear datadate cusip indfmt datafmt consol popsrc
    SICH SEQ PSTKRV PSTKL PSTK TXDB ITCB LT TXDB DCVT REVT COGS AT IB PPEGT DLTT 
    INVT ADJEX_C OANCF IVNCF CSHO act ch che lct dlc txp dp xsga xrd gp ni ceq rect xpp drc drlt ap xacc);
by gvkey;
where indfmt='INDL' and datafmt='STD' and consol='C' and popsrc='D'
  and datadate>="&begdate"d;
  /*if SEQ>0;*/  /* Shareholders' Equity */
  PREF=PSTKRV;                      /* Preferred stock - Redemption Value */
  if missing(pref) then PREF=PSTKL; /* Preferred stock - Liquidating Value */
  if missing(pref) then PREF=PSTK;  /* Preferred stock - Carrying Value, Stock (Capital) - Total */
  /*
  seqsub=ceq+pref;
  if missing(seqsub) then seqsub=at-lt;
  if missing(seq) then seq=seqsub;*/ 
  BE = sum(SEQ, TXDB, ITCB, -PREF); /* Deferred taxes  and Investment Tax Credit */
  year = year(datadate);
  label BE = "Book Value of Equity";
  DEBT = sum(LT,PSTK,-TXDB,-DCVT);
  DEBT2=sum(DLTT,DLC);
  chche=sum(ch,che);
  retain count;
  if first.gvkey then count=1;
  else count = count+1;
  drrev=sum(drc,drlt);
  /*if BE<0 then BE=.;*/
  /* Daniel and Titman (JF 1997):                                                   */
  /* BE = stockholders' equity + deferred taxes + investment tax credit - Preferred Stock */
 label datadate = "Fiscal Year End Date";
 keep gvkey datadate fyear year count sich ib pref chche BE DEBT REVT COGS AT DLTT IB PPEGT INVT OANCF IVNCF ADJEX_C 
 CSHO act ch lct dlc txp dp lt seq xsga xrd gp ni rect xpp ap xacc drrev debt2;
run;
    
/************************ Part 2: CRSP **********************************/
/* Create a CRSP Subsample with Monthly Stock and Event Variables       */
/* This procedure creates a SAS dataset named "CRSP_M"                  */
/* Restrictions will be applied later                                   */
/* Select variables from the CRSP monthly stock and event datasets      */
%let msevars=ticker ncusip shrcd exchcd;
%let msfvars =  prc ret retx shrout cfacpr cfacshr;
 
%include '/wrds/crsp/samples/crspmerge.sas';

%crspmerge(s=m,start=&begdate,end=&enddate,
sfvars=&msfvars,sevars=&msevars,filters=exchcd in (1,2,3));
    
/* CRSP_M is sorted by date and permno and has historical returns     */
/* as well as historical share codes and exchange codes               */
/* Add CRSP delisting returns */
proc sql; create table crspm2
 as select a.*, b.dlret,
  sum(1,ret)*sum(1,dlret)-1 as retadj "Return adjusted for delisting",
  abs(a.prc)*a.shrout as MEq 'Market Value of Equity'
 from Crsp_m a left join crsp.msedelist(where=(missing(dlret)=0)) b
 on a.permno=b.permno and
    intnx('month',a.date,0,'E')=intnx('month',b.DLSTDT,0,'E')
 order by a.date, a.permco, MEq;
quit;
    
/* There are cases when the same firm (permco) has two or more         */
/* securities (permno) at same date. For the purpose of ME for         */
/* the firm, we aggregated all ME for a given permco, date. This       */
/* aggregated ME will be assigned to the Permno with the largest ME    */
data crspm2a (drop = Meq); set crspm2;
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
proc sort data=crspm2a nodupkey; by permno date;run;
    
/* The next step does 2 things:                                        */
/* - Create weights for later calculation of VW returns.               */
/*   Each firm's monthly return RET t willl be weighted by             */
/*   ME(t-1) = ME(t-2) * (1 + RETX (t-1))                              */
/*     where RETX is the without-dividend return.                      */
/* - Create a File with December t-1 Market Equity (ME)                */

data crspm3 (keep=permno date retadj weight_port ME exchcd shrcd cumretx)
decme (keep = permno date ME rename=(me=DEC_ME) )  ;
     set crspm2a;
 by permno date;
 retain weight_port cumretx me_base;
 Lpermno=lag(permno);
 LME=lag(me);
     if first.permno then do;
     LME=me/(1+retx); cumretx=sum(1,retx); me_base=LME; weight_port=.;end;
     else do;
     if month(date)=7 then do;
        weight_port= LME;
        me_base=LME; /* lag ME also at the end of June */
        cumretx=sum(1,retx);
     end;
     else do;
        if LME>0 then weight_port=cumretx*me_base;
        else weight_port=.;
        cumretx=cumretx*sum(1,retx);
     end; end;
output crspm3;
if month(date)=12 and ME>0 then output decme;
run;
    
/* Create a file with data for each June with ME from previous December */
proc sql;
  create table crspjune as
  select a.*, b.DEC_ME
  from crspm3 (where=(month(date)=6)) as a, decme as b
  where a.permno=b.permno and
  intck('month',b.date,a.date)=6;
quit;
    
/***************   Part 3: Merging CRSP and Compustat ***********/
/* Add Permno to Compustat sample */
proc sql;
  create table ccm1 as
  select a.*, b.lpermno as permno, b.linkprim
  from comp as a, crsp.ccmxpf_linktable as b
  where a.gvkey=b.gvkey
  and substr(b.linktype,1,1)='L' and linkprim in ('P','C')
  and (intnx('month',intnx('year',a.datadate,0,'E'),6,'E') >= b.linkdt)
  and (b.linkenddt >= intnx('month',intnx('year',a.datadate,0,'E'),6,'E')
  or missing(b.linkenddt))
  order by a.datadate, permno, b.linkprim desc;
quit;
    
/*  Cleaning Compustat Data for no relevant duplicates                      */
/*  Eliminating overlapping matching : few cases where different gvkeys     */
/*  for same permno-date --- some of them are not 'primary' matches in CCM  */
/*  Use linkprim='P' for selecting just one gvkey-permno-date combination   */
data ccm1a; set ccm1;
  by datadate permno descending linkprim;
  if first.permno;
run;
    
/* Sanity Check -- No Duplicates */
proc sort data=ccm1a nodupkey; by permno year datadate; run;
    
/* 2. However, there other type of duplicates within the year                */
/* Some companiess change fiscal year end in the middle of the calendar year */
/* In these cases, there are more than one annual record for accounting data */
/* We will be selecting the last annual record in a given calendar year      */
data ccm2a ; set ccm1a;
  by permno year datadate;
  if last.year;
run;
    
/* Sanity Check -- No Duplicates */
proc sort data=ccm2a nodupkey; by permno datadate; run;
    
/* Finalize Compustat Sample                              */
/* Merge CRSP with Compustat data, at June of every year  */
/* Match fiscal year ending calendar year t-1 with June t */
proc sql; create table ccm2_june as
  select a.*, b.BE, b.gvkey, (1000*b.BE)/a.DEC_ME as BEME, b.count,fyear,
  b.datadate, debt,
  REVT ,COGS, AT, IB, PPEGT, INVT, ADJEX_C, CSHO, act, ch, chche, lct, dlc, txp, dp, lt, seq, debt2,
  intck('month',b.datadate, a.date) as dist
  from crspjune a, ccm2a b
  where a.permno=b.permno and intnx('month',a.date,0,'E')=
  intnx('month',intnx('year',b.datadate,0,'E'),6,'E')
  order by a.date;
quit;


proc sql;
create table ccm2_june
as select a.*, b.me/1000 as yendme
from ccm2_june a left join crspm2a b 
on a.permno=b.permno
and intck('month',b.date,a.datadate)=0;
quit;

data ccm2_june;
set ccm2_june;
tobinq=sum(yendme,debt2)/at;
run;

proc sql;
create table ccm2a 
as select a.*, b.shrout*b.cfacshr as shroutadj
from ccm2a a left join crsp_m b 
on a.permno=b.permno
and intck('month',a.datadate,b.date)=0;
quit;

proc sql;
create table ccm2a
as select distinct a.gvkey, b.fyear, a.datadate, a.ib/b.at as roa, a.xrd, a.xrd/b.at as rd, b.at as lagat, (a.at-b.at)/b.at as inv, (gp-xsga+xrd)/a.at as op, gp/a.at as gp,
(a.act-b.act-(a.ch-b.ch)-(a.lct-b.lct-(a.dlc-b.dlc)-(a.txp-b.txp))-a.dp)*2/(a.at+b.at) as acc,
log(a.shroutadj/b.shroutadj) as ni, a.gp/(a.debt) as lev, (a.dltt+a.dlc+a.pref-(b.dltt+b.dlc+b.pref))/b.at as fin,
a.rect, b.rect as lagrect, a.invt, b.invt as laginvt, a.xpp, b.xpp as lagxpp, a.drrev, b.drrev as lagdrrev, a.ap, b.ap as lagap,
a.xacc, b.xacc as lagxacc, a.revt, a.cogs, a.xsga, a.at

from ccm2a(keep=gvkey datadate at ib gp revt xsga xrd fyear act ch chche lct dlc dltt pref txp dp shroutadj debt oancf ivncf  ni be 
rect invt xpp drrev ap xacc revt cogs xsga at) a 
left join ccm2a(keep=gvkey datadate at fyear act ch chche lct dlc dltt pref txp dp shroutadj rect invt xpp drrev ap xacc) b
on a.gvkey=b.gvkey
and a.fyear=b.fyear+1;
quit;    

data ccm2a;
set ccm2a;
drect=sum(rect,-lagrect);
dinvt=sum(invt,-laginvt);
dxpp=sum(xpp,-lagxpp);
ddrrev=sum(drrev,-lagdrrev);
dap=sum(ap,-lagap);
dxacc=sum(xacc,-lagxacc);
cop=sum(revt,-cogs,-xsga, xrd,-drect,-dinvt,-dxpp, drrev,dap,dxacc)/at; 
run;

proc sql;
create table ccm2_june 
as select a.*,  b.inv, b.op, b.gp, b.acc, b.ni, b.lev, b.fin, b.rd, b.xrd, b.lagat, b.roa,
b.cop
from ccm2_june a left join ccm2a b
on a.gvkey=b.gvkey 
and a.datadate=b.datadate;
quit;

data storage.annualfundamentals;
set ccm2_june;
run;


data compqtr;
set comp.fundq(keep=gvkey datadate cusip indfmt datafmt consol popsrc
   seqq txditcq PSTKq ibq rdq);
by gvkey;
where indfmt='INDL' and datafmt='STD' and consol='C' and popsrc='D'
  and datadate>="&begdate"d;
 
  BE = sum(seqq, txditcq, -pstkq); /* Deferred taxes  and Investment Tax Credit */
  year = year(datadate);
  label BE = "Book Value of Equity";
 
 label datadate = "Fiscal Year End Date";
 keep gvkey datadate year ibq be seqq  rdq;
run;


proc sql;
create table compqtr
as select a.*, a.ibq/b.be as roe, a.ibq/b.seqq as roe2
from compqtr a left join compqtr b 
on a.gvkey=b.gvkey
and intck('qtr',b.datadate,a.datadate)=1;
quit;

proc sql;
create table storage.compqtr
as select a.*, a.roe-b.roe as droe, a.roe2-b.roe2 as droe2
from compqtr a left join compqtr b 
on a.gvkey=b.gvkey
and intck('qtr',b.datadate,a.datadate)=4;
quit;



%sysmacdelete crspmerge;
PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;
PROC DATASETS LIB=work NOlist MEMTYPE=view kill;RUN; QUIT;

%mend;