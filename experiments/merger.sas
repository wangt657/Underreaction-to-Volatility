libname storage '/scratch/ou/wangtong';

%let START=01JAN1980;  
%let END  =31DEC2012;
%let sfilter = ;
%let msfvars = permno date ret prc cfacshr;
%let msevars = exchcd shrcd shrout ncusip ticker comnam;


/*
%crspmerge(s=m,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

%let msfvars = permno date prc cfacshr;
%let msevars = exchcd shrcd ncusip ;

data crsp_m; set crsp_m; 
monthend=intnx('month',date,0,'E');
lagmonthend=intnx('month',date,-2,'E');
cusip6=substr(ncusip,1,6); 
run;

proc sql;
create table crsp_m 
as select a.*, b.shrout as lagshrout
from crsp_m a left join crsp_m b 
on a.permno=b.permno
and intck('month',b.date,a.date)=1;
quit;
*/



%crspmerge(s=d,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

proc sort data=crsp_d; by permno date; run;

data crsp_d; set crsp_d; 
by permno;
adjshare=shrout*cfacshr;
lagadjshare=lag(adjshare);
if first.permno then dshare=.;
else dshare=adjshare-lagadjshare;
cusip6=substr(ncusip,1,6); 
run;


*year(dateeff)=2012 and ;

data maall; 
set sdc.wrds_ma_details;
where 1980<=year(dateeff)<=2012 and (pct_stk>0 or sfcom="Yes") and status="Completed";
*pct_stk pctacq sfcom;
*rankval*pctacq*pct_stk;
*valgain=eqval*pctacq*pct_stk/amv/10000;
*monthend=intnx('month',dateeff,0,'E');
*lagmonthend=intnx('month',dateeff,-2,'E');
keep acusip master_cusip dateeff dateann rankval pctacq pct_stk;
run;

proc sql;
create table effdates
as select distinct dateeff 
from sdc.wrds_ma_details;
quit;

proc sql;
create table effdates
as select distinct a.*, b.date as tdate
from effdates a left join crsp.dsi b 
on b.date<=a.dateeff
group by a.dateeff
having b.date=max(b.date);
quit;


proc sql;
create table anndates
as select distinct dateann 
from sdc.wrds_ma_details;
quit;

proc sql;
create table anndates
as select distinct a.*, b.date as adate
from anndates a left join crsp.dsi b 
on b.date<=a.dateann
group by a.dateann
having b.date=max(b.date);
quit;


proc sql;
create table maall
as select a.*, b.tdate
from maall a left join effdates b 
on a.dateeff=b.dateeff;
quit;

proc sql;
create table maall
as select a.*, b.adate
from maall a left join anndates b 
on a.dateann=b.dateann;
quit;

proc sql;
create table maall
as select a.*,  b.permno, abs(b.prc) as prc, b.cfacshr 
from maall a left join crsp_d b 
on a.tdate=b.date
and a.acusip=b.cusip6;
quit;

proc sql;
create table maall
as select a.*,  b.permno as permno2, abs(b.prc) as prc2, b.cfacshr as cfacshr2
from maall a left join crsp_d b 
on a.adate=b.date
and a.acusip=b.cusip6;
quit;

proc sql;
create table maall
as select a.*, b.permno as tperm
from maall a left join crsp_d b 
on a.tdate=b.date
and a.master_cusip=b.cusip6;
quit;


data storage.maall(where=(not missing(permno))); 
set maall;
if missing(permno) then do;
permno=permno2;
prc=prc2;
cfacshr=cfacshr2;
end;
shareissue=rankval*100*pctacq*pct_stk/prc;
run;




data seo(where=(not missing(primaryshares))); 
set sdc.wrds_ni_details;
where  1980<=year(master_deal_date)<=2012 and not missing(cusip9) and expecteddate^="Withdrawn";
cusip8=substr(cusip9, 1, 8);
if missing(primaryshares) and missing(seconshares) then primaryshares=shares;
keep master_deal_date cusip8 primaryshares firstradedate amenddate settlement_date ticker filingdate;
format firstradedate yymmdd10.;
format settlement_date yymmdd10.;
run;


proc sql;
create table dealdates
as select distinct master_deal_date 
from seo;
quit;

proc sql;
create table dealdates
as select distinct a.*, b.date as tdate
from dealdates a left join crsp.dsi b 
on b.date<=a.master_deal_date 
group by a.master_deal_date 
having b.date=max(b.date);
quit;


proc sql;
create table filingdates
as select distinct filingdate 
from seo;
quit;

proc sql;
create table filingdates
as select distinct a.*, b.date as fdate
from filingdates a left join crsp.dsi b 
on b.date<=a.filingdate 
group by a.filingdate 
having b.date=max(b.date);
quit;


proc sql;
create table seo
as select a.*, b.tdate
from seo a left join dealdates b 
on a.master_deal_date=b.master_deal_date;
quit;


proc sql;
create table seo
as select a.*, b.fdate
from seo a left join filingdates b 
on a.filingdate=b.filingdate;
quit;


proc sql;
create table storage.seo
as select a.*,  b.permno,  b.cfacshr 
from seo a left join crsp_d b 
on a.tdate=b.date
and a.cusip8=b.ncusip;
quit;

proc sql;
create table storage.seo
as select a.*,  b.permno as permno2,  b.cfacshr as cfacshr2 
from storage.seo a left join crsp_d b 
on a.fdate=b.date
and a.cusip8=b.ncusip;
quit;


data storage.seo(where=(not missing(permno)));
set storage.seo;
if missing(permno) then permno=permno2;
if missing(cfacshr) then cfacshr=cfacshr2;
run;


data shareevents;
set crsp_d;
where dshare/lagadjshare>0.3 and exchcd in (1 2 3) and shrcd in (10 11);
dshare=dshare*1000;
keep permno dshare date;
run;


proc sql;
create table shareevents
as select a.*, b.tdate as madate, b.shareissue*b.cfacshr as shareissue
from shareevents a left join storage.maall b 
on a.permno=b.permno
and a.date-60<=b.tdate<=a.date;
quit;

data shareevents;
set shareevents;
sharedif=abs(shareissue-dshare)/dshare;
run;

proc sort data=shareevents(where=(not missing(shareissue))) out=sharema; by permno madate sharedif; run;

proc sort data=sharema out=sharema nodupkey; by permno madate; run;

proc sql;
create table sharema
as select distinct permno, date, dshare, sum(shareissue) as shareissue
from sharema
group by permno ,date;
quit;



data shareevents;
set crsp_d;
where dshare/lagadjshare>0.3 and exchcd in (1 2 3) and shrcd in (10 11);
dshare=dshare*1000;
keep permno dshare date;
run;


proc sql;
create table shareevents
as select a.*, b.tdate as seodate, b.primaryshares*b.cfacshr as shareissue
from shareevents a left join storage.seo b 
on a.permno=b.permno
and a.date-60<=b.tdate<=a.date;
quit;

data shareevents;
set shareevents;
sharedif=abs(shareissue-dshare)/dshare;
run;


proc sort data=shareevents(where=(not missing(shareissue))) out=shareseo; by permno seodate sharedif; run;

proc sort data=shareseo out=shareseo nodupkey; by permno seodate; run;

proc sql;
create table shareseo
as select distinct permno, date, dshare, sum(shareissue) as shareissue
from shareseo
group by permno ,date;
quit;

data shareboth;
set sharema shareseo;
run;

proc sql;
create table shareboth
as select distinct permno, date, dshare, sum(shareissue) as shareissue, abs(sum(shareissue)-dshare)/dshare as error
from shareboth
group by permno ,date;
quit;

data shareboth; set shareboth; dshareres=max(0, dshare-shareissue)/dshare; run;

proc means data=shareboth; var dshareres; run;

proc univariate data=shareseo; var shareissue; run;

data shareevents;
set crsp_d;
where dshare/lagadjshare>0.3 and exchcd in (1 2 3) and shrcd in (10 11) and abs(prc)>5;
issuesize=dshare/lagadjshare;
dshare=dshare*1000;
keep permno dshare date issuesize prc;
run;

proc sql;
create table shareevents
as select a.*, b.permno as permnoma, b.shareissue as maissue
from shareevents a left join sharema b 
on a.permno=b.permno
and a.date=b.date;
quit;

proc sql;
create table shareevents
as select a.*, b.permno as permnoseo, b.shareissue as seoissue
from shareevents a left join shareseo b 
on a.permno=b.permno
and a.date=b.date;
quit;

data tmp; set shareevents; where not missing(permnoseo) or not missing(permnoma); run;

data tmp; set shareevents; where not missing(permnoma); run;

data tmp; set shareevents; where missing(permnoseo) and missing(permnoma); run;



/*
data tmp; set crsp_d; where permno=16852; run;

data tmp; set seo; where cusip="265504"; run;

data tmp; set ma2012; where acusip="017175"; run;

data tmp; set sdc.wrds_ni_details; where substr(cusip,1,6)="318672" ; format settlement_date yymmdd10.; run;

data tmp; set sdc.wrds_ni_details; where  ticker="FBP" ; format settlement_date yymmdd10.; run;

*and year(master_deal_date)=2010;

data tmp; set sdc.wrds_ma_details; where status="Withdrawn"; run;

*/

