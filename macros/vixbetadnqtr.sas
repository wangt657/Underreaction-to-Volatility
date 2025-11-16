%macro vixbetadnqtr(beginyear=1993,endyear=2020,T=70, NMIN=17,  term=2);

ods exclude all;
ods noresults;

options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;

%let beginyear0=%eval(&beginyear-1); 
%let START2=01JAN&beginyear0;  
%let START=01JAN&beginyear; 
%let END  =31DEC&endyear;

%let sfilter = (exchcd in (1 2 3) and shrcd in (10,11));
%let msfvars = permno date;
%let msevars = exchcd shrcd;

%crspmerge(s=m,start=&START, end=&END.,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

proc sort data=crsp_m; by permno date; run;

data firstandlastdates;
     set crsp_m(keep=permno date);
	 where "&START."D<=date<="&END."D;
     by permno date; 
     retain firstdate;
     date=intnx('month', date, 0, 'E');
     if first.permno then firstdate=date;
     if last.permno then do;
         lastdate=date;
	 output;
     end;
	 format firstdate yymmdd10. lastdate yymmdd10.;
 run;

  /* Fill in all the month ends between the first and the last date; */
data permnosrankdates(drop=firstdate lastdate rename=(date=rankdate));
      set firstandlastdates;
      date=firstdate;
      do while(date<=lastdate);
         output;
	 date=intnx('month', date, 1, 'E');
      end;
run;

 /* Obtain all lagged dates for each month end*/
data permnosrankdates(drop=i);
     set permnosrankdates;
     date=rankdate;
     i=1;
     do while(i<=&T);
         output;
         date=date-1;
	 i=i+1;
     end;
	 format date yymmdd10.;
run;

proc sql;
delete from permnosrankdates
where intck('month',date,rankdate)>=&term;
quit;

proc sql;
create table permnosrankdates
as select a.*
from permnosrankdates a, (select date from crsp.dsi where  "&START2"d<=date<="&END"d) b 
where a.date=b.date;
quit;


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

futdate=date; drop date; 
run;

proc sql;
create table storage.vixfactordn
as select a.*, b.dayret as spyday, b.nightret as spynight
from storage.vixfactordn a left join spy b 
on a.futdate=b.date;
quit;

proc sort data=storage.vixfactordn; by futdate; run;
data storage.vixfactordn; set storage.vixfactordn;
lspyctc=(1+spynight)*(1+lag(spyday))-1;
ldvixctc=dvixnight+lag(dvixday);
if ldvixctc>0 then ctcposind=1; else ctcposind=0; 
run;

proc sql;
create table _crsp2
as select a.*,  b.dvix, b.posind, b.dvixday, b.dvixnight, b.spyday, b.spynight, b.mktret, lspyctc, ldvixctc, ctcposind
from crsp_d a left join storage.vixfactordn b
on a.date=b.futdate;
quit;

proc sql;
create table permnosrankdates2
as select a.permno, a.rankdate, a.date, b.dayret, b.nightret, b.bas,b.dvix, b.posind, b.dvixday, b.dvixnight, b.spyday, b.spynight, b.mktret, lspyctc, ldvixctc, ctcposind
from permnosrankdates a , _crsp2 b
where a.permno=b.permno
and a.date=b.date
order by a.permno,a.rankdate;
quit;



proc reg data=permnosrankdates2(where=(dayret^=. and dvix^=. and mktret^=. and bas<.1 and intck('month',date,rankdate)<&term)) noprint edf outest=vixbetaday;
      model dayret=mktret dvix;
	  by permno rankdate;
run;
proc reg data=permnosrankdates2(where=(nightret^=. and dvix^=. and mktret^=. and bas<.1 and intck('month',date,rankdate)<&term)) noprint edf outest=vixbetanight;
      model nightret=mktret dvix;
	  by permno rankdate;
run;


proc reg data=permnosrankdates2(where=(dayret^=. and dvix^=. and mktret^=. and bas<.1 and posind=1 and intck('month',date,rankdate)<&term)) noprint edf outest=vixbetaposday;
      model dayret=mktret dvix;
	  by permno rankdate;
run;

proc reg data=permnosrankdates2(where=(dayret^=. and dvix^=. and mktret^=. and bas<.1 and posind=0 and intck('month',date,rankdate)<&term)) noprint edf outest=vixbetanegday;
      model dayret=mktret dvix;
	  by permno rankdate;
run;

proc reg data=permnosrankdates2(where=(dayret^=. and dvix^=. and mktret^=. and bas<.1 and intck('month',date,rankdate)<&term)) noprint edf outest=vixbetasignday;
      model dayret=mktret posind;
	  by permno rankdate;
run;

proc reg data=permnosrankdates2(where=(nightret^=. and dvix^=. and mktret^=. and bas<.1 and posind=1 and intck('month',date,rankdate)<&term)) noprint edf outest=vixbetaposnight;
      model nightret=mktret dvix;
	  by permno rankdate;
run;

proc reg data=permnosrankdates2(where=(nightret^=. and dvix^=. and mktret^=. and bas<.1 and posind=0 and intck('month',date,rankdate)<&term)) noprint edf outest=vixbetanegnight;
      model nightret=mktret dvix;
	  by permno rankdate;
run;

proc reg data=permnosrankdates2(where=(nightret^=. and dvix^=. and mktret^=. and bas<.1 and intck('month',date,rankdate)<&term)) noprint edf outest=vixbetasignnight;
      model nightret=mktret posind;
	  by permno rankdate;
run;


proc reg data=permnosrankdates2(where=(dayret^=. and dvixday^=. and spyday^=. and bas<.1 and intck('month',date,rankdate)<&term)) noprint edf outest=vixbetaday2;
      model dayret=spyday dvixday;
	  by permno rankdate;
run;
proc reg data=permnosrankdates2(where=(nightret^=. and dvixnight^=. and spynight^=. and bas<.1 and intck('month',date,rankdate)<&term)) noprint edf outest=vixbetanight2;
      model nightret=spynight dvixnight;
	  by permno rankdate;
run;
proc reg data=permnosrankdates2(where=(lspyctc^=. and ldvixctc^=. and nightret^=. and bas<.1 and intck('month',date,rankdate)<&term)) noprint edf outest=vixbetanight3;
      model nightret=lspyctc ldvixctc;
	  by permno rankdate;
run;

proc reg data=permnosrankdates2(where=(lspyctc^=. and ldvixctc^=. and nightret^=. and bas<.1 and ctcposind=1 and intck('month',date,rankdate)<&term)) noprint edf outest=vixbetanightp;
      model nightret=lspyctc ldvixctc;
	  by permno rankdate;
run;
proc reg data=permnosrankdates2(where=(lspyctc^=. and ldvixctc^=. and nightret^=. and bas<.1 and ctcposind=0 and intck('month',date,rankdate)<&term)) noprint edf outest=vixbetanightn;
      model nightret=lspyctc ldvixctc;
	  by permno rankdate;
run;
proc reg data=permnosrankdates2(where=(lspyctc^=. and ldvixctc^=. and nightret^=. and bas<.1 and intck('month',date,rankdate)<&term)) noprint edf outest=vixbetanights;
      model nightret=lspyctc ctcposind;
	  by permno rankdate;
run;

data storage.vixbetadnqtr;
merge vixbetaday(keep=_edf_ permno rankdate dvix rename=(_edf_=dayedf dvix=dvixday))
vixbetanight(keep=permno _edf_ rankdate dvix rename=(_edf_=nightedf dvix=dvixnight))

vixbetaposday(keep=_edf_ permno rankdate dvix rename=(dvix=dvixposday _edf_=pdn))
vixbetanegday(keep=_edf_ permno rankdate dvix rename=(dvix=dvixnegday _edf_=ndn))
vixbetasignday(keep=_edf_ permno rankdate posind rename=(posind=dvixsignday _edf_=sdn))

vixbetaposnight(keep=_edf_ permno rankdate dvix rename=(dvix=dvixposnight _edf_=pnn))
vixbetanegnight(keep=_edf_ permno rankdate dvix rename=(dvix=dvixnegnight _edf_=nnn))
vixbetasignnight(keep=_edf_ permno rankdate posind rename=(posind=dvixsignnight _edf_=snn))

vixbetaday2(keep=_edf_ permno rankdate dvixday rename=(dvixday=dvixday2 _edf_=dayedf2))
vixbetanight2(keep=_edf_ permno rankdate dvixnight rename=(dvixnight=dvixnight2 _edf_=nightedf2))
vixbetanight3(keep=_edf_ permno rankdate ldvixctc rename=(ldvixctc=dvixnight3 _edf_=nightedf3))

vixbetanightp(keep=_edf_ permno rankdate ldvixctc rename=(ldvixctc=dvixnightp _edf_=pnn2))
vixbetanightn(keep=_edf_ permno rankdate ldvixctc rename=(ldvixctc=dvixnightn _edf_=nnn2))
vixbetanights(keep=_edf_ permno rankdate ctcposind rename=(ctcposind=dvixnights _edf_=snn2))
;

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
create table storage.vixbetadnqtr
as select distinct a.*, abs(b.prc*b.shrout) as meone, abs(b.prc) as filterprc, b.exchcd
from storage.vixbetadnqtr a left join (select permno, prc, shrout, exchcd, intnx('month',date,0,'E') as monthend from crsp_m) b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;



ods exclude none;
ods results;

PROC DATASETS LIB=work NOlist MEMTYPE=view kill;RUN; QUIT;
PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;

%mend;




