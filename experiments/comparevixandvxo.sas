proc sql; 
create table tmp
as select distinct date, vix, vxo 
from cboe.cboe;
quit;



proc sql;
create table vixfactor
as select a.date, a.mktrf, a.rf, (a.mktrf+a.rf)**2 as mktsqr, b.vix, b.vxo
from ff.factors_daily(where=("1jan1986"d<=date<="31dec2022"d)) a left join (select distinct date, vix, vxo from cboe.cboe) b 
on a.date=b.date
order by a.date;
quit;

data vixfactor(rename=(lagdate=date)); set vixfactor; 
lagdate=lag(date); dvix=vix-lag(vix); dvxo=vxo-lag(vxo); 
if date<"22sep2003"d and dvxo^=. then dvix=dvxo;
if date>="22sep2003"d and dvix=. then dvix=dvxo;
lagvix=lag(vix); lagvxo=lag(vxo); 
if date<"22sep2003"d and lagvxo^=. then lagvix=lagvxo; 
if date<"22sep2003"d and vxo^=. then vix=vxo;
futdate=date; drop date; run;


proc sql;
create table vxofactor
as select a.date, a.mktrf, a.rf, (a.mktrf+a.rf)**2 as mktsqr, b.vix, b.vxo
from ff.factors_daily(where=("1jan1986"d<=date<="31dec2022"d)) a left join (select distinct date, vix, vxo from cboe.cboe) b 
on a.date=b.date
order by a.date;
quit;

data vxofactor(rename=(lagdate=date)); set vxofactor; 
lagdate=lag(date); dvix=vix-lag(vix); dvxo=vxo-lag(vxo); 
if date<"7jan2021"d and dvxo^=. then dvix=dvxo;
if date>="7jan2021"d and dvix=. then dvix=dvxo;
lagvix=lag(vix); lagvxo=lag(vxo); 
if date<"7jan2021"d and lagvxo^=. then lagvix=lagvxo; 
if date<"7jan2021"d and vxo^=. then vix=vxo;
futdate=date; drop date; run;

data tmp; set vixfactor; where '1jan2001'd<=futdate<='31dec2022'd and not missing(dvix); run;

      %let repfilter=shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3); 
      %let repdsffilter=shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3);      
      %let g_suffix=full;
  

      %postform_portbeta(Day,vixholdbeta,keepport=1,betadata=vixbetaallstk, portname=vixportallstkd,START=31dec2000,
      END=31dec2022, filters=&repfilter, dsffilters=&repdsffilter);
      %portrettable(vixbeta, vixbetaallstk, storage.vixout, ng=5, keepportret=1, portretname=vixportallstkm, 
      begindate="31dec2000"d,enddate="30Nov2022"d, nw=13, datafilter=&repfilter,  
      betalist=beme logme, longterm=6, charnw=13,charvw=0, charwtvar=meone, shortversion=0, 
      vintage=2022,fvbsuffix=full,nwkernel=qs,msfretname=msfret);

      
      %postform_portbeta(Day,vixholdbeta,keepport=1,betadata=vixbetavxo, portname=vixportvxod,START=31dec2000,
      END=31dec2022, filters=&repfilter, dsffilters=&repdsffilter);    
      %portrettable(vixbeta, vixbetavxo, storage.vixout, ng=5, keepportret=1, portretname=vixportvxom, 
      begindate="31dec2000"d,enddate="30Nov2022"d, nw=13, datafilter=&repfilter,  
      betalist=beme logme, longterm=6, charnw=13,charvw=0, charwtvar=meone, shortversion=0, 
      vintage=2022,fvbsuffix=full,nwkernel=qs,msfretname=msfret);
      
   
      
      proc sql;
      create table tmp 
      as select a.date format yymmdd10., a.ret, b.ret as retvxo, abs(a.ret-b.ret) as diff
      from storage.vixportvxod(where=(port="port5_1")) a left join storage.vixportallstkd(where=(port="port5_1")) b 
      on a.date=b.date
      order by diff;
      quit;
      
      proc means data=tmp; var ret retvxo; run;
      
      
       proc sql;
      create table tmp2 
      as select a.retdate format yymmdd10., a.ret, b.ret as retvxo, abs(a.ret-b.ret) as diff
      from storage.vixportvxom1(where=(port="port5_1")) a left join storage.vixportallstkm1(where=(port="port5_1")) b 
      on a.retdate=b.retdate
      order by diff;
      quit;
      
      proc means data=tmp2; var ret retvxo; run;
      
      %fvix(calbeta=1,endyear=2022,vintage=2022, fname=fvixvix, portnamedaily=vixportallstkd, portnamemonthly=vixportallstkm1);
      %fvix(calbeta=1,endyear=2022,vintage=2022, fname=fvixvix, portnamedaily=vixportvxod, portnamemonthly=vixportvxom1);
    
    proc sort data=storage.fvixvixretmonthly; by mimicret; run;