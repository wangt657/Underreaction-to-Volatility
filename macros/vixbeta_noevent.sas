%include '/home/ou/wangt657/mymacros/suefinal.sas';
libname storage '/scratch/ou/wangtong';

%suefinal;

data dates;
set crsp.dsi;
where date>'1jan1986'd;
keep date;
run;

proc sort data=dates; by date; run;
data dates ;set dates; ind=_n_;run;


options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;

%let START=01JAN1986;  
%let END  =31DEC2022;
%let sfilter = (exchcd in (1 2 3) and shrcd in (10,11));
%let msfvars = permno date ret;
%let msevars = exchcd shrcd;

%crspmerge(s=d,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);


proc sql;
create table permnodate
as select distinct permno,date
from crsp_d(keep=permno date);
quit;

proc sql;
create table permnodate
as select a.*, b.ind
from permnodate a left join dates b 
on a.date=b.date;
quit;

proc sql;
create table sue_final
as select distinct permno, rdq1, b.ind
from storage.sue_final(where=(rdq1>'1jan1986'd and permno^=.) keep=permno rdq1) a left join dates b 
on a.rdq1=b.date;
quit;

proc sql;
create table permnodate
as select a.*, b.rdq1
from permnodate a left join sue_final b 
on a.permno=b.permno
and -1<=a.ind-b.ind<=1;
quit;

proc sort data=permnodate nodupkey; by permno date; run;

 
options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;      

%iclink (ibesid=ibes.id, crspid=crsp.stocknames, outset=work.iclink);

proc sql;
create table recddet
as select a.*, b.permno, b.score
from ibes.recddet a left join iclink b 
on a.ticker=b.ticker;
quit;

proc sql;
create table recddet 
as select a.*, b.ind
from recddet(where=(score<=2)) a left join dates b 
on a.anndats=b.date;
quit;
 
 
proc sort data=recddet(where=(not missing(permno) and not missing(anndats))) nodupkey; by permno anndats; run;
 
proc sql;
create table permnodate
as select a.*, b.anndats as recd
from permnodate a left join recddet  b 
on a.permno=b.permno
and -1<=a.ind-b.ind<=1;
quit;

proc sort data=permnodate nodupkey; by permno date; run;

proc sql;
create table detu_epsus
as select a.*, b.permno, b.score
from ibes.detu_epsus(keep=anndats ticker) a left join iclink b 
on a.ticker=b.ticker;
quit;

proc sql;
create table detu_epsus 
as select a.*, b.ind
from detu_epsus(where=(score<=2)) a left join dates b 
on a.anndats=b.date;
quit;
 
proc sort data=detu_epsus(where=(not missing(permno) and not missing(anndats))) nodupkey; by permno anndats; run;
 
proc sql;
create table permnodate
as select a.*, b.anndats as fcstd
from permnodate a left join detu_epsus  b 
on a.permno=b.permno
and -1<=a.ind-b.ind<=1;
quit;

proc sort data=permnodate nodupkey; by permno date; run;


proc sql;
create table _crsp2
as select a.*, intnx('month',a.date,0,'E') as rankdate, b.mktrf, (b.mktrf+b.rf)**2 as mktsqr, a.ret-b.rf as exret
from crsp_d(where=(not missing(ret) and ret>=-1)) a left join ff.factors_daily b
on a.date=b.date;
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
run;


proc sql;
create table _crsp2
as select a.*, b.recd, b.rdq1
from _crsp2 a left join permnodate b 
on a.permno=b.permno
and a.date=b.date;
quit;

data storage.crspeventsave;
set _crsp2;
run;

proc sort data=storage.crspeventsave; by permno rankdate; run;
proc reg data=storage.crspeventsave(where=(missing(recd) and missing(rdq1) and not missing (exret) and not missing(mktrf) and not missing(dvix))) 
noprint edf outest=storage.vixbetanoevent;
      model exret=mktrf dvix;
	  by permno rankdate;
run;

proc reg data=storage.crspeventsave(where=(missing(recd) and missing(rdq1) and not missing (exret) and not missing(mktrf) and not missing(dvix))) 
noprint edf outest=storage.vixbetaasymnoevent;
      model exret=mktrf dvix dvixpos;
	  by permno rankdate;
run;

proc sql;
create table storage.vixbetaasymnoevent
as select a.*, b.meone, b.filterprc, b.pnum, b.nnum
from storage.vixbetaasymnoevent a left join storage.vixbeta b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;

proc sql;
create table storage.vixbetaasymnoevent
as select a.*, b.dvix as vixbeta, b._edf_+3 as nobs
from storage.vixbetaasymnoevent a left join storage.vixbetanoevent b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;



%let START=01JAN1985;  
%let END  =31DEC2022;
%let sfilter = (exchcd in (1 2 3) and shrcd in (10,11));
%let msfvars = permno date prc shrout;
%let msevars = exchcd shrcd;

%crspmerge(s=m,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

proc sql;
create table storage.vixbetaasymnoevent
as select distinct a.*, abs(b.prc*b.shrout) as meone, abs(b.prc) as filterprc, b.exchcd
from storage.vixbetaasymnoevent a left join (select *, intnx('month',date,0,'E') as monthend from crsp_m) b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;


proc sort data=crsp_m; by date; run;
data crsp_m; set crsp_m; me=abs(prc)*shrout; monthend=intnx('month',date,0,'E');run;

proc univariate data=crsp_m(where=(exchcd=1)) noprint;
   by monthend;
   var me;
   output out=nysebp pctlpts=20  pctlpre=me_ 
   pctlname=P20;
run;
 
 proc sql;
 create table storage.vixbetaasymnoevent
 as select a.*, b.me_p20
 from storage.vixbetaasymnoevent a left join nysebp b 
 on a.rankdate=b.monthend;
 quit;
 
 data storage.vixbetaasymnoevent;
 set storage.vixbetaasymnoevent;
 vixbetapos=dvix+dvixpos;
 vixbetaneg=dvix;
 run;
 
 
%portrettable(vixbetapos, vixbetaasymnoevent, storage.vixout, ng=5, keepportret=1, portretname=vixportm, 
begindate='1Jan1986'd,enddate='30nov2022'd, datafilter=filterprc>5 and meone>me_p20 and nobs>=10 ,  
betalist=vixbeta, longterm=6, charnw=1, doublesort=1, dsvar=vixbetaneg, nds=5 );

 
proc import dbms=csv datafile="/home/ou/wangt657/Underreaction to volatility/Python/pairwise_correlations_june.csv" 
out=corr_june replace;run;

proc import dbms=csv datafile="/home/ou/wangt657/Underreaction to volatility/Python/pairwise_correlations_march.csv" 
out=corr_mar replace;run;

data allcorr;
set corr_june corr_mar;
run;

proc sort data=allcorr;
    by date permno1 descending correlation;
run;

data allcorr10(drop=count);
    set allcorr;
    by date permno1;
    if first.permno1 then count=0;
    count+1;
    if count=11 then do; permno2=permno1; correlation=1; end;
    if count <= 11;
run;

data allcorr10;
set allcorr10;
qend=intnx('qtr',date,0,'E');
run;


%include '/home/ou/wangt657/mymacros/suefinal.sas';
libname storage '/scratch/ou/wangtong';

%suefinal;

data dates;
set crsp.dsi;
where date>'1jan1986'd;
keep date;
run;

proc sort data=dates; by date; run;
data dates ;set dates; ind=_n_;run;


options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;

%let START=01JAN1986;  
%let END  =31DEC2022;
%let sfilter = (exchcd in (1 2 3) and shrcd in (10,11));
%let msfvars = permno date ret;
%let msevars = exchcd shrcd;

%crspmerge(s=d,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);


proc sql;
create table permnodate
as select distinct permno,date,intnx('qtr',date,-1,'E') as lagqend
from crsp_d(keep=permno date);
quit;

proc sql;
create table permnodate
as select a.*, b.ind
from permnodate a left join dates b 
on a.date=b.date;
quit;

proc sql;
create table sue_final
as select distinct permno, rdq1, b.ind
from storage.sue_final(where=(rdq1>'1jan1986'd and permno^=. and not missing(rdq1)) keep=permno rdq1) a left join dates b 
on a.rdq1=b.date;
quit;

proc sql;
create table permnodate
as select a.*, b.rdq1
from permnodate a left join allcorr10(keep=permno1 permno2 qend) c
on a.permno=c.permno1
and a.lagqend=c.qend
left join sue_final b 
on c.permno2=b.permno
and -1<=a.ind-b.ind<=1;
quit;

proc sort data=permnodate nodupkey; by permno date; run;

 
options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;      

%iclink (ibesid=ibes.id, crspid=crsp.stocknames, outset=work.iclink);

proc sql;
create table recddet
as select a.*, b.permno, b.score
from ibes.recddet a left join iclink b 
on a.ticker=b.ticker;
quit;

proc sql;
create table recddet 
as select a.*, b.ind
from recddet(where=(score<=2)) a left join dates b 
on a.anndats=b.date;
quit;
 
 
proc sort data=recddet(where=(not missing(permno) and not missing(anndats))) nodupkey; by permno anndats; run;
 

proc sql;
create table permnodate
as select a.*, b.anndats as recd
from permnodate a left join allcorr10(keep=permno1 permno2 qend) c
on a.permno=c.permno1
and a.lagqend=c.qend
left join recddet(keep=permno ind anndats) b 
on c.permno2=b.permno
and -1<=a.ind-b.ind<=1;
quit;
 

proc sort data=permnodate nodupkey; by permno date; run;

data tmp; set permnodate; where not missing(rdq1) or not missing(recd); run;



proc sql;
create table _crsp2
as select a.*, intnx('month',a.date,0,'E') as rankdate, b.mktrf, (b.mktrf+b.rf)**2 as mktsqr, a.ret-b.rf as exret
from crsp_d(where=(not missing(ret) and ret>=-1)) a left join ff.factors_daily b
on a.date=b.date;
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
run;


proc sql;
create table _crsp2
as select a.*, b.recd, b.rdq1
from _crsp2 a left join permnodate b 
on a.permno=b.permno
and a.date=b.date;
quit;

data storage.crspeventsave;
set _crsp2;
run;

proc sort data=storage.crspeventsave; by permno rankdate; run;
proc reg data=storage.crspeventsave(where=(missing(recd) and missing(rdq1) and not missing (exret) and not missing(mktrf) and not missing(dvix))) 
noprint edf outest=storage.vixbetanoevent;
      model exret=mktrf dvix;
	  by permno rankdate;
run;

proc reg data=storage.crspeventsave(where=(missing(recd) and missing(rdq1) and not missing (exret) and not missing(mktrf) and not missing(dvix))) 
noprint edf outest=storage.vixbetaasymnoevent;
      model exret=mktrf dvix dvixpos;
	  by permno rankdate;
run;

proc sql;
create table storage.vixbetaasymnoevent
as select a.*, b.meone, b.filterprc, b.pnum, b.nnum
from storage.vixbetaasymnoevent a left join storage.vixbeta b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;

proc sql;
create table storage.vixbetaasymnoevent
as select a.*, b.dvix as vixbeta, b._edf_+3 as nobs
from storage.vixbetaasymnoevent a left join storage.vixbetanoevent b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;



%let START=01JAN1985;  
%let END  =31DEC2022;
%let sfilter = (exchcd in (1 2 3) and shrcd in (10,11));
%let msfvars = permno date prc shrout;
%let msevars = exchcd shrcd;

%crspmerge(s=m,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

proc sql;
create table storage.vixbetaasymnoevent
as select distinct a.*, abs(b.prc*b.shrout) as meone, abs(b.prc) as filterprc, b.exchcd
from storage.vixbetaasymnoevent a left join (select *, intnx('month',date,0,'E') as monthend from crsp_m) b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;


proc sort data=crsp_m; by date; run;
data crsp_m; set crsp_m; me=abs(prc)*shrout; monthend=intnx('month',date,0,'E');run;

proc univariate data=crsp_m(where=(exchcd=1)) noprint;
   by monthend;
   var me;
   output out=nysebp pctlpts=20  pctlpre=me_ 
   pctlname=P20;
run;
 
 proc sql;
 create table storage.vixbetaasymnoevent
 as select a.*, b.me_p20
 from storage.vixbetaasymnoevent a left join nysebp b 
 on a.rankdate=b.monthend;
 quit;
 
 data storage.vixbetaasymnoevent;
 set storage.vixbetaasymnoevent;
 vixbetapos=dvix+dvixpos;
 vixbetaneg=dvix;
 run;
 
 
%portrettable(vixbetapos, vixbetaasymnoevent, storage.vixout, ng=5, keepportret=1, portretname=vixportm, 
begindate='1Jan1987'd,enddate='30nov2022'd, datafilter=filterprc>5 and meone>me_p20 and nobs>=10 ,  
betalist=vixbeta, longterm=6, charnw=1, doublesort=1, dsvar=vixbetaneg, nds=5 );


