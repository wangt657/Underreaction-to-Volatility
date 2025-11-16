
%include '/home/ou/wangt657/Daynightreturn/Macros/winsor.sas';

data vixbeta2; 
set storage.vixbeta2(where=(exchcd^=3 and 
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

format rankdate yymmdd10.;
run;

%winsor(vixbeta2, vixbeta2win, rankdate, vixbeta logopt logoptall lognetito opttoy2 logat logto beta 
dioryear dsiryear netito2 logni logdsir logdior ivol mom beme acc inv gp ret1m 
, winsor, 1 99);


data vixbeta2win;
set vixbeta2win;
optcrs=logopt*vixbeta;
netcrs=lognetito*vixbeta;
betacrs=beta*vixbeta;
atcrs=logat*vixbeta;
sircrs=dsiryear*vixbeta;
mecrs=log(meone)*vixbeta;
logme=log(meone);
tocrs=logto*vixbeta;
run;

%include '/home/ou/wangt657/mymacros/crsreg.sas';


%crsreg(vixbeta2win, ret, rankdate, vixbeta lognetito netcrs atcrs betacrs logat beta beme mom logme ,
irrationcrsniew, 4, 1 2 3 0, meone,  exchcd^=3 and filterprc>5  , 3, 
enddate='1dec2022'd, begindate='1jan1986'd, nedf=292, showstar=0, digit=4, weighted=0, weightvar=meone);


%crsreg(vixbeta2win, ret, rankdate, vixbeta logopt optcrs atcrs betacrs logat beta beme mom logme,
irrationcrsoptew, 4, 1 2 3 0, meone,  exchcd^=3 and filterprc>5  , 3, 
enddate='1dec2022'd, begindate='1dec1996'd, nedf=292, showstar=0, digit=4, weighted=0, weightvar=meone);


%crsreg(vixbeta2win, ret, rankdate, vixbeta lognetito netcrs logopt optcrs atcrs betacrs logat beta beme mom logme,
irrationcrsbothew, 4, 1 2 3 0, meone,  exchcd^=3 and filterprc>5  , 3, 
enddate='1dec2022'd, begindate='1dec1996'd, nedf=292, showstar=0, digit=4, weighted=0, weightvar=meone);



%crsreg(vixbeta2win, ret, rankdate, vixbeta lognetito netcrs atcrs betacrs logat beta beme mom logme ,
irrationcrsnivw, 4, 1 2 3 0, meone,  exchcd^=3 and filterprc>5  , 3, 
enddate='1dec2022'd, begindate='1jan1986'd, nedf=292, showstar=0, digit=4, weighted=1, weightvar=meone);


%crsreg(vixbeta2win, ret, rankdate, vixbeta logopt optcrs atcrs betacrs logat beta beme mom logme,
irrationcrsoptvw, 4, 1 2 3 0, meone,  exchcd^=3 and filterprc>5  , 3, 
enddate='1dec2022'd, begindate='1dec1996'd, nedf=292, showstar=0, digit=4, weighted=1, weightvar=meone);


%crsreg(vixbeta2win, ret, rankdate, vixbeta lognetito netcrs logopt optcrs atcrs betacrs logat beta beme mom logme,
irrationcrsbothvw, 4, 1 2 3 0, meone,  exchcd^=3 and filterprc>5  , 3, 
enddate='1dec2022'd, begindate='1dec1996'd, nedf=292, showstar=0, digit=4, weighted=1, weightvar=meone);


