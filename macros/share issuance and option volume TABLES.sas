%macro irrationalitytables(myfilter);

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

data ffmommonthly; set ffmommonthly; format monthend yymmdd10.; run;


%include "&workpath/macros/portfolio_indepsorts.sas";

data vixbeta2posrd;
set storage.vixbeta2;
where not missing(rd) and rd>0;
run;

proc sort data=vixbeta2posrd; by rankdate ;run;
proc rank data=vixbeta2posrd groups=2 out=vixbeta2posrd;
by rankdate; 
var rd;
ranks rdrank;
run;

data vixbeta2posrd;
set vixbeta2posrd;
rdrank=rdrank+1;
run;

data vixbeta2nord;
set storage.vixbeta2;
where missing(rd) or (not missing(rd) and rd=0);
rdrank=0;
run;

/*
data vixbeta2nord;
set storage.vixbeta2;
where not(not missing(rd) and rd>0);
rdrank=0;
run;
*/

data storage.vixbeta3;
set vixbeta2nord
vixbeta2posrd;
run;

/*
proc sort data=storage.vixbeta3; by rankdate; run;
proc means data=storage.vixbeta3(where=(rdrank=0 and filterprc>5 and meone>me_p20)) noprint; by rankdate; var rd; output out=tmp1 mean=rd0; run;
proc means data=storage.vixbeta3(where=(rdrank>0 and filterprc>5 and meone>me_p20)) noprint; by rankdate; var rd; output out=tmp2 mean=rd1; run;
 
data tmp3;
merge tmp1 tmp2(rename=(_freq_=freq2));
by rankdate;
format rankdate yymmdd10.;
run;
*/

data vixbeta2; 
set storage.vixbeta3(where=( 
filterprc>5 and not missing(meone) and not missing(beta)));
ret=holdret;
me=meone;
if niyear>0 then netito=max(min(niyear, niyear-itoyear),0);
else netito=min(max(niyear, niyear-itoyear),0);
netito2=niyear-itoyear;
if itoyear=. then itoyear2=0; else itoyear2=itoyear;
if missing(rd) then rd2=0; else rd2=rd;
format rankdate yymmdd10.;
run;


proc sql;
create table vixbeta2
as select distinct a.*, b.npatentnorm
from vixbeta2 a left join storage.vixdatard b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;


data vixbeta2;
set  vixbeta2;
if missing(npatentnorm) then npatentnorm=0;
run;
data vixbeta2; set vixbeta2; where &myfilter; run;


%portfolio_indepsorts(vixbeta2, ret, 100, 5, rankdate, storage.dsvixportbeta, 
beta, vixbeta, 3, '1jan1986'd, '31dec2022'd, 1, alpha,
factordata=ffmommonthly, factordate=monthend, layout=h,
factorlist=mktrf smb umd hml, nf=4, presortlevel=single, prevar2=beta, nmin=10);


%portfolio_indepsorts(vixbeta2, ret, 100, 5, rankdate, storage.dsvixportbetaew, 
beta, vixbeta, 3, '1jan1986'd, '31dec2022'd, 0, alpha,
factordata=ffmommonthly, factordate=monthend, layout=h,
factorlist=mktrf smb umd hml, nf=4, presortlevel=single, prevar2=meone, nmin=10);


%portfolio_indepsorts(vixbeta2, ret, 100, 5, rankdate, storage.dsvixportbetads, 
beta, vixbeta, 3, '1jan1986'd, '31dec2022'd, 1, alpha,
factordata=ffmommonthly, factordate=monthend, layout=h,
factorlist=mktrf smb umd hml, nf=4, presortlevel=double, prevar2=meone, nmin=10);


%portfolio_indepsorts(vixbeta2, ret, 100, 5, rankdate, storage.dsvixportat, 
at, vixbeta, 3, '1jan1986'd, '31dec2022'd, 1, alpha,
factordata=ffmommonthly, factordate=monthend, layout=h,
factorlist=mktrf smb umd hml, nf=4, presortlevel=single, prevar2=beta, nmin=10);


%portfolio_indepsorts(vixbeta2, ret, 100, 5, rankdate, storage.dsvixportme, 
meone, vixbeta, 3, '1jan1986'd, '31dec2022'd, 1, alpha,
factordata=ffmommonthly, factordate=monthend, layout=h,
factorlist=mktrf smb umd hml, nf=4, presortlevel=single, prevar2=beta, nmin=10);


%portfolio_indepsorts(vixbeta2, ret, 100, 5, rankdate, storage.dsvixportage, 
age, vixbeta, 3, '1jan1986'd, '31dec2022'd, 1, alpha,
factordata=ffmommonthly, factordate=monthend, layout=h,
factorlist=mktrf smb umd hml, nf=4, presortlevel=single, prevar2=beta, nmin=10);


%portfolio_indepsorts(vixbeta2, ret, 100, 5, rankdate, storage.dsvixportbm, 
beme, vixbeta, 3, '1jan1986'd, '31dec2022'd, 1, alpha,
factordata=ffmommonthly, factordate=monthend, layout=h,
factorlist=mktrf smb umd hml, nf=4, presortlevel=single, prevar2=beta, nmin=10);

/*
data vixbeta3; set vixbeta2;  if missing(rd) then rd=0; run;

%portfolio_indepsorts(vixbeta3, ret, 100, 5, rankdate, storage.dsvixportrd, 
rd, vixbeta, 3, '1jan1986'd, '31dec2022'd, 1, alpha,
factordata=ffmommonthly, factordate=monthend, layout=h,
factorlist=mktrf smb umd hml, nf=4, presortlevel=double, prevar2=illiq, nmin=10,specialgroup=1,specialfilter=rd<=0);
*/

%portfolio_indepsorts(vixbeta2, ret, 100, 5, rankdate, storage.dsvixportto, 
to12m, vixbeta, 3, '1jan1986'd, '31dec2022'd, 1, alpha,
factordata=ffmommonthly, factordate=monthend, layout=h,
factorlist=mktrf smb umd hml, nf=4, presortlevel=double, prevar2=meone, nmin=10, npre2=5, specialgrouppre=0, specialfilter=rd<=0);


%portfolio_indepsorts(vixbeta2, ret, 100, 5, rankdate, storage.dsvixportnetito, 
netito2, vixbeta, 3, '1jan1986'd, '31dec2022'd, 1, alpha,
factordata=ffmommonthly, factordate=monthend, layout=h,
factorlist=mktrf smb umd hml, nf=4, presortlevel=double, prevar2=meone, nmin=10, npre2=3, specialgrouppre=0, specialfilter=rd<=0);


%portfolio_indepsorts(vixbeta2, ret, 100, 5, rankdate, storage.dsvixportior, 
dioryear, vixbeta, 3, '1jan1986'd, '31dec2022'd, 1, alpha,
factordata=ffmommonthly, factordate=monthend, layout=h,
factorlist=mktrf smb umd hml, nf=4, presortlevel=single, prevar2=at, nmin=10, npre2=5, specialgrouppre=0, specialfilter=rd<=0);


%portfolio_indepsorts(vixbeta2, ret, 100, 5, rankdate, storage.dsvixportni, 
niyear, vixbeta, 3, '1jan1986'd, '31dec2022'd, 1, alpha,
factordata=ffmommonthly, factordate=monthend, layout=h,
factorlist=mktrf smb umd hml, nf=4, presortlevel=double, prevar2=meone, nmin=10, npre2=5, specialgrouppre=0, specialfilter=rd<=0);


%portfolio_indepsorts(vixbeta2, ret, 100, 5, rankdate, storage.dsvixportopt1, 
opttoy2, vixbeta, 3, '1dec1996'd, '31dec2022'd, 1, alpha,
factordata=ffmommonthly, factordate=monthend, layout=h,
factorlist=mktrf smb umd hml, nf=4, presortlevel=double, prevar2=meone, nmin=10, npre2=5, specialgrouppre=0, specialfilter=rd<=0);


%portfolio_indepsorts(vixbeta2, ret, 100, 5, rankdate, storage.dsvixportopt2, 
opttoyall2, vixbeta, 3, '1dec1996'd, '31dec2022'd, 1, alpha,
factordata=ffmommonthly, factordate=monthend, layout=h,
factorlist=mktrf smb umd hml, nf=4, presortlevel=single, prevar2=rd, nmin=10, npre2=3, specialgrouppre=0, specialfilter=rd<=0);


%include '/home/ou/wangt657/Daynightreturn/Macros/winsor.sas';

proc sort data=vixbeta2; by rankdate; run;

data vixbeta2;
set vixbeta2; 
logopt=log(.1+opttoy2/10);
logoptall=log(.1+opttoyall2/10);
lognetito=log(1+netito2);
logat=log(at);
logto=log(to12m/1000);
logni=log(1+niyear);
logdsir=log(1+dsiryear/1000);
logdior=log(1+dioryear);
netito3=(1+netito2)/2;
logior=log(1+dioryear);

format rankdate yymmdd10.;
run;





%winsor(vixbeta2, vixbeta2win, rankdate, vixbeta logopt logoptall lognetito opttoy2 logat logto beta 
dioryear  dsiryear netito2 logni logdsir logdior  mom beme acc inv gp ret1m logior rd meone
, winsor, 1 99);

data vixbeta2win;
set vixbeta2win;
logme=log(meone);
logme2=logme**2;
logat2=logat**2;
run;

data vixbeta2win;
set vixbeta2win;
where logme>0;
run;

proc reg data=vixbeta2win noprint; 
by rankdate;
model logoptall=logme logme2; 
output out=resito
         r=resid;
run;

proc means data=resito noprint; var logme logme2; output out=tmp(rename=(logme=mecoef logme2=mesqcoef)); run;


data resito;
set resito;
if _n_=1 then set tmp(keep=mecoef mesqcoef);
resid=logoptall-logme*mecoef-logme2*mesqcoef;
run;


%portfolio_indepsorts(resito, ret, 100, 5, rankdate, storage.dsvixportoptres, 
resid, vixbeta, 3, '1dec1996'd, '31dec2022'd, 1, alpha,
factordata=ffmommonthly, factordate=monthend, layout=h,
factorlist=mktrf smb umd hml, nf=4, presortlevel=single, prevar2=beta, nmin=10);


proc reg data=vixbeta2win noprint; 
by rankdate;
model logni=logme  logme2; 
output out=resito
         r=resid;
run;

proc means data=resito noprint; var logme logme2; output out=tmp(rename=(logme=mecoef logme2=mesqcoef)); run;

data resito;
set resito;
if _n_=1 then set tmp(keep=mecoef mesqcoef);
resid=logni-logme*mecoef-logme2*mesqcoef;
run;

%portfolio_indepsorts(resito, ret, 100, 5, rankdate, storage.dsvixportnires, 
resid, vixbeta, 3, '1jan1986'd, '31dec2022'd, 1, alpha,
factordata=ffmommonthly, factordate=monthend, layout=h,
factorlist=mktrf smb umd hml, nf=4, presortlevel=single, prevar2=beta, nmin=10);


proc reg data=vixbeta2win noprint; 
by rankdate;
model lognetito=logat logat2 rd; 
output out=resito
         r=resid;
run;

proc means data=resito noprint; var logat logat2 rd; output out=tmp(rename=(logat=atcoef logat2=atsqcoef rd=rdcoef)); run;

data resito;
set resito;
if _n_=1 then set tmp(keep=atcoef atsqcoef  rdcoef);
resid=lognetito-logat*atcoef-logat2*atsqcoef-rd*rdcoef;
run;

%portfolio_indepsorts(resito, ret, 100, 5, rankdate, storage.dsvixportnetitores, 
resid, vixbeta, 3, '1jan1986'd, '31dec2022'd, 1, alpha,
factordata=ffmommonthly, factordate=monthend, layout=h,
factorlist=mktrf smb umd hml, nf=4, presortlevel=single, prevar2=beta, nmin=10);



proc reg data=vixbeta2win noprint; 
by rankdate;
model logior=logat  logat2 rd; 
output out=resito
         r=resid;
run;

proc means data=resito noprint; var logat logat2 rd; output out=tmp(rename=(logat=atcoef logat2=atsqcoef rd=rdcoef)); run;

data resito;
set resito;
if _n_=1 then set tmp(keep=atcoef atsqcoef rdcoef);
resid=logior-logat*atcoef-logat2*atsqcoef-rd*rdcoef;
run;

%portfolio_indepsorts(resito, ret, 100, 5, rankdate, storage.dsvixportiorres, 
resid, vixbeta, 3, '1jan1986'd, '31dec2022'd, 1, alpha,
factordata=ffmommonthly, factordate=monthend, layout=h,
factorlist=mktrf smb umd hml, nf=4, presortlevel=single, prevar2=beta, nmin=10);


proc reg data=vixbeta2win noprint; 
by rankdate;
model logto=logme logme2; 
output out=resito
         r=resid;
run;


proc means data=resito noprint; var logme logme2; output out=tmp(rename=(logme=mecoef logme2=mesqcoef )); run;

data resito;
set resito;
if _n_=1 then set tmp(keep=mecoef mesqcoef );
resid=logto-logme*mecoef-logme2*mesqcoef;
run;


%portfolio_indepsorts(resito, ret, 100, 5, rankdate, storage.dsvixporttores, 
resid, vixbeta, 3, '1jan1986'd, '31dec2022'd, 1, alpha,
factordata=ffmommonthly, factordate=monthend, layout=h,
factorlist=mktrf smb umd hml, nf=4, presortlevel=single, prevar2=beta, nmin=10);



data vixbeta2; 
set storage.vixbeta2(where=(exchcd=3 and 
filterprc>5 and not missing(meone) and not missing(beta)));
ret=holdret;
me=meone;
if niyear>0 then netito=max(min(niyear, niyear-itoyear),0);
else netito=min(max(niyear, niyear-itoyear),0);
netito2=niyear-itoyear;
if itoyear=. then itoyear2=0; else itoyear2=itoyear;
if missing(rd) then rd2=0; else rd2=rd;
format rankdate yymmdd10.;
run;


%portfolio_indepsorts(vixbeta2, ret, 100, 5, rankdate, dsvixportnasq, 
meone, vixbeta, 3, '1jan1986'd, '31dec2022'd, 1, alpha,
factordata=ffmommonthly, factordate=monthend, layout=h,
factorlist=mktrf smb umd hml, nf=4, presortlevel=single, prevar2=beta, nmin=10);


%mend;