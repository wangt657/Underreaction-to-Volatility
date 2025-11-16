%macro vixbetadn(beginyear=1993,endyear=2019,version=1);

ods exclude all;
ods noresults;

%let START=01JAN&beginyear;  
%let END  =31DEC&endyear;

proc sql;
create table storage.vixfactordn
as select a.date, a.mktrf as mktret, b.vix, b.vxo, b.vxoo, b.vixo
from ff.factors_daily(where=("&START"d<=date<="&END"d)) a 
left join (select distinct date, vix, vxo,vxoo,vixo from cboe.cboe) b 
on a.date=b.date
order by a.date;
quit;

data storage.vixfactordn(rename=(lagdate=date)); set storage.vixfactordn; 
lagdate=lag(date); 

dvix=vix-lag(vix); dvxo=vxo-lag(vxo); 
dvixday=vix-vixo; dvxoday=vxo-vxoo;
dvixnight=vixo-lag(vix); dvxonight=vxoo-lag(vxo);

if date<'22sep2003'd and dvxo^=. 
then do; 
dvix=dvxo;
dvixnight=dvxonight;
dvixday=dvxoday;
end;

if dvix>0 then posind=1; else posind=0;

futdate=date; drop date; 

run;

proc sql;
create table storage.vixfactordn
as select a.*, b.dayret1 as spyday, b.nightret1 as spynight
from storage.vixfactordn a left join storage.spy_vol b 
on a.futdate=b.date;
quit;

proc sql;
create table _crsp2
as select a.*,  b.dvix, b.posind, b.dvixday, b.dvixnight, b.spyday, b.spynight, b.mktret
from storage.openclosereturns_vol a left join storage.vixfactordn b
on a.date=b.futdate;
quit;

data _crsp2; set _crsp2; rankdate=intnx('month',date,0,'E'); run;

proc sort data=_crsp2; by permno rankdate; run;

proc reg data=_crsp2(where=(dayret&version^=. and dvix^=. and mktret^=. and dayspread&version<.1)) noprint edf outest=vixbetaday;
      model dayret&version=mktret dvix;
	  by permno rankdate;
run;
proc reg data=_crsp2(where=(nightret&version^=. and dvix^=. and mktret^=. and nightspread&version<.1)) noprint edf outest=vixbetanight;
      model nightret&version=mktret dvix;
	  by permno rankdate;
run;


proc reg data=_crsp2(where=(dayret&version^=. and dvix^=. and mktret^=. and dayspread&version<.1 and posind=1)) noprint edf outest=vixbetaposday;
      model dayret&version=mktret dvix;
	  by permno rankdate;
run;

proc reg data=_crsp2(where=(dayret&version^=. and dvix^=. and mktret^=. and dayspread&version<.1 and posind=0)) noprint edf outest=vixbetanegday;
      model dayret&version=mktret dvix;
	  by permno rankdate;
run;

proc reg data=_crsp2(where=(dayret&version^=. and dvix^=. and mktret^=. and dayspread&version<.1)) noprint edf outest=vixbetasignday;
      model dayret&version=mktret posind;
	  by permno rankdate;
run;

proc reg data=_crsp2(where=(nightret&version^=. and dvix^=. and mktret^=. and nightspread&version<.1 and posind=1)) noprint edf outest=vixbetaposnight;
      model nightret&version=mktret dvix;
	  by permno rankdate;
run;

proc reg data=_crsp2(where=(nightret&version^=. and dvix^=. and mktret^=. and nightspread&version<.1 and posind=0)) noprint edf outest=vixbetanegnight;
      model nightret&version=mktret dvix;
	  by permno rankdate;
run;

proc reg data=_crsp2(where=(nightret&version^=. and dvix^=. and mktret^=. and nightspread&version<.1)) noprint edf outest=vixbetasignnight;
      model nightret&version=mktret posind;
	  by permno rankdate;
run;


proc reg data=_crsp2(where=(dayret&version^=. and dvixday^=. and spyday^=. and dayspread&version<.1)) noprint edf outest=vixbetaday2;
      model dayret&version=spyday dvixday;
	  by permno rankdate;
run;
proc reg data=_crsp2(where=(nightret&version^=. and dvixnight^=. and spynight^=. and nightspread&version<.1)) noprint edf outest=vixbetanight2;
      model nightret&version=spynight dvixnight;
	  by permno rankdate;
run;

data vixbetadn;
merge vixbetaday(keep=_edf_ permno rankdate dvix rename=(dvix=dvixday))
vixbetanight(keep=permno _edf_ rankdate dvix rename=(_edf_=nightedf dvix=dvixnight))

vixbetaposday(keep=_edf_ permno rankdate dvix rename=(dvix=dvixposday _edf_=pdn))
vixbetanegday(keep=_edf_ permno rankdate dvix rename=(dvix=dvixnegday _edf_=ndn))
vixbetasignday(keep=_edf_ permno rankdate posind rename=(posind=dvixsignday _edf_=sdn))

vixbetaposnight(keep=_edf_ permno rankdate dvix rename=(dvix=dvixposnight _edf_=pnn))
vixbetanegnight(keep=_edf_ permno rankdate dvix rename=(dvix=dvixnegnight _edf_=nnn))
vixbetasignnight(keep=_edf_ permno rankdate posind rename=(posind=dvixsignnight _edf_=snn))

vixbetaday2(keep= permno rankdate dvixday rename=(dvixday=dvixday2))
vixbetanight2(keep= permno rankdate dvixnight rename=(dvixnight=dvixnight2));

by permno rankdate;
run;


%let beginyear0=%eval(&beginyear-1); 
%let START=01JAN&beginyear0;  
%let END  =31DEC&endyear;
%let sfilter = (exchcd in (1 2 3) and shrcd in (10,11));
%let msfvars = permno date prc shrout;
%let msevars = exchcd shrcd;

%crspmerge(s=m,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

proc sql;
create table storage.vixbetadn
as select distinct a.*, abs(b.prc*b.shrout) as meone, abs(b.prc) as filterprc, b.exchcd, b.shrcd
from vixbetadn a left join (select *, intnx('month',date,0,'E') as monthend from crsp_m) b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;

proc sql;
create table storage.vixbetadn
as select a.*, b.mktbetasingle 
from storage.vixbetadn a left join storage.vixbeta b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;
 

data storage.vixbetadn; set storage.vixbetadn; where _edf_>=11 and exchcd^=. and shrcd^=.;run;

ods exclude none;
ods results;

PROC DATASETS LIB=work NOlist MEMTYPE=view kill;RUN; QUIT;
PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;

%mend;




