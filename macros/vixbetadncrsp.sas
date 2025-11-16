%macro vixbetadncrsp(beginyear,endyear);

ods exclude all;
ods noresults;

options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;

%let START=01JAN&beginyear;  
%let END  =31DEC&endyear;
%let sfilter = ;
%let msfvars = permno date ret openprc bid ask;
%let msevars = exchcd shrcd;

%crspmerge(s=d,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

data spy ; set crsp_d; where permno=84398; 
dayret=mean(bid,ask)/openprc-1;
nightret=(1+ret)/(1+dayret)-1;
run;

data crsp_d; set crsp_d;
where ret>=-1 and shrcd in (10,11) and exchcd in (1 2 3);
dayret=mean(bid,ask)/openprc-1;
nightret=(1+ret)/(1+dayret)-1;
bas=(ask-bid)/mean(bid,ask);
run;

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
if dvix>0 then dvixpos=dvix; else dvixpos=0;
futdate=date; drop date; 
run;

proc sql;
create table storage.vixfactordn
as select a.*, b.dayret as spyday, b.nightret as spynight
from storage.vixfactordn a left join spy b 
on a.futdate=b.date;
quit;

proc sql;
create table _crsp2
as select a.*,  intnx('month',a.date,0,'E') as rankdate, b.dvix, b.dvixpos, b.posind, b.dvixday, b.dvixnight, b.spyday, b.spynight, b.mktret
from crsp_d a left join storage.vixfactordn b
on a.date=b.futdate;
quit;

proc sort data=_crsp2; by permno rankdate posind; run;

proc reg data=_crsp2(where=(dayret^=. and dvix^=. and mktret^=. and bas<.1)) noprint edf outest=vixbetaday;
      model dayret=mktret dvix;
	  by permno rankdate;
run;
proc reg data=_crsp2(where=(nightret^=. and dvix^=. and mktret^=. and bas<.1)) noprint edf outest=vixbetanight;
      model nightret=mktret dvix;
	  by permno rankdate;
run;

/* don't need these, jun 19 2022
proc reg data=_crsp2(where=(dayret^=. and dvix^=. and mktret^=. and bas<.1)) noprint edf outest=vixbetaposday;
      model dayret=mktret dvix dvixpos;
	  by permno rankdate;
run;

proc reg data=_crsp2(where=(nightret^=. and dvix^=. and mktret^=. and bas<.1)) noprint edf outest=vixbetaposnight;
      model nightret=mktret dvix dvixpos;
	  by permno rankdate;
run;
*/

proc reg data=_crsp2(where=(dayret^=. and dvixday^=. and spyday^=. and bas<.1)) noprint edf outest=vixbetaday2;
      model dayret=spyday dvixday;
	  by permno rankdate;
run;
proc reg data=_crsp2(where=(nightret^=. and dvixnight^=. and spynight^=. and bas<.1)) noprint edf outest=vixbetanight2;
      model nightret=spynight dvixnight;
	  by permno rankdate;
run;

/* don't need these, jun 19 2022
proc means data=_crsp2(where=(dayret^=. and dvix^=. and mktret^=. and bas<.1)) noprint; 
by permno rankdate posind; output out=daycount mean(dayret)=dayret; run;

proc means data=_crsp2(where=(nightret^=. and dvix^=. and mktret^=. and bas<.1)) noprint; 
by permno rankdate posind; output out=nightcount mean(nightret)=nightret; run;


data vixbetaposday; set vixbetaposday; 
vixbetapos=dvix+dvixpos;
vixbetaneg=dvix;
run;
data vixbetaposnight; set vixbetaposnight; 
vixbetapos=dvix+dvixpos;
vixbetaneg=dvix;
run;

data vixbetadn;

merge vixbetaday(keep=_edf_ permno rankdate dvix rename=(dvix=dvixday))
vixbetanight(keep=permno _edf_ rankdate dvix rename=(_edf_=nightedf dvix=dvixnight))

vixbetaposday(keep=permno rankdate vixbetapos vixbetaneg rename=(vixbetapos=vixbetaposday vixbetaneg=vixbetanegday ))
vixbetaposnight(keep=permno rankdate vixbetapos vixbetaneg rename=(vixbetapos=vixbetaposnight vixbetaneg=vixbetanegnight ))

vixbetaday2(keep=_edf_ permno rankdate dvixday rename=(dvixday=dvixday2 _edf_=dayedf2))
vixbetanight2(keep=_edf_ permno rankdate dvixnight rename=(dvixnight=dvixnight2 _edf_=nightedf2))

daycount(where=(posind=1) keep=permno rankdate _freq_ posind rename=(_freq_=ndp))
daycount(where=(posind=0) keep=permno rankdate _freq_ posind rename=(_freq_=ndn))
nightcount(where=(posind=1) keep=permno rankdate _freq_ posind rename=(_freq_=nnp))
nightcount(where=(posind=0) keep=permno rankdate _freq_ posind rename=(_freq_=nnn));

by permno rankdate;
run;
*/

data vixbetadn;

merge vixbetaday(keep=_edf_ permno rankdate dvix rename=(dvix=dvixday))
vixbetanight(keep=permno _edf_ rankdate dvix rename=(_edf_=nightedf dvix=dvixnight))

vixbetaday2(keep=_edf_ permno rankdate dvixday rename=(dvixday=dvixday2 _edf_=dayedf2))
vixbetanight2(keep=_edf_ permno rankdate dvixnight rename=(dvixnight=dvixnight2 _edf_=nightedf2));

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
create table storage.vixbetadncrsp
as select distinct a.*, abs(b.prc*b.shrout) as meone, abs(b.prc) as filterprc, b.exchcd, b.shrcd
from vixbetadn a left join (select *, intnx('month',date,0,'E') as monthend from crsp_m) b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;

proc sql;
create table storage.vixbetadncrsp
as select a.*, b.mktbetasingle 
from storage.vixbetadncrsp a left join storage.vixbeta b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;
 

data storage.vixbetadncrsp; set storage.vixbetadncrsp; where _edf_>=11 and exchcd^=. and shrcd^=.;run;


proc sort data=crsp_m; by date; run;
data crsp_m; set crsp_m; me=abs(prc)*shrout; monthend=intnx('month',date,0,'E');run;

proc univariate data=crsp_m(where=(exchcd=1)) noprint;
   by monthend;
   var me;
   output out=nysebp pctlpts=20  pctlpre=me_ 
   pctlname=P20;
run;
 
 proc sql;
 create table storage.vixbetadncrsp
 as select a.*, b.me_p20
 from storage.vixbetadncrsp a left join nysebp b 
 on a.rankdate=b.monthend;
 quit;

ods exclude none;
ods results;

PROC DATASETS LIB=work NOlist MEMTYPE=view kill;RUN; QUIT;
PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;

%mend;




