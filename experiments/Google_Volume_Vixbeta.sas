libname storage '/scratch/ou/wangtong';

options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;
%crspmerge(s=d,start=1jan1993,end=31Dec2024,sfvars=permno date ret vol prc,
sevars=exchcd shrcd shrout);

data cboe; set cboe.cboe; keep date vix vxo; run;
proc sort data=cboe nodupkey; by date; run;
data cboe; set cboe; dvix=vix-lag(vix); dvxo=vxo-lag(vxo); where date>='1jan2000'd;run;

proc sql;
create table cboe 
as select a.*, b.mktrf
from cboe a left join ff.factors_daily b 
on a.date=b.date;
quit;

data cboe; set cboe; 
if dvix>0 then dvixp=dvix; else dvixp=0;  
run;

proc sql;
create table crsp_d
as select a.*, intnx('month',a.date,0,'E') as monthend, b.mktrf, b.dvix, b.dvixp
from crsp_d a left join cboe b 
on a.date=b.date
order by a.permno, monthend;
quit;


proc reg data=crsp_d(where=(not missing(ret) and not missing(mktrf))) noprint edf outest=vixbeta; 
by permno monthend;
model ret=mktrf dvix dvixp;
run;

proc sql;
create table vixbeta
as select a.*, b.tickerstock
from vixbeta a left join storage.googletrends b 
on a.permno=b.permno
and a.monthend=b.monthend;
quit;

proc sql;
create table vixbeta
as select a.*, b.misp
from vixbeta a left join mydata.stambaughmisp(where=(monthenddate>'1jan2001'd)) b 
on a.permno=b.permno
and intck('month',b.monthenddate,a.monthend)=1;
quit;

data vixbeta ; set vixbeta; tickerstock1=coalesce(tickerstock,0); run;
proc sort data=vixbeta; by monthend; run;


%include "/home/ou/wangt657/mymacros/winsor.sas";

%winsor(vixbeta, vixbetawin, monthend, tickerstock1  
, winsor, 1 99);

proc standard data=vixbetawin mean=0 std=1 out=vixbetawinz;
    by monthend;
    var tickerstock1;
run;

proc reg data=vixbetawinz(where=(_edf_>14 and monthend>'1jan2005'd)) edf outest=tmp noprint; 
by monthend;
model dvixp=tickerstock1;
run;

proc model data=tmp(where=(_edf_>200));
   instruments /intonly;
   tickerstock1=b;
   fit tickerstock1/ gmm kernel=qs vardef=n;
   ods output ParameterEstimates=estimates;
run; 


proc reg data=vixbetawinz(where=(_edf_>14 and monthend>'1jan2001'd)) edf outest=tmp noprint; 
by monthend;
model dvixp=misp;
run;

proc model data=tmp(where=(_edf_>200));
   instruments /intonly;
   misp=b;
   fit misp/ gmm kernel=qs vardef=n;
   ods output ParameterEstimates=estimates;
run; 



proc rank data=vixbeta(where=(_edf_>14 and tickerstock1>0)) groups=2 out=vixbeta2;
by monthend;
var tickerstock1;
ranks gvr;
run;

proc sort data=vixbeta2; by gvr; run;
proc means data=vixbeta2; by gvr; var mktrf dvix dvixp; run;
proc means data=vixbeta(where=(tickerstock1=0)); var mktrf dvix dvixp; run;


/******************portfolio method*******************/

libname mydata '/home/ou/wangt657/data';
options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;
%crspmerge(s=d,start=1jan2001,end=31Dec2024,sfvars=permno date ret,
sevars=exchcd shrcd );

data crsp_d; set crsp_d; monthend= intnx('month',date,0,'E'); run;

proc sql;
create table crsp_d
as select a.*, b.tickerstock
from crsp_d a left join storage.googletrends b 
on a.permno=b.permno
and a.monthend=b.monthend;
quit;

proc sql;
create table crsp_d
as select a.*, b.misp
from crsp_d a left join mydata.stambaughmisp(where=(monthenddate>'1jan2001'd)) b 
on a.permno=b.permno
and intck('month',b.monthenddate,a.monthend)=1;
quit;

/********************************************************/

data crsp_d; set crsp_d; where exchcd in (1 2 3) and shrcd in (10 11); run;

proc sql;
create table oib
as select a.date, a.permno, a.stor2b as retailsto, 
a.stoisob as isosto, a.stor2b*b.shrout/b.vol as retailsto2, a.stoisob*b.shrout/b.vol as isosto2,
intnx('qtr',a.date,0,'E') as qend, b.vol, 
(a.stor2b+a.stor2a+a.stor2c)*b.shrout*abs(b.prc) as stordv, abs(b.prc*b.shrout) as me,
(a.stoisob+a.stoisoa+a.stoisoc)*b.shrout*abs(b.prc) as stoisodv
from storage.allretailimb_common a left join crsp_d b 
on a.permno=b.permno
and a.date=b.date;
quit;

data dates; set crsp.dsi; where date>'1jan2010'd; lagdate=lag(date); keep date lagdate; run;

proc sql;
create table oib2
as select a.*, b.retailsto as lagretailsto, b.isosto as lagisosto, b.retailsto2 as lagretailsto2,
b.isosto2 as lagisosto2
from oib(where=(date>'1jan2010'd)) a left join dates c
on a.date=c.date
left join oib b 
on c.lagdate=b.date
and a.permno=b.permno;
quit;



data cboe; set cboe.cboe; keep date vix vxo; run;
proc sort data=cboe nodupkey; by date; run;
data cboe; set cboe; dvix=vix-lag(vix); dvxo=vxo-lag(vxo); where date>='1jan2000'd;run;

proc sql;
create table cboe 
as select a.*, b.mktrf
from cboe a left join ff.factors_daily b 
on a.date=b.date;
quit;

data cboe; set cboe; 
if dvix>0 then dvixp=dvix; else dvixp=0;  
run;

proc sql;
create table oib2
as select a.*, b.mktrf, b.dvix, b.dvixp
from oib2 a left join cboe b 
on a.date=b.date
order by a.permno, qend;
quit;

data oib2; set oib2; retailsign=sign(retailsto2); lagretailsign=sign(lagretailsto2); run;

proc reg data=oib2(where=(not missing(retailsto2) and not missing(lagretailsto2) and not missing(mktrf))) noprint edf outest=retailvixbeta; 
by permno qend;
model retailsign=mktrf dvix dvixp lagretailsign;
run;

proc means data=oib2 noprint; by permno qend; var vol; output out=qvol sum=vol; run;

proc sql;
create table retailvixbeta
as select a.*, b.vol
from retailvixbeta a left join qvol b 
on a.permno=b.permno
and a.qend=b.qend;
quit;

ods listing close;                         *suppress printed output;
ods output ParameterEstimates=estimates;   *capture the table;

proc model data=retailvixbeta(where=(qend>'1jan2011'd and _edf_>45 and vol>15000000));
   parms b0;
   instruments / intonly;
   mktrf = b0;
   fit mktrf / gmm kernel=(bart,1,0) vardef=n;
run;
quit;

ods listing;                               *turn listing back on;


proc sort data=retailvixbeta(where=(_edf_>45 and vol>15000000)) out=tmp; by mktrf; run;
data tmp; set oib2; where permno=18558 and qend=23466; format qend yymmdd10.; run;



proc sort data=oib; by date; run;
proc means data=oib noprint; by date; var stordv stoisodv me; output out=tmp sum=stordv stoisodv me; run;

data cboe; set cboe.cboe; keep date vix vxo; run;
proc sort data=cboe nodupkey; by date; run;
data cboe; set cboe; dvix=vix-lag(vix); dvxo=vxo-lag(vxo); where date>='1jan1993'd;run;

proc sql;
create table cboe 
as select a.*, b.mktrf
from cboe a left join ff.factors_daily b 
on a.date=b.date;
quit;

data cboe; set cboe; 
if dvix>0 then dvixp=dvix; else dvixp=0;  
run;

proc sql;
create table tmpts
as select a.*, b.mktrf, b.dvix, b.dvixp, stordv/me as stordv2, stoisodv/me as stoisodv2
from tmp a left join cboe b 
on a.date=b.date;
quit;

proc model data=tmpts(where=(date>'1jan2010'd));
   parms b0 b1 b2;
   instruments mktrf dvix dvixp;
   stoisodv2 = b0+b1*mktrf+b2*dvix+b3*dvixp;
   fit stoisodv2 / gmm kernel=(bart,1,0) vardef=n;
run;





proc sql;
create table oib
as select a.date, a.permno, 
intnx('qtr',a.date,0,'E') as qend, b.vol, 
(a.sto2b+a.sto2a+a.sto2c)*b.shrout*abs(b.prc) as stodv, abs(b.prc*b.shrout) as me
from storage.allimb a left join crsp_d b 
on a.permno=b.permno
and a.date=b.date;
quit;

proc sort data=oib; by date; run;
proc means data=oib noprint; by date; var stodv me; output out=tmp sum=stodv me; run;


proc sql;
create table tmpts
as select a.*, b.mktrf, b.dvix, b.dvixp, stodv/me as stodv2, b.vix
from tmp a left join cboe b 
on a.date=b.date;
quit;

proc sort data=tmpts; by date; run;
data tmpts; set tmpts; lagsto=lag(stodv2); run;

proc model data=tmpts(where=(date>'1jan1993'd ));
   parms b0 b1 b2;
   instruments mktrf dvix dvixp lagsto;
   stodv2 = b0+b1*mktrf+b2*dvix+b3*dvixp+b4*lagsto;
   fit stodv2 / gmm kernel=(bart,1,0) vardef=n;
run;


