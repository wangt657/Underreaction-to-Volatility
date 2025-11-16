%include '/home/ou/wangt657/Short Volume Daily/Macros/shortint.sas';

%shortint(1jan1986, 31Dec2022);

data storage.shortint;
set storage.shortint;
where date>'1oct2007'd or (date<'1oct2007'd and day(date)<20);
*where day(date)<20;
run;

options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;
%let sfilter = (shrcd in (10,11) and exchcd in (1 2 3));

%crspmerge(s=d,start=1jan1986,end=31Dec2022,sfvars=permno date cfacshr vol prc ,
sevars=exchcd shrcd shrout facshr, filters=&sfilter);

data crsp_d; set crsp_d; voladj=vol*cfacshr; me=abs(prc*shrout); prc=abs(prc); run;

proc sql;
create table shortint
as select a.*,  a.shortint*b.cfacshr as shortintadj, b.exchcd, b.shrcd, a.shortint/b.shrout as sir, b.voladj
from storage.shortint a left join crsp_d b 
on a.permno=b.permno
and a.date=b.date;
quit;


data shortint; set shortint; 
monthend=intnx('month',date,0,'E');
run;

proc sort data=shortint; by permno date; run;
proc sort data=shortint nodupkey; by permno monthend; run;

proc sql;
create table shortint
as select a.*, a.sir-b.sir as dsir
from shortint a left join shortint b 
on a.permno=b.permno
and intck('month',b.monthend,a.monthend)=1;
quit;


options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;

%let sfilter = (exchcd in (1 2 3) and shrcd in (10,11));
%crspmerge(s=m,start=1jan1985,end=31Dec2020,sfvars=permno date ret vol shrout prc,
sevars=exchcd shrcd, filters=&sfilter);

data ffmommonthly;
set ff.factors_monthly;
keep  mktrf smb umd hml rf monthend;
where date>'1jan1986'd;
monthend=intnx('month',dateff,-1,'E');
run;
proc sql;
create table ffmommonthly 
as select a.*, b.rmw, b.cma
from ffmommonthly a left join storage.ff5f b 
on a.monthend=b.monthend;
quit;

proc sql;
create table vixsub
as select a.*, b.ret
from storage.vixbeta(where=(not missing(vixbeta) and filterprc>5)) a left join crsp_m b
on a.permno=b.permno
and intck('month',a.rankdate,b.date)=1;
quit;

proc sql;
create table vixsub
as select a.*, abs(b.prc*b.shrout) as me, b.vol/b.shrout as sto, b.ret as lagret
from vixsub a left join crsp_m b
on a.permno=b.permno
and intck('month',a.rankdate,b.date)=0;
quit;

/*
proc sql;
create table vixsub
as select a.*, b.tovixbeta2
from vixsub a left join storage.toreg b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;
*/

proc sql;
create table vixsub
as select a.*, (b.callvolume+b.putvolume)/b.stksh as oto,  (b.callvolume+b.putvolume)/b.stkvol as os,
(b.callopen+b.putopen)/b.stksh as opento,
(b.callvolume-b.putvolume)/b.stksh as cpto,
(b.callvolume-b.putvolume)/b.stkvol as cpos,
b.callvolume/b.stksh as cto,
b.putvolume/b.stksh as pto,
(b.callopen-b.putopen)/b.stksh as cpopento
from vixsub a left join storage.optvolmonth b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;

/*
proc sql;
create table vixsub
as select a.*, b.divs1, b.divs2, b.divs3, b.ivs1a, b.ivs1b, b.ivs2a, b.ivs2b
from vixsub a left join storage.divspread(where=(score<3)) b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;*/

proc sort data=storage.syntheticdaily; by permno monthend; run;
proc means data=storage.syntheticdaily(where=(intck('month',date,exdate)<=3)) noprint; by permno monthend; var srratio;
output out=synthetic median=srratio; run;


proc sql;
create table vixsub 
as select a.*, b.srratio 
from vixsub a left join synthetic b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;


proc sql;
create table vixsub
as select a.*, b.mktbeta/b.ivol as bivolratio 
from vixsub a left join storage.simplebeta b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;

proc sql;
create table vixsub
as select a.*, b.sir, b.sir*a.sto as stosir, b.dsir
from vixsub a left join shortint b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;

proc sql;
create table vixsub
as select a.*, b.sirres
from vixsub a left join storage.shortintres b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;



proc sql;
create table vixsub
as select a.*, b.tickerstock
from vixsub a left join storage.googletrends b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;

data vixsub; set vixsub; 
if missing(stosir) then stosir2=0; else stosir2=stosir;
if missing(sir) then sir2=0; else sir2=sir; 
if missing(oto) then oto2=0; else oto2=oto;
stosir3=sir2/sto;
stodsir=dsir/sto;
if missing(os) then os2=0; else os2=os;
if missing(dsir) then dsir2=0; else dsir2=dsir;
if missing(tickerstock) then tickerstock2=0; else tickerstock2=tickerstock;
run;

 

proc sort data=vixsub; by rankdate; run;

proc rank data=vixsub groups=4 out=vixsub;
by rankdate;
var bivolratio;
ranks bir;
run;

*where not missing(oto);
*and not missing(opento);

*if missing(oto) then oto=0;
data storage.vixsub3; set vixsub; where exchcd^=3 and not missing(sirres);   run;
/*
%portfolio_indepsorts(storage.vixsub3, ret, 100, 5, rankdate, storage.vixbetayret,
sir2, vixbeta, 3, "1jan1986"d, '31dec2020'd, 1, alpha,  
factordata=ffmommonthly, factordate=monthend , layout=h,
factorlist=mktrf smb umd hml, nf=4， presortlevel=double, prevar2=me);
*/


%portfolio_indepsorts(storage.vixsub3, ret, 100, 5, rankdate, storage.vixbetayret, 
sir, vixbeta, 3, '1jan1986'd, '31dec2020'd, 1, alpha,
factordata=ffmommonthly, factordate=monthend, layout=h,
factorlist=mktrf smb umd hml, nf=4);



*, presortlevel=double, prevar2=bivolratio；
*, presortlevel=double, prevar2=me;

%portrettable(vixbeta, vixsub3, storage.vixoutres, ng=5, keepportret=1, portretname=vixportm, 
begindate='1Jan1986'd,enddate='31Dec2000'd, datafilter=filterprc>5 and exchcd^=3,  
betalist=vixbeta ,longterm=6, charnw=1);



proc reg data=storage.vixsub3 noprint outest=tmp; 
by rankdate;
model bivolratio=oto;
run;

proc means data=tmp; var oto;run;



