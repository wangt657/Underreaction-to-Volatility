%macro taqoibbetas(initialoibdata=1, suffix= );
 
ods exclude all;
ods noresults;

%local START END sfilter msfvars msevars;


options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;

%if initialoibdata=1 %then %do;

%crspmerge(s=d,start=1jan1992,end=31Dec2021,sfvars=permno date bid ask prc ret,
sevars=exchcd shrcd tsymbol ticker ncusip divamt facpr);


data crsp_d;
set crsp_d;
if missing(tsymbol) then tsymbol=ticker;
run;

proc sql;
create table storage.oibimpact(where=(not missing(permno)))
as select distinct a.*, b.permno
from storage.impact1 a left join crsp_d(keep=date ncusip tsymbol permno) b 
on a.date=b.date
and a.cusip8=b.ncusip
and a.symbol=b.tsymbol;
quit;

proc sql;
create table polydata
as select distinct date as date2, permno, mid945, mid1500, mid1559, spread945, spread1500, 
spread1559, highprice_rth, lowprice_rth, buys_930to945, 
buys_945to1030, buys_1030to1600,  sells_930to945, 
sells_945to1030, sells_1030to1600, qrv_rth_nobs
from storage.polygon_stats;
quit;


data polydata;
set polydata;
date=mdy(int(mod(date2,10000)/100), mod(date2,100), int(date2/10000));
format date yymmdd10.;
spread945=spread945/mid945;
spread1500=spread1500/mid1500;
spread1559=spread1559/mid1559;
run;

data polyimb;
set polydata(in=a keep=permno date buys_930to945 sells_930to945 rename=(buys_930to945=sum_ibuysize sells_930to945=sum_isellsize))
polydata(in=b keep=permno date buys_945to1030 sells_945to1030 rename=(buys_945to1030=sum_ibuysize sells_945to1030=sum_isellsize))
polydata(in=c keep=permno date buys_1030to1600 sells_1030to1600 
rename=(buys_1030to1600=sum_ibuysize sells_1030to1600=sum_isellsize));
if a then period=1;
if b then period=2;
if c then period=3;
run;

data storage.oibimpact;
set storage.oibimpact(keep=permno date period sum_ibuysize sum_isellsize)
polyimb;
run;

proc sort data=storage.oibimpact; by permno date; run;
%end;

proc means data=storage.oibimpact noprint; var sum_ibuysize sum_isellsize; 
by permno date; output out=oibday sum=buys sells; run;



%let START=01JAN1993;  
%let END  =31DEC2021;
%let sfilter = (exchcd in (1 2 3) );
%let msfvars = permno date ret vol prc;
%let msevars = exchcd shrcd shrout;

%crspmerge(s=d,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

proc sql;
create table crsp_d
as select a.permno, a.date, a.ret, a.shrout, a.vol, a.prc, b.buys, b.sells
from crsp_d a left join oibday b 
on a.permno=b.permno
and a.date=b.date;
quit;

data crsp_d;
  set crsp_d;

  /* Replace missing buys and sells with 0 */
  buys = coalesce(buys, 0);
  sells = coalesce(sells, 0);

  /* Calculate volume as the sum of buys and sells */
  voltaq = buys + sells;

  /* Calculate order imbalance 1 */
  oib1 = (buys - sells) / shrout;

  /* Calculate illiquidity */
  illiq = abs(ret / prc / vol)*1000;

  /* Calculate order imbalance 2 */
  if buys > 0 or sells > 0 then
    oib2 = (buys - sells) / (buys + sells);
  else
    oib2 = 0;
    
drop vol prc shrout;
run;


proc sql;
create table _crsp2
as select a.*, intnx('month',a.date,0,'E') as rankdate, b.mktrf,  a.ret-b.rf as exret
from crsp_d(where=(not missing(ret) and ret>=-1)) a left join ff.factors_daily b
on a.date=b.date;
quit;


proc sql;
create table volumecount
as select distinct permno, rankdate, count(date) as n, mean(illiq) as illiq
from _crsp2 
where voltaq=0
group by permno, rankdate;
quit;



data vix;
set storage.vixfactorday1;
if dvix>0 then dvixpos=dvix; else dvixpos=0;

if dvix>0 then posind=1; else posind=0;
monthend=intnx('month',date,0,'E');
run;

proc sort data=vix; by monthend; run;
proc means data=vix noprint; by monthend; output out=vixcount sum(posind)=pnum; run;

proc sql;
create table _crsp2
as select a.*, b.dvix, b.dvixpos
from _crsp2 a left join vix b
on a.date=b.futdate;
quit;

data _crsp2;
set _crsp2;
exret=exret*100;
mktrf=mktrf*100;
if mktrf<0 then mktrfneg=mktrf; else mktrfneg=0;
run;

proc sql;
create table _crsp2
as select a.*, b.recd, b.rdq1
from _crsp2 a left join  
storage.crspeventsave&suffix(keep=permno date recd rdq1) b 
on a.permno=b.permno
and a.date=b.date;
quit;
/*
data _crsp3; set _crsp2; rankdate=intnx('month',rankdate,1,'E'); run;

data _crsp2; set _crsp2 _crsp3; drop exchcd prc shrcd vol taqvol; run;
*/
proc sort data=_crsp2; by permno rankdate; run;


proc reg data=_crsp2(where=(missing(recd) and missing(rdq1) and not missing (exret) and not missing(mktrf) and not missing(dvix))) 
noprint edf outest=storage.vixbetaoib1;
      model oib1=mktrf dvix dvixpos;
	  by permno rankdate;
run;


proc reg data=_crsp2(where=(not missing (exret) and not missing(mktrf) and not missing(dvix))) 
noprint edf outest=storage.vixbetaoib1all;
      model oib1=mktrf dvix dvixpos;
	  by permno rankdate;
run;


proc reg data=_crsp2(where=( missing(recd) and missing(rdq1) and not missing (exret) and not missing(mktrf) and not missing(dvix))) 
noprint edf outest=storage.vixbetaoib2;
      model oib2=mktrf dvix dvixpos;
	  by permno rankdate;
run;

proc reg data=_crsp2(where=(missing(recd) and missing(rdq1) and not missing (exret) and not missing(mktrf) and not missing(dvix))) 
noprint edf outest=storage.vixbetaoib3;
      model oib1=mktrf dvix ;
	  by permno rankdate;
run;

proc reg data=_crsp2(where=(missing(recd) and missing(rdq1) and not missing (exret) and not missing(mktrf) and not missing(dvix))) 
noprint edf outest=storage.vixbetaoib4;
      model oib2=mktrf dvix ;
	  by permno rankdate;
run;

data oibbetas;
merge 
storage.vixbetaoib1(keep=permno rankdate dvix dvixpos _edf_)
storage.vixbetaoib1all(keep=permno rankdate dvix dvixpos rename=(dvix=dvixall dvixpos=dvixposall))
storage.vixbetaoib2(keep=permno rankdate dvix dvixpos rename=(dvix=dvix2 dvixpos=dvixpos2))
storage.vixbetaoib3(keep=permno rankdate dvix rename=(dvix=dvixsingle ))
storage.vixbetaoib4(keep=permno rankdate dvix rename=(dvix=dvixsingle2));
by permno rankdate;
run;

proc sql;
create table oibbetas
as select a.*, b.n , b.illiq
from oibbetas a left join volumecount b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;

data oibbetas; set oibbetas;
n = coalesce(n, 0);
run;

proc sql;
create table storage.vixbetawithoib&suffix
as select a.*, b.dvix+b.dvixpos as posoibbeta1, b.dvix as negoibbeta1,
b.dvixall+b.dvixposall as posoibbetaall, b.dvixall as negoibbetaall,
b.dvix2+b.dvixpos2 as posoibbeta2, b.dvix2 as negoibbeta2,
b.dvixsingle as oibbeta1, b.dvixsingle2 as oibbeta2, b.n
from storage.vixbetaallstk(where=('1jan1993'd<=rankdate<'1jan2022'd)) a inner join oibbetas b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;




PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;
PROC DATASETS LIB=work NOlist MEMTYPE=view kill;RUN; QUIT;


ods exclude none;
ods results;

%mend;



/*
%portrettable(vixbeta, vixbetawithoib, storage.vixout, ng=5, keepportret=1, portretname=vixportm, 
begindate='1Jan1986'd,enddate='31Dec2022'd, datafilter=filterprc>5 and meone>me_p20 and n=0,  
betalist=oibbeta1 oibbeta2 ,longterm=6, charnw=1);


%portrettable(vixbetapos, vixbetawithoib, storage.vixout, ng=5, keepportret=1, portretname=vixportm, 
begindate='1Jan1986'd,enddate='31Dec2022'd, datafilter=filterprc>5 and meone>me_p20 and n=0,  
betalist=posoibbeta1 posoibbeta2 negoibbeta1 negoibbeta2,longterm=6, charnw=1);


%portrettable(vixbetapos, vixbetawithoib, storage.vixout, ng=5, keepportret=1, portretname=vixportm, 
begindate='1Jan1986'd,enddate='31Dec2022'd, datafilter=filterprc>5 and meone>me_p20 and n=0,  
betalist=posoibbeta1 posoibbeta2 negoibbeta1 negoibbeta2,longterm=6, charnw=1, doublesort=1, dsvar=vixbetaneg, nds=5);


%portrettable(vixbetaneg, vixbetawithoib, storage.vixout, ng=5, keepportret=1, portretname=vixportm, 
begindate='1Jan1986'd,enddate='31Dec2022'd, datafilter=filterprc>5 and meone>me_p20 and n=0,  
betalist=posoibbeta1 posoibbeta2 negoibbeta1 negoibbeta2,longterm=6, charnw=1, doublesort=1, dsvar=vixbetapos, nds=5);


%portrettable(posoibbeta1, vixbetawithoib, storage.vixout, ng=5, keepportret=1, portretname=vixportm, 
begindate='1Jan1993'd,enddate='31Dec2021'd, datafilter=filterprc>5 and meone>me_p20 and n=0,  
betalist=posoibbeta1 posoibbeta2 negoibbeta1 negoibbeta2,longterm=6, charnw=1, doublesort=1, dsvar=negoibbeta1, nds=5);


%portrettable(negoibbeta1, vixbetawithoib, storage.vixout, ng=5, keepportret=1, portretname=vixportm, 
begindate='1Jan1993'd,enddate='31Dec2021'd, datafilter=filterprc>5 and meone>me_p20 and n=0,  
betalist=posoibbeta1 posoibbeta2 negoibbeta1 negoibbeta2,longterm=6, charnw=1, doublesort=1, dsvar=posoibbeta1, nds=5);


%portrettable(posoibbeta2, vixbetawithoib, storage.vixout, ng=5, keepportret=1, portretname=vixportm, 
begindate='1Jan1993'd,enddate='31Dec2021'd, datafilter=filterprc>5 and meone>me_p20 and n=0,  
betalist=posoibbeta1 posoibbeta2 negoibbeta1 negoibbeta2,longterm=6, charnw=1, doublesort=1, dsvar=negoibbeta2, nds=5);


%portrettable(posoibbeta1, vixbetawithoib, storage.vixout, ng=5, keepportret=1, portretname=vixportm, 
begindate='1Jan1993'd,enddate='31Dec2021'd, datafilter=filterprc>5 and meone>me_p20 and n=0,  
betalist=posoibbeta1 posoibbeta2 negoibbeta1 negoibbeta2,longterm=6, charnw=1, doublesort=1, dsvar=negoibbeta1, nds=5);


*/

/*


data storage.vixbetaandoib;
set vixbetajoint; 
where (_edf_>=14 or (_edf_>=12 and rankdate='30sep2001'd));
vixbetapos=dvixpos+dvix;
vixbetaneg=dvix;
run;

proc sql;
create table storage.vixbetaasymalt
as select distinct a.*, b.meone , b.me_p20, b.filterprc
from storage.vixbetaasymalt a left join storage.vixbeta b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;


%portrettable(vixbetaneg, vixbetaasymalt, storage.vixout, ng=5, keepportret=1, portretname=vixportm, 
begindate='1Jan1986'd,enddate='31Dec2022'd, datafilter=filterprc>5 and meone>me_p20,  
betalist=vixbetapos ,longterm=6, charnw=1);

*/