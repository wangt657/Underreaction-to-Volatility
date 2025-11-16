%macro vixbetanoevent(thresh=0,suffix= );
%local START END sfilter msfvars msevars;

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
%let sfilter = (exchcd in (1 2 3));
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
as select distinct permno, anndats, anntims, rdq1, b.ind
from storage.sue_final(where=(rdq1>'1jan1986'd and permno^=. and not missing(rdq1)) keep=permno anndats anntims rdq1) a 
left join dates b 
on a.anndats=b.date;
quit;
proc sql;
create table sue_final
as select distinct a.*, b.ind as rdqind
from sue_final a 
left join dates b 
on a.rdq1=b.date;
quit;


data eadates1(keep=permno ind);
    set sue_final(keep=ind permno anntims); /* Replace with your actual dataset name */

    /* Assuming the time column is already in time format */
    /* 4 PM in SAS time format is 16:00:00, which equals 57600 seconds */
    time_4pm = '16:00:00't;

    /* Case when time is less than 4 PM: Insert a row with counter+1 */
    if anntims < time_4pm then do;
        output; /* Original row */
        ind = ind + 1;
        output; /* New row with counter incremented by 1 */
    end;

    /* Case when time is greater than or equal to 4 PM: Insert two rows */
    else do;
        ind = ind + 1;
        output; /* New row with counter incremented by 1 */
        
        ind = ind + 1;
        output; /* New row with counter incremented by 2 */
    end;

    drop time_4pm; /* Drop the temporary variable */
run;


data eadates2(keep=permno ind);
    set sue_final(keep=ind permno rdqind where=(ind^=rdqind));
    /* Ensure that the date range is handled properly when date1 > date2 */
    min_date = min(ind, rdqind);
    max_date = max(ind, rdqind);
    
    /* Loop through all dates between date1 and date2 */
    do ind = min_date to max_date;
        output; /* Output each row for the expanded dates */
    end;

    drop min_date max_date; /* Clean up temporary variables */
run;

data eadates; set eadates1 eadates2; run;

proc sort data=eadates(where=(not missing(permno) and not missing(ind))) nodupkey; by permno ind; run;


proc sql;
create table permnodate
as select a.*, b.ind as rdq1
from permnodate(keep=permno lagqend ind date) a left join storage.corrtop10(where=(correlation>=&thresh) keep=permno1 permno2 qend correlation) c
on a.permno=c.permno1
and a.lagqend=c.qend
left join eadates(where=(not missing(permno) and not missing(ind))) b 
on c.permno2=b.permno
and a.ind=b.ind;
quit;


proc sort data=permnodate nodupkey; by permno date; run;

%iclink (ibesid=ibes.id, crspid=crsp.stocknames, outset=work.iclink);

proc sql;
create table recddet
as select a.*, b.permno, b.score
from ibes.recddet a left join iclink b 
on a.ticker=b.ticker;
quit;

proc sql;
create table recddet 
as select a.permno, a.anntims, b.ind
from recddet(where=(score<=2)) a left join dates b 
on a.anndats=b.date;
quit;
 
 
proc sort data=recddet(where=(not missing(permno) and not missing(ind) and not missing(anntims))) nodupkey; by permno ind anntims; run;
 
 
data recddet(keep=permno ind);
    set recddet(keep=ind permno anntims); /* Replace with your actual dataset name */

    /* Assuming the time column is already in time format */
    /* 4 PM in SAS time format is 16:00:00, which equals 57600 seconds */
    time_4pm = '16:00:00't;

    /* Case when time is less than 4 PM: Insert a row with counter+1 */
    if anntims < time_4pm then do;
        output; /* Original row */
        ind = ind + 1;
        output; /* New row with counter incremented by 1 */
    end;

    /* Case when time is greater than or equal to 4 PM: Insert two rows */
    else do;
        ind = ind + 1;
        output; /* New row with counter incremented by 1 */
        
        ind = ind + 1;
        output; /* New row with counter incremented by 2 */
    end;

    drop time_4pm; /* Drop the temporary variable */
run;


proc sort data=recddet(where=(not missing(permno) and not missing(ind))) nodupkey; by permno ind; run;


proc sql;
create table permnodate(drop=lagqend ind)
as select a.*, b.ind as recd
from permnodate(keep=permno lagqend ind date rdq1) a left join storage.corrtop10(where=(correlation>=&thresh) keep=permno1 permno2 qend correlation) c
on a.permno=c.permno1
and a.lagqend=c.qend
left join recddet(where=(not missing(permno) and not missing(ind))) b 
on c.permno2=b.permno
and a.ind=b.ind;
quit;
 

proc sort data=permnodate nodupkey; by permno date; run;


proc sql;
create table _crsp2
as select a.*, intnx('month',a.date,0,'E') as rankdate, b.mktrf,  a.ret-b.rf as exret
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
keep permno rankdate date exret mktrf dvix dvixpos;
run;

proc sql;
create table storage.crspeventsave&suffix
as select a.*, b.recd, b.rdq1
from _crsp2 a left join permnodate b 
on a.permno=b.permno
and a.date=b.date;
quit;

proc sort data=storage.crspeventsave&suffix; by permno rankdate; run;
proc reg data=storage.crspeventsave&suffix(where=(missing(recd) and missing(rdq1) and not missing (exret) and not missing(mktrf) and not missing(dvix))) 
noprint edf outest=vixbetanoevent;
      model exret=mktrf dvix;
	  by permno rankdate;
run;

proc reg data=storage.crspeventsave&suffix(where=(missing(recd) and missing(rdq1) and not missing (exret) and not missing(mktrf) and not missing(dvix))) 
noprint edf outest=vixbetaasymnoevent;
      model exret=mktrf dvix dvixpos;
	  by permno rankdate;
run;

proc sql;
create table storage.vixbetaasymnoevent&suffix
as select a.*, b.dvix+b.dvixpos as vixbetaposnoev, b.dvix as vixbetanegnoev
from storage.vixbetaallstk a left join vixbetaasymnoevent b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;

proc sql;
create table storage.vixbetaasymnoevent&suffix
as select a.*, b.dvix as vixbetanoev, b._edf_+3 as nobsnoev
from storage.vixbetaasymnoevent&suffix a left join vixbetanoevent b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;


PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;
PROC DATASETS LIB=work NOlist MEMTYPE=view kill;RUN; QUIT;


%mend;




/* 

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
 

%portrettable(vixbetapos, vixbetaasymnoevent, vixposout, ng=5, keepportret=1, portretname=posvixportm,
begindate="1Jan1986"d,enddate="30Nov2022"d, datafilter=filterprc>5 and meone>me_p20 and nobs>=14,  
betalist=vixbeta,longterm=6, doublesort=1, dsvar=vixbetaneg, nds=5);
*/
 