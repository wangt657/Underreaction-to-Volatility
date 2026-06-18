data storage.vixbeta_components; set 
storage.vixbeta_components; 
vixbeta=dbv;
mktbeta=mktrf;
run;

%portrettable(bvbetapos, vixbeta_components, storage.vixout, ng=5, keepportret=1, portretname=bvposportm, 
   begindate="1jan2001"d,enddate="30Nov2023"d, nw=13, datafilter=shrcd in (10 11) and  compme>me20 and filterprc>1,  
   betalist=beme logme, longterm=6, charnw=13,charvw=0, charwtvar=meone, shortversion=0, 
   vintage=2022,fvbsuffix=full,nwkernel=qs,msfretname=msfret,formfvixbeta=0,doublesort=1,nds=5,dsvar=bvbetaneg);

%portrettable(bvbetaneg, vixbeta_components, storage.vixout, ng=5, keepportret=1, portretname=bvnegportm, 
   begindate="1jan2001"d,enddate="30Nov2023"d, nw=13, datafilter=shrcd in (10 11) and  compme>me20 and filterprc>1,  
   betalist=beme logme, longterm=6, charnw=13,charvw=0, charwtvar=meone, shortversion=0, 
   vintage=2022,fvbsuffix=full,nwkernel=qs,msfretname=msfret,formfvixbeta=0,doublesort=1,nds=5,dsvar=bvbetapos);


%portrettable(prembetapos, vixbeta_components, storage.vixout, ng=5, keepportret=1, portretname=premposportm, 
   begindate="1jan2001"d,enddate="30Nov2023"d, nw=13, datafilter=shrcd in (10 11) and  compme>me20 and filterprc>1,  
   betalist=beme logme, longterm=6, charnw=13,charvw=0, charwtvar=meone, shortversion=0, 
   vintage=2022,fvbsuffix=full,nwkernel=qs,msfretname=msfret,formfvixbeta=0,doublesort=1,nds=5,dsvar=prembetaneg);

%portrettable(prembetaneg, vixbeta_components, storage.vixout, ng=5, keepportret=1, portretname=premnegportm, 
   begindate="1jan2001"d,enddate="30Nov2023"d, nw=13, datafilter=shrcd in (10 11) and  compme>me20 and filterprc>1,  
   betalist=beme logme, longterm=6, charnw=13,charvw=0, charwtvar=meone, shortversion=0, 
   vintage=2022,fvbsuffix=full,nwkernel=qs,msfretname=msfret,formfvixbeta=0,doublesort=1,nds=5,dsvar=prembetapos);


%portrettable(jumpbetapos, vixbeta_components, storage.vixout, ng=5, keepportret=1, portretname=jumpposportm, 
   begindate="1jan2001"d,enddate="30Nov2023"d, nw=13, datafilter=shrcd in (10 11) and  compme>me20 and filterprc>1,  
   betalist=beme logme, longterm=6, charnw=13,charvw=0, charwtvar=meone, shortversion=0, 
   vintage=2022,fvbsuffix=full,nwkernel=qs,msfretname=msfret,formfvixbeta=0,doublesort=1,nds=5,dsvar=jumpbetaneg);


%portrettable(jumpbetaneg, vixbeta_components, storage.vixout, ng=5, keepportret=1, portretname=jumpnegportm, 
   begindate="1jan2001"d,enddate="30Nov2023"d, nw=13, datafilter=shrcd in (10 11) and  compme>me20 and filterprc>1,  
   betalist=beme logme, longterm=6, charnw=13,charvw=0, charwtvar=meone, shortversion=0, 
   vintage=2022,fvbsuffix=full,nwkernel=qs,msfretname=msfret,formfvixbeta=0,doublesort=1,nds=5,dsvar=jumpbetapos);


%portrettable(jump2betapos, vixbeta_components, storage.vixout, ng=5, keepportret=1, portretname=jump2posportm, 
   begindate="1jan2001"d,enddate="30Nov2023"d, nw=13, datafilter=shrcd in (10 11) and  compme>me20 and filterprc>1,  
   betalist=beme logme, longterm=6, charnw=13,charvw=0, charwtvar=meone, shortversion=0, 
   vintage=2022,fvbsuffix=full,nwkernel=qs,msfretname=msfret,formfvixbeta=0,doublesort=1,nds=5,dsvar=jump2betaneg);


%portrettable(jump2betaneg, vixbeta_components, storage.vixout, ng=5, keepportret=1, portretname=jump2negportm, 
   begindate="1jan2001"d,enddate="30Nov2023"d, nw=13, datafilter=shrcd in (10 11) and  compme>me20 and filterprc>1,  
   betalist=beme logme, longterm=6, charnw=13,charvw=0, charwtvar=meone, shortversion=0, 
   vintage=2022,fvbsuffix=full,nwkernel=qs,msfretname=msfret,formfvixbeta=0,doublesort=1,nds=5,dsvar=jump2betapos);



proc corr data=storage.vixcomponents; var dbv djump djump2 dprem; run;

data vixcomponents; set storage.vixcomponents; monthend=intnx('month',date,0,'E'); prem=vix-rv_ann; run;

proc sql;
create table vixcomponents
as select *
from vixcomponents 
group by monthend
having date^=max(date);
quit;

proc sort data=vixcomponents; by monthend descending date; run;
proc sort data=vixcomponents nodupkey; by monthend; run;
proc means data=vixcomponents; var jump_hat; run;

data vixcomponents; set vixcomponents; 
lagdate=lag(date);
dbvm=bv_hat-lag(bv_hat); 
lagbvm=lag(bv_hat);
dpremm=prem-lag(prem);
lagpremm=lag(prem); 
djumpm=jump_hat-lag(jump_hat);
lagjumpm=lag(jump_hat); 
djump2m=jump_hat2-lag(jump_hat2);
lagjump2m=lag(jump_hat2); 
dvix=vix-lag(vix);
if dbvm>0 then dbvmpos=dbvm; else dbvmpos=0;
if dpremm>0 then dpremmpos=dpremm; else dpremmpos=0; 
if djumpm>0 then djumpmpos=djumpm; else djumpmpos=0;
if djump2m>0 then djump2mpos=djump2m; else djump2mpos=0;
if dvix>0 then dvixpos=dvix; else dvixpos=0;
djump_hat=jump_hat-.0004;  
if jump_hat>.0004 then djump_hatpos=djump_hat; else djump_hatpos=0;
run;

/*
proc corr data=vixcomponents; var dbvm djumpm djump2m dpremm dvix; run;

proc sgplot data=vixcomponents(where=(jump_hat>=0)); 
series x=date y=prem;
run;

proc sort data=vixcomponents; by monthend; run;
data vixcomponents; set vixcomponents; lagdbvm=lag(dbvm); lagdpremm=lag(dpremm); lagdjumpm=lag(djump2m); run;
proc model data=vixcomponents(where=(monthend>'1jan2001'd));
   instruments  lagdbvm lagdpremm lagdjumpm;
   mktret=b0+b1*lagdbvm+b2*lagdpremm+b3*lagdjumpm;
   fit mktret/ gmm kernel=qs vardef=n;
   ods output ParameterEstimates=estimates  ResidSummary=fitout;
run;
*/

proc sql;create table vixcomponents
as select distinct a.*, exp(sum(log(1+b.mktrf)))-1 as mktret
from vixcomponents a left join ff.factors_daily(keep=date mktrf where=(date>'1jan1986'd)) b 
on a.lagdate<b.date<=a.date
group by a.date;
quit;

proc sql;
create table jumpposportmds1
as select a.*, b.djumpm, b.dpremm, b.dpremmpos, b.djumpmpos, b.djump2m, 
b.djump2mpos, b.mktret, b.lagjumpm, b.jump_hat, b.lagjump2m, b.djump_hat, b.djump_hatpos, b.dvix, b.dvixpos,
b.dbvm, b.dbvmpos, b.prem
from storage.jumpposportmds1 a left join vixcomponents b 
on a.rankdate=b.monthend;
quit;

proc sql;
create table jumpposportmds1
as select a.*, b.exret as exretneg
from jumpposportmds1 a left join storage.jumpnegportmds1 b 
on a.rankdate=b.rankdate
and a.port=b.port;
quit;

proc sort data=jumpposportmds1; by port retdate; run;
proc model data=jumpposportmds1(where=(retdate>'1jan2001'd));
   by port;
   instruments  exretneg djumpm djumpmpos  mktret ;
   exret=b0+b1*exretneg+b3*djumpm+b4*djumpmpos+b5*mktret;
   fit exret/ gmm kernel=qs vardef=n;
   ods output ParameterEstimates=estimates  ResidSummary=fitout;
run;

proc model data=jumpposportmds1(where=(retdate>'1jan2001'd));
   by port;
   instruments djump2m mktret ;
   exret=b0+b1*djump2m+b3*mktret;
   fit exret/ gmm kernel=qs vardef=n;
   ods output ParameterEstimates=estimates  ResidSummary=fitout;
run;


proc sql;
create table jumpnegportmds1
as select a.*, b.djumpm, b.dpremm, b.dpremmpos, b.djumpmpos, b.djump2m, 
b.djump2mpos, b.mktret, b.lagjumpm, b.jump_hat, b.lagjump2m, b.djump_hat, b.djump_hatpos, b.dvix, b.dvixpos,
b.dbvm, b.dbvmpos, b.prem
from storage.jumpnegportmds1 a left join vixcomponents b 
on a.rankdate=b.monthend;
quit;

proc sql;
create table jumpnegportmds1
as select a.*, b.exret as exretpos
from jumpnegportmds1 a left join jumpposportmds1 b 
on a.rankdate=b.rankdate
and a.port=b.port;
quit;

proc sort data=jumpnegportmds1; by port retdate; run;
proc model data=jumpnegportmds1(where=(retdate>'1jan2001'd));
   by port;
   instruments  exretpos djumpm djumpmpos  mktret prem;
   exret=b0+b1*exretpos+b3*djumpm+b4*djumpmpos+b5*mktret+b6*prem;
   fit exret/ gmm kernel=qs vardef=n;
   ods output ParameterEstimates=estimates  ResidSummary=fitout;
run;
proc model data=jumpnegportmds1(where=(retdate>'1jan2001'd));
   by port;
   instruments  exretpos;
   exret=b0+b1*exretpos;
   fit exret/ gmm kernel=qs vardef=n;
   ods output ParameterEstimates=estimates  ResidSummary=fitout;
run;




proc sql;
create table premposportmds1
as select a.*, b.djumpm, b.dpremm, b.dpremmpos, b.djumpmpos, b.djump2m, 
b.djump2mpos, b.mktret, b.lagjumpm, b.jump_hat, b.lagjump2m, b.djump_hat, b.djump_hatpos, b.dvix, b.dvixpos,
b.dbvm, b.dbvmpos
from storage.premposportmds1 a left join vixcomponents b 
on a.rankdate=b.monthend;
quit;


proc sort data=premposportmds1; by port retdate; run;
proc model data=premposportmds1(where=(retdate>'1jan2001'd));
  by port;
   instruments  dvix dvixpos mktret ;
   exret=b0+b1*dvix+b2*dvixpos+b5*mktret;
   fit exret/ gmm kernel=qs vardef=n;
   ods output ParameterEstimates=estimates  ResidSummary=fitout;
run;
proc model data=premposportmds1(where=(retdate>'1jan2001'd));
   by port;
   instruments dpremm dpremmpos mktret ;
   exret=b0+b1*dpremm+b2*dpremmpos+b3*mktret;
   fit exret/ gmm kernel=qs vardef=n;
   ods output ParameterEstimates=estimates  ResidSummary=fitout;
run;
proc model data=premposportmds1(where=(retdate>'1jan2001'd));
   by port;
   instruments dbvm dbvmpos mktret ;
   exret=b0+b1*dbvm+b2*dbvmpos+b3*mktret;
   fit exret/ gmm kernel=qs vardef=n;
   ods output ParameterEstimates=estimates  ResidSummary=fitout;
run;


proc sql;
create table premnegportmds1
as select a.*, b.djumpm, b.dpremm, b.dpremmpos, b.djumpmpos, b.djump2m, 
b.djump2mpos, b.mktret, b.lagjumpm, b.jump_hat, b.lagjump2m, b.djump_hat, b.djump_hatpos, b.dvix, b.dvixpos,
b.dbvm, b.dbvmpos
from storage.premnegportmds1 a left join vixcomponents b 
on a.rankdate=b.monthend;
quit;

proc sort data=premnegportmds1; by port retdate; run;
proc model data=premnegportmds1(where=(retdate>'1jan2001'd));
   by port;
    instruments  dvix dvixpos mktret ;
   exret=b0+b1*dvix+b2*dvixpos+b5*mktret;
   fit exret/ gmm kernel=qs vardef=n;
   ods output ParameterEstimates=estimates  ResidSummary=fitout;
run;





proc sql;
create table bvposportmds1
as select a.*, b.djumpm, b.dpremm, b.dpremmpos, b.djumpmpos, b.djump2m, 
b.djump2mpos, b.mktret, b.lagjumpm, b.jump_hat, b.lagjump2m, b.djump_hat, b.djump_hatpos, b.dvix, b.dvixpos,
b.dbvm, b.dbvmpos
from storage.bvposportmds1 a left join vixcomponents b 
on a.rankdate=b.monthend;
quit;

proc sort data=bvposportmds1; by port retdate; run;
proc model data=bvposportmds1(where=(retdate>'1jan2001'd));
   by port;
   instruments dvix dvixpos mktret;
   exret=b0+b1*dvix+b2*dvixpos+b3*mktret;
   fit exret/ gmm kernel=qs vardef=n;
   ods output ParameterEstimates=estimates  ResidSummary=fitout;
run;
proc model data=bvposportmds1(where=(retdate>'1jan2001'd));
   by port;
   instruments dbvm dbvmpos mktret lagbvm;
   exret=b0+b1*dbvm+b2*dbvmpos+b3*mktret+b4*lagbvm;
   fit exret/ gmm kernel=qs vardef=n;
   ods output ParameterEstimates=estimates  ResidSummary=fitout;
run;


proc sql;
create table bvnegportmds1
as select a.*, b.djumpm, b.dpremm, b.dpremmpos, b.djumpmpos, b.djump2m, 
b.djump2mpos, b.mktret, b.lagjumpm, b.jump_hat, b.lagjump2m, b.djump_hat, b.djump_hatpos, b.dvix, b.dvixpos,
b.dbvm, b.dbvmpos
from storage.bvnegportmds1 a left join vixcomponents b 
on a.rankdate=b.monthend;
quit;

proc sort data=bvnegportmds1; by port retdate; run;
proc model data=bvnegportmds1(where=(retdate>'1jan2001'd));
   by port;
   instruments dvix dvixpos mktret;
   exret=b0+b1*dvix+b2*dvixpos+b3*mktret;
   fit exret/ gmm kernel=qs vardef=n;
   ods output ParameterEstimates=estimates  ResidSummary=fitout;
run;
proc model data=bvnegportmds1(where=(retdate>'1jan2001'd));
   by port;
   instruments dbvm dbvmpos mktret lagbvm;
   exret=b0+b1*dbvm+b2*dbvmpos+b3*mktret+b4*lagbvm;
   fit exret/ gmm kernel=qs vardef=n;
   ods output ParameterEstimates=estimates  ResidSummary=fitout;
run;
/**************** Contemp Regressions ****************/

data vixcomponents; set storage.vixcomponents; monthend=intnx('month',date,0,'E'); prem=vix-rv_ann; run;

proc sort data=vixcomponents; by monthend descending date; run;
proc sort data=vixcomponents nodupkey; by monthend; run;

data vixcomponents; set vixcomponents; 
lagdate=lag(date);
dbvm=bv_hat-lag(bv_hat); 
lagbvm=lag(bv_hat);
dpremm=prem-lag(prem);
lagpremm=lag(prem); 
djumpm=jump_hat-lag(jump_hat);
lagjumpm=lag(jump_hat); 
djump2m=jump_hat2-lag(jump_hat2);
lagjump2m=lag(jump_hat2); 
if dbvm>0 then dbvmpos=dbvm; else dbvmpos=0;
if dpremm>0 then dpremmpos=dpremm; else dpremmpos=0; 
if djumpm>0 then djumpmpos=djumpm; else djumpmpos=0;
if djump2m>0 then djump2mpos=djump2m; else djump2mpos=0;  
run;

proc sgplot data=vixcomponents(where=(jump_hat>=0)); 
series x=date y=prem;
run;

proc sql;create table vixcomponents
as select distinct a.*, exp(sum(log(1+b.mktrf)))-1 as mktret
from vixcomponents a left join ff.factors_daily(keep=date mktrf where=(date>'1jan1986'd)) b 
on a.lagdate<b.date<=a.date
group by a.date;
quit;

proc sql;
create table jumpposportmds1
as select a.*, b.djumpm, b.djumpmpos, b.djump2m, b.djump2mpos, b.mktret, b.lagjumpm, b.jump_hat, b.lagjump2m
from storage.jump2posportmds1 a left join vixcomponents b 
on a.retdate=b.monthend;
quit;

proc sort data=jumpposportmds1; by port retdate; run;
proc model data=jumpposportmds1(where=(retdate>'1jan2001'd));
   by port;
   instruments djump2m djump2mpos;
   exret=b0+b1*djump2m+b2*djump2mpos;
   fit exret/ gmm kernel=qs vardef=n;
   ods output ParameterEstimates=estimates  ResidSummary=fitout;
run;
proc model data=jumpposportmds1(where=(retdate>'1jan2001'd));
   by port;
   instruments djump2m  djump2mpos mktret ;
   exret=b0+b1*djump2m+b2*djump2mpos+b3*mktret;
   fit exret/ gmm kernel=qs vardef=n;
   ods output ParameterEstimates=estimates  ResidSummary=fitout;
run;



/**************** Mutual Controls ********************/
proc sql;
create table bvposportmds1
as select a.*, b.exret as jumpfactor
from storage.bvposportmds1 a left join storage.jumpposportmds1 b 
on a.rankdate=b.rankdate
and a.port=b.port;
quit;
proc sql;
create table bvposportmds1
as select a.*, b.exret as premfactor
from bvposportmds1 a left join storage.premposportmds1 b 
on a.rankdate=b.rankdate
and a.port=b.port;
quit;
proc sort data=bvposportmds1; by port; run;
proc model data=bvposportmds1(where=(retdate>'1jan2001'd));
   by port;
   instruments mktrf smb hml ;
   exret=b0+b1*mktrf+b2*smb+b3*hml;
   fit exret/ gmm kernel=qs vardef=n;
   ods output ParameterEstimates=estimates  ResidSummary=fitout;
run;
proc model data=bvposportmds1(where=(retdate>'1jan2001'd));
   by port;
   instruments mktrf smb hml jumpfactor premfactor;
   exret=b0+b1*mktrf+b2*smb+b3*hml+b4*jumpfactor+b5*premfactor;
   fit exret/ gmm kernel=qs vardef=n;
   ods output ParameterEstimates=estimates  ResidSummary=fitout;
run;



proc sql;
create table jumpposportmds1
as select a.*, b.exret as bvfactor
from storage.jumpposportmds1 a left join storage.bvposportmds1 b 
on a.rankdate=b.rankdate
and a.port=b.port;
quit;
proc sql;
create table jumpposportmds1
as select a.*, b.exret as premfactor
from jumpposportmds1 a left join storage.premposportmds1 b 
on a.rankdate=b.rankdate
and a.port=b.port;
quit;
proc sort data=jumpposportmds1; by port; run;
proc model data=jumpposportmds1(where=(retdate>'1jan2001'd));
   by port;
   instruments mktrf smb hml ;
   exret=b0+b1*mktrf+b2*smb+b3*hml;
   fit exret/ gmm kernel=qs vardef=n;
   ods output ParameterEstimates=estimates  ResidSummary=fitout;
run;
proc model data=jumpposportmds1(where=(retdate>'1jan2001'd));
   by port;
   instruments mktrf smb hml bvfactor premfactor;
   exret=b0+b1*mktrf+b2*smb+b3*hml+b4*bvfactor+b5*premfactor;
   fit exret/ gmm kernel=qs vardef=n;
   ods output ParameterEstimates=estimates  ResidSummary=fitout;
run;



proc sql;
create table premposportmds1
as select a.*, b.exret as bvfactor
from storage.premposportmds1 a left join storage.bvposportmds1 b 
on a.rankdate=b.rankdate
and a.port=b.port;
quit;
proc sql;
create table premposportmds1
as select a.*, b.exret as jumpfactor
from premposportmds1 a left join storage.jumpposportmds1 b 
on a.rankdate=b.rankdate
and a.port=b.port;
quit;
proc sort data=premposportmds1; by port; run;
proc model data=premposportmds1(where=(retdate>'1jan2001'd));
   by port;
   instruments mktrf smb hml ;
   exret=b0+b1*mktrf+b2*smb+b3*hml;
   fit exret/ gmm kernel=qs vardef=n;
   ods output ParameterEstimates=estimates  ResidSummary=fitout;
run;
proc model data=premposportmds1(where=(retdate>'1jan2001'd));
   by port;
   instruments mktrf smb hml bvfactor jumpfactor;
   exret=b0+b1*mktrf+b2*smb+b3*hml+b4*bvfactor+b5*jumpfactor;
   fit exret/ gmm kernel=qs vardef=n;
   ods output ParameterEstimates=estimates  ResidSummary=fitout;
run;






/**************** LTV Portfolios *********************/


data storage.ltvbetas; set 
storage.ltvbetas; 
vixbeta=dltv;
mktbeta=mktrf;
run;


%portrettable(ltvbetapos, ltvbetas, storage.ltvposout, ng=5, keepportret=1, portretname=ltvposportm, 
   begindate="1jan2001"d,enddate="30Nov2023"d, nw=13, datafilter=shrcd in (10 11) and  compme>me20 and filterprc>1,  
   betalist=beme logme, longterm=6, charnw=13,charvw=0, charwtvar=meone, shortversion=0, 
   vintage=2022,fvbsuffix=full,nwkernel=qs,msfretname=msfret,formfvixbeta=0, doublesort=1,nds=5,dsvar=ltvbetaneg);

%portrettable(ltvbetaneg, ltvbetas, storage.ltvnegout, ng=5, keepportret=1, portretname=ltvnegportm, 
   begindate="1jan2001"d,enddate="30Nov2023"d, nw=13, datafilter=shrcd in (10 11) and  compme>me20 and filterprc>1,  
   betalist=beme logme, longterm=6, charnw=13,charvw=0, charwtvar=meone, shortversion=0, 
   vintage=2022,fvbsuffix=full,nwkernel=qs,msfretname=msfret,formfvixbeta=0, doublesort=1,nds=5,dsvar=ltvbetapos);
   
   
  
data ltv; set storage.ltv; monthend=intnx('month',date,0,'E'); run;

proc sql;
create table ltv
as select *
from ltv
group by monthend
having date^=max(date);
quit;

proc sort data=ltv; by monthend descending date; run;
proc sort data=ltv nodupkey; by monthend; run;

data ltv; set ltv; 
dltvm=ltv-lag(ltv); 
if dltvm>0 then dltvmpos=dltvm; else dltvmpos=0;
run;

proc sql;
create table ltvposportm
as select a.*, b.dltvm, b.dltvmpos
from storage.ltvposportmds1 a left join ltv b 
on a.rankdate=b.monthend;
quit; 

proc sort data=ltvposportm; by port retdate; run;
proc model data=ltvposportm(where=(retdate>'1jan2001'd));
   by port;
   instruments dltvm dltvmpos;
   exret=b0+b1*dltvm+b2*dltvmpos;
   fit exret/ gmm kernel=qs vardef=n;
   ods output ParameterEstimates=estimates  ResidSummary=fitout;
run;


proc sql;
create table ltvposportm
as select a.*, b.dltvm, b.dltvmpos
from storage.ltvnegportmds1 a left join ltv b 
on a.rankdate=b.monthend;
quit; 

proc sort data=ltvposportm; by port retdate; run;
proc model data=ltvposportm(where=(retdate>'1jan2001'd));
   by port;
   instruments dltvm dltvmpos;
   exret=b0+b1* dltvm+b2*dltvmpos;
   fit exret/ gmm kernel=qs vardef=n;
   ods output ParameterEstimates=estimates  ResidSummary=fitout;
run;



