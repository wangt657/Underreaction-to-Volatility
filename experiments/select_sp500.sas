libname storage '/scratch/ou/wangtong';
libname mydata '/home/ou/wangt657/data';

%global workpath;
%let workpath=/home/ou/wangt657/Underreaction to volatility;


%include "&workpath/macros/portrettable.sas";
%include "&workpath/macros/portreturn.sas";
%include "&workpath/macros/portchar.sas";


%portrettable(vixbetapos, vixbetaallstk, storage.vixouta, ng=5, keepportret=1, portretname=vixportm, 
begindate='1Jan2001'd,enddate='30Nov2022'd, datafilter=shrcd in (10 11) and filterprc>1,  
betalist=vixbeta  mktbeta ,longterm=6, charnw=1);


proc sql;
create table storage.vixbetasp
as select a.*, b.permno as permsp
from storage.vixbetaallstk a left join crsp.dsp500list_v2 b 
on a.permno=b.permno
and b.mbrstartdt<=a.rankdate<=b.mbrenddt;
quit;


%portrettable(vixbetapos, vixbetasp, storage.vixouta, ng=5, keepportret=1, portretname=vixportm, 
begindate='1Jan2001'd,enddate='30Nov2022'd, datafilter=not missing(permsp) and shrcd in (10 11),  
betalist=vixbeta  mktbeta ,longterm=6, charnw=1);





options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;
%crspmerge(s=m,start=1jan1986,end=31Dec2022,sfvars=permno permco date prc vol,
sevars=exchcd shrcd shrout ncusip);

data crsp_m; set crsp_m; where month(date)=5 and exchcd in (1 2 3 4 10 13 16 17) and shrcd in (10 11); me=abs(prc*shrout);  
monthend=intnx('month',date,0,'E'); drop exchcd shrcd; run;

proc sort data=crsp_m; by permco date; run;
proc means data=crsp_m noprint; var me; by permco date; output out=crsp_m2 sum=me; run;

proc sort data=crsp_m2;
    by date descending me;
run;

data crsp_m2;
    set crsp_m2;
    by date descending me;
    if first.date then count = 0;
    count + 1;
    if count <= 3000;
run;

proc sql;
create table crsp_m 
as select a.*, b.count
from crsp_m a left join crsp_m2 b 
on a.permco=b.permco
and a.date=b.date;
quit;

data crsp_m; set crsp_m; year=year(date); run;

data storage.vixbetasp; set storage.vixbetasp; year=year(intnx('month',rankdate,-5,'E')); run;

proc sql;
create table storage.vixbetasp
as select a.*, b.count
from storage.vixbetasp a left join crsp_m b 
on a.permno=b.permno
and a.year=b.year;
quit;


%portrettable(vixbetapos, vixbetasp, storage.vixoutsp, ng=5, keepportret=1, portretname=vixportm, 
begindate='1Jan2001'd,enddate='30Nov2022'd, datafilter=100<count and not missing(permsp), doublesort=1, dsvar=vixbetaneg, nds=5, 
betalist=vixbeta  mktbeta ,longterm=6, charnw=1);

%portrettable(vixbetapos, vixbetasp, storage.vixoutsp, ng=5, keepportret=1, portretname=vixportm, 
begindate='1Jan2001'd,enddate='30Nov2022'd, datafilter= missing(permsp) and 200<count<=1000 and not missing(count), doublesort=1, dsvar=vixbetaneg, nds=5,
betalist=vixbeta  mktbeta ,longterm=6, charnw=1);

%portrettable(vixbetapos, vixbetasp, storage.vixoutr2, ng=5, keepportret=1, portretname=vixportm, 
begindate='1Jan2001'd,enddate='30Nov2022'd, datafilter=filterprc>1 and missing(permsp) and count>1500 and not missing(count), doublesort=1, dsvar=vixbetaneg, nds=5,  
betalist=vixbeta  mktbeta ,longterm=6, charnw=1);



%portrettable(vixbetapos, vixbetaallstk, storage.vixoutsp, ng=5, keepportret=1, portretname=vixportm, 
begindate='1Jan2001'd,enddate='30Nov2022'd, datafilter=filterprc>1, doublesort=1, dsvar=vixbetaneg, nds=5, 
betalist=vixbeta  mktbeta ,longterm=6, charnw=1);


options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;
%crspmerge(s=m,start=1jan1986,end=31Dec2022,sfvars=permno permco date prc vol ret,
sevars=exchcd shrcd shrout);
%crspmerge(s=d,start=1jan1986,end=31Dec2022,sfvars=permno permco date prc vol ret,
sevars=exchcd shrcd);

proc sql;
create table crsp_vol
as select distinct a.permno, intnx('month',a.date,1,'E') as monthend, mean(b.vol/b.shrout) as to
from crsp_m(keep=permno date) a left join crsp_m(keep=permno date vol shrout) b 
on a.permno=b.permno
and intck('month',b.date,a.date) in (0 1 2)
group by a.permno, a.date;
quit;

data crsp_d; set crsp_d; monthend=intnx('month',date,0,'E'); illiq=abs(ret/(vol*prc)); run;
proc sort data=crsp_d; by permno monthend; run;
proc means data=crsp_d noprint; by permno monthend; var illiq; output out=illiq_month mean=illiq; run;

proc sql;
create table crsp_vol
as select distinct a.*, mean(b.illiq) as illiq
from crsp_vol a left join illiq_month(keep=permno monthend illiq) b 
on a.permno=b.permno
and intck('month',b.monthend,a.monthend) in (1 2 3)
group by a.permno, a.monthend;
quit;



proc sql;
create table storage.vixbetaallstk1
as select a.*, b.to , b.illiq
from storage.vixbetaallstk a left join crsp_vol b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;

proc sql;
create table storage.vixbetaallstk1
as select distinct a.*, b.sharepct as etfratio
from storage.vixbetaallstk1 a left join storage.etfratios b 
on a.permno=b.permno
and intck('qtr',b.date,a.rankdate)=1;
quit;

proc sort data=storage.vixbetaallstk1 nodupkey; by permno rankdate; run;

data storage.vixbetaallstk1; set storage.vixbetaallstk1; etfratio=coalesce(etfratio,0); run;

data spread; set storage.allstats(keep=ymd effspread_rth cusip8); 
date = input(put(ymd, 8.), yymmdd8.);;
monthend= intnx('month',date,0,'E');
format date yymmdd10.;  
run;
proc sort data=spread; by cusip8 monthend; run;
proc means data=spread noprint; by cusip8 monthend; var effspread_rth; output out=spreadm mean=effspread; run;
proc sql;
create table storage.spreadm
as select a.*, b.permno
from spreadm a left join crsp_m b 
on a.cusip8=b.ncusip
and intck('month',a.monthend,b.date)=0;
quit;
proc sql;
create table storage.vixbetaallstk1
as select a.*, b.effspread
from storage.vixbetaallstk1 a left join storage.spreadm b 
on a.permno=b.permno
and a.rankdate=b.monthend;quit;

data tmp; set storage.vixbetaallstk1; where not missing(effspread); run;

proc sort data= storage.vixbetaallstk1; by rankdate; run;
proc rank data= storage.vixbetaallstk1 groups=10 out= storage.vixbetaallstk1;
by rankdate;
var illiq;
ranks sprdr;
run;

proc sort data= storage.vixbetaallstk1; by rankdate sprdr; run;
proc rank data= storage.vixbetaallstk1 groups=3 out= storage.vixbetaallstk1;
by rankdate ;
var etfratio;
ranks mer;
run;

%portrettable(vixbetapos, vixbetaallstk1 , storage.vixoutsp, ng=5, keepportret=1, portretname=vixportm, 
begindate='1Jan2001'd,enddate='30Nov2022'd, datafilter=filterprc>1 and mer=0 , doublesort=1, dsvar=vixbetaneg, nds=5, 
betalist=vixbeta  mktbeta ,longterm=12, charnw=1);




proc sort data=storage.vixbetaallstk1; by rankdate; run;
proc means data=storage.vixbetaallstk1(where=(not missing(etfratio))) noprint; by rankdate; var etfratio; output out=tmp mean=ratio; run;
data tmp; set tmp; format rankdate yymmdd10.; run;