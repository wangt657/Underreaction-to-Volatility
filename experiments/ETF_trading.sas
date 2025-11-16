PROC IMPORT 
    DATAFILE="/scratch/ou/wangtong/ETF_SHO.xlsx"  /* Specifies the path to your text file */
    OUT=etfsho                /* Names the new SAS dataset */
    DBMS=xlsx                         /* Specifies the file type (use CSV for comma, TAB for tab, DLM for other delimiters) */
    REPLACE;                         /* Overwrites the dataset if it already exists */
    GETNAMES=YES;                    /* Tells SAS the first row contains variable names */
RUN;

proc sort data=cboe.cboe nodupkey out=cboe; by date; run; 

data cboe; set cboe; dvix=vix-lag(vix); dvxo=vxo-lag(vxo);run;

proc sql;
create table cboe 
as select a.date, a.dvix, a.dvxo, b.mktrf
from cboe a left join ff.factors_daily b 
on a.date=b.date;
quit;

proc sort data=etfsho; by ticker date; run;

data etfsho; set etfsho; by ticker; 
lagshrout=lag(shrout);
if first.ticker then do; 
dshare=.; 
dsharep=.;
end;
else do;
dshare=shrout-lagshrout;
dsharep=dshare/lagshrout; 
end;
run;


proc sgplot data=etfsho(where=(ticker="SPY"));
series x=date y=dsharep;
run;

proc sql;
create table etfsho
as select a.*, b.dvix, b.dvxo, b.mktrf
from etfsho a left join cboe b 
on a.date=b.date;
quit;

data etfsho; set etfsho; if dvix>0 then dvixp=dvix; else dvixp=0; run;

proc sql;
create table spetfsho
as select a.date, a.dvix, a.dvixp, a.mktrf, a.dshare as dshare1, b.dshare as dshare2
from etfsho(where=(ticker="SPY")) a left join etfsho(where=(ticker="IVV")) b 
on a.date=b.date;
quit;
data spetfsho; set spetfsho; dshare=sum(dshare1,dshare2);run;

proc reg data=etfsho(where=(date>'1jan2005'd and ticker="QQQ"));
model dsharep=mktrf dvix dvixp;
run;
proc reg data=spetfsho(where=(date>'1jan2005'd));
model dshare=mktrf dvix dvixp;
run;


data dates; set crsp.dsi; where date>'1jan1996'd; n=_n_; keep date n; run;
proc sql;
create table dates as select a.date, b.date as lagdate5
from dates a left join dates b 
on a.n-5=b.n;
quit;


proc sql;
create table etfshow
as select distinct a.date, b.ticker, count(b.date) as nd, sum(b.dshare) as dshare,
 sum(b.dvix) as dvix, exp(sum(log(1+b.mktrf)))-1 as mktrf,
 exp(sum(log(1+b.dsharep)))-1 as dsharep
from dates a left join etfsho b 
on a.lagdate5<b.date<=a.date
group by b.ticker,  a.date;
quit;


data etfshow; set etfshow; if dvix>0 then dvixp=dvix; else dvixp=0; run;

proc sql;
create table spetfshow
as select a.date, a.dvix, a.dvixp, a.mktrf, a.dshare as dshare1, b.dshare as dshare2,
a.dsharep as dsharep1, b.dsharep as dsharep2
from etfshow(where=(ticker="SPY")) a left join etfshow(where=(ticker="IVV")) b 
on a.date=b.date;
quit;

data spetfshow; set spetfshow; dshare=sum(dshare1,dshare2); dsharep=mean(dsharep1,dsharep2); run;


    proc model data=etfshow(where=('1jan2023'd>date>'1jan2005'd and ticker="QQQ" and abs(dsharep)<.5));
	   instruments mktrf dvix dvixp;
	   dsharep=b0+b1*mktrf+b2*dvix+b3*dvixp;
	   fit dsharep/ gmm kernel=(bart,6,0) vardef=n;
	   ods output ParameterEstimates=estimates;
	run;	
	

	proc model data=spetfshow(where=(date>'1jan2000'd));
	   instruments mktrf dvix dvixp;
	   dsharep=b0+b1*mktrf+b2*dvix+b3*dvixp;
	   fit dsharep/ gmm kernel=(bart,2,0) vardef=n;
	   ods output ParameterEstimates=estimates;
	run; 

/***************** with permium/discount ************/

PROC IMPORT 
    DATAFILE="/scratch/ou/wangtong/ETF_INFO1.xlsx"  /* Specifies the path to your text file */
    OUT=etfsho                /* Names the new SAS dataset */
    DBMS=xlsx                         /* Specifies the file type (use CSV for comma, TAB for tab, DLM for other delimiters) */
    REPLACE;                         /* Overwrites the dataset if it already exists */
    GETNAMES=YES;                    /* Tells SAS the first row contains variable names */
RUN;


proc sort data=cboe.cboe nodupkey out=cboe; by date; run; 

data cboe; set cboe; dvix=vix-lag(vix); dvxo=vxo-lag(vxo);run;

proc sql;
create table cboe 
as select a.date, a.dvix, a.dvxo, b.mktrf
from cboe a left join ff.factors_daily b 
on a.date=b.date;
quit;

proc sort data=etfsho; by ticker date; run;

data etfsho; set etfsho; by ticker; 
lagshrout=lag(shares);
lagprem=lag(price)/lag(NAV);
if first.ticker then do; 
dshare=.; 
dsharep=.;
dprem=.;
end;
else do;
dshare=shares-lagshrout;
dsharep=dshare/lagshrout; 
dprem=price/nav-lagprem;
end;
run;


proc sgplot data=etfsho(where=(ticker="SPY"));
series x=date y=dsharep;
run;

proc sql;
create table etfsho
as select a.*, b.dvix, b.dvxo, b.mktrf
from etfsho a left join cboe b 
on a.date=b.date;
quit;

data etfsho; set etfsho; if dvix>0 then dvixp=dvix; else dvixp=0; run;

proc reg data=etfsho(where=(date>'1jan2007'd and (date>'10jul2007'd or date<'1jun2007'd) and ticker="IWM"));
model dsharep=mktrf dvix dvixp;
run;



data dates; set crsp.dsi; where date>'1jan1996'd; n=_n_; keep date n; run;
proc sql;
create table dates as select a.date, b.date as lagdate5
from dates a left join dates b 
on a.n-5=b.n;
quit;


proc sql;
create table etfshow
as select distinct a.date, b.ticker, count(b.date) as nd, sum(b.dshare) as dshare,
 sum(b.dvix) as dvix, exp(sum(log(1+b.mktrf)))-1 as mktrf,
 exp(sum(log(1+b.dsharep)))-1 as dsharep, sum(dprem) as dprem
from dates a left join etfsho b 
on a.lagdate5<b.date<=a.date
group by a.date, b.ticker;
quit;


data etfshow; set etfshow; if dvix>0 then dvixp=dvix; else dvixp=0; run;


proc reg data=etfshow(where=(date>'1jan2006'd and (date>'10jul2007'd or date<'1jun2007'd) and ticker="IWM"));
model dsharep=mktrf dvix dvixp;
run;


proc model data=etfshow(where=(date>'1jan2006'd and (date>'10jul2007'd or date<'1jun2007'd) and ticker="IWM"));
	   instruments mktrf dvix dvixp;
	   dsharep=b0+b1*mktrf+b2*dvix+b3*dvixp;
	   fit dsharep/ gmm kernel=(bart,2,0) vardef=n;
	   ods output ParameterEstimates=estimates;
run; 



proc sql;
create table spetfsho
as select a.date, a.dvix, a.dvixp, a.mktrf, a.dshare as dshare1, b.dshare as dshare2
from etfsho(where=(ticker="SPY")) a left join etfsho(where=(ticker="IVV")) b 
on a.date=b.date;
quit;
data spetfsho; set spetfsho; dshare=sum(dshare1,dshare2);run;

proc reg data=etfsho(where=(date>'1jan2005'd and ticker="QQQ"));
model dsharep=mktrf dvix dvixp;
run;

proc sgplot data=etfshow(where=(ticker="IWM" and (date>'10jul2007'd or date<'1jun2007'd)));
series x=date y=dsharep;
run;

data tmp; set etfshow; where ticker="IWM"; run;
proc sort data=tmp(where=(ticker="IWM" and (date>'1jul2007'd or date<'1jun2007'd))); by dshare; run;



/***************** retail trading ********************/


options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;
%crspmerge(s=m,start=1jan2009,end=31Dec2021,sfvars=permno date prc,
sevars=exchcd shrcd shrout);

data crsp_m;set crsp_m;where exchcd in (1 2 3) and shrcd in (10 11); me=abs(prc*shrout); run;

data retail;
set storage.allretailimb_common;
stor1=sum(stor1a,stor1b,stor1c);
stor2=sum(stor2a,stor2b,stor2c);
stoiso=sum(stoisoa, stoisob, stoisoc);
keep permno date stor1 stor2 stoiso;
run;

proc sort data=cboe.cboe nodupkey out=cboe; by date; run; 

data cboe; set cboe; dvix=vix-lag(vix); dvxo=vxo-lag(vxo);run;

proc sql;
create table cboe 
as select a.date, a.dvix, a.dvxo, b.mktrf
from cboe(where=(date>'1jan2009'd)) a left join ff.factors_daily b 
on a.date=b.date;
quit;

data cboe; set cboe; if dvix>0 then dvixp=dvix; else dvixp=0;run;

proc sql;
create table retail
as select a.*, intnx('month',a.date,0,'E') as monthend, b.dvix, b.mktrf, dvixp
from retail a left join cboe b 
on a.date=b.date;
quit;


proc sort data=retail; by permno monthend; run;

proc reg data=retail(where=(date>'1jan2010'd )) noprint edf outest=tmpretail;
by permno monthend;
model stor2=mktrf dvix dvixp;
run;

proc sql;
create table tmpretail
as select a.*, b.me
from tmpretail a left join crsp_m b 
on a.permno=b.permno
and intck('month',b.date,a.monthend)=1;
quit;

proc sort data=tmpretail; by monthend; run;
proc rank data=tmpretail groups=10 out=tmpretail;
by monthend;
var me;
ranks mer;
run;

proc means data=tmpretail(where=(mer<=5 and _edf_>=13)); var mktrf dvix dvixp; run;



