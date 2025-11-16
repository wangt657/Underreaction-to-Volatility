libname storage '/scratch/ou/wangtong';

%include '/home/ou/wangt657/mymacros/crspmerge_correct.sas';
%crspmerge_correct(s=d,start=1jan1992,end=31Dec2021,sfvars=permno date  prc vol,
sevars=exchcd shrcd shrout ncusip);

data crsp_d; set crsp_d; me=abs(prc*shrout); run;


data storage.lambdasall;
set storage.lambdas storage.lambdas2;
date=mdy(int(mod(ymd,10000)/100), mod(mod(ymd,10000),100), int(ymd/10000));
format date yymmdd10.;
run;

proc sql;
create table storage.lambdasall(drop=symbol sym_root ymd sym_suffix where=(not missing(permno)))
as select distinct a.*, b.permno, b.me, b.shrcd, b.exchcd, b.vol/b.shrout as to
from storage.lambdasall a left join crsp_d(keep=date ncusip permno me shrcd exchcd vol shrout) b 
on a.date=b.date
and a.cusip8=b.ncusip;
quit;

data dates; set crsp.dsi; 
where date>'1jan1993'd;
lagdate=lag(date);
keep date lagdate;run;

proc sql;
create table storage.lambdasall
as select a.*, c.me as lagme
from storage.lambdasall a left join dates b 
on a.date=b.date
left join crsp_d c 
on a.permno=c.permno
and b.lagdate=c.date;
quit;


  
%include '/home/ou/wangt657/Daynightreturn/Macros/winsor.sas';

%winsor(storage.lambdasall, storage.lambdasall, date, lagme
, winsor, .5 99.5);


proc sort data=storage.lambdasall; by date; run;
proc means data=storage.lambdasall noprint; by date; var lambda_int lambda_noint to; 
output out=lambdadailyew mean=lambda_int lambda_noint to; run;
proc means data=storage.lambdasall(where=( not missing(lagme))) noprint; by date; var lambda_int lambda_noint to; weight lagme; 
output out=lambdadailyvw mean=lambda_int lambda_noint to; run;
*lambda_int_nobs>=50 and;

proc sql;
create table vixfactor
as select *, intnx('qtr',futdate,0,'E') as rankdate
from storage.vixfactorday1;
quit;

proc reg data=vixfactor noprint;
by rankdate;
model dvix=mktrf;
output out=vixres
r=dvixres;
run;

proc sql;
create table lambdadailyew 
as select a.*, sign(b.dvixres) as vixsign
from lambdadailyew a left join vixres b 
on a.date=b.date;
quit;

proc sql;
create table lambdadailyvw 
as select a.*, sign(b.dvixres) as vixsign
from lambdadailyvw a left join vixres b 
on a.date=b.date;
quit;

proc sort data=lambdadailyew; by vixsign; run;
proc sort data=lambdadailyvw; by vixsign; run;

proc means data=lambdadailyew; by vixsign; var lambda_int lambda_noint to; run;
proc means data=lambdadailyvw; by vixsign; var lambda_int lambda_noint to; run;






data vixbeta_qtr; 
set storage.vixbeta_qtr2(where=(exchcd^=3 and filterprc>5  
and not missing(meone) and not missing(beme) and not missing(mom)));
me=meone;
run;

proc sort data=vixbeta_qtr; by rankdate; run;
proc rank data=vixbeta_qtr groups=3 out=vixbeta_qtr;
by rankdate;
var abnio;
ranks itor;
run;



%include '/home/ou/wangt657/Daynightreturn/Macros/winsor.sas';

%winsor(vixbeta_qtr, vixbeta_qtr2, rankdate, stobeta vixbeta vixbetapos vixbetaneg
, winsor, .5 99.5);

proc sort data=vixbeta_qtr2; by itor; run;
proc means data=vixbeta_qtr2; by itor; var stobeta vixbeta vixbetapos vixbetaneg; run; 
