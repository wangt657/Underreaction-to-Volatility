%macro factorzooalpha(outname, sortvar, beginyear, endyear, dataname=vixbetaallstk, nhorizon=1,
      yearexclude=3000,  modellist=ff6 q bs6 m6, ds=0, dsvar=vixbeta, nds=5, shortversion=1,vw=1);
      
      %portrettable_factorzoo(&sortvar, &dataname, storage.&outname.2, ng=5, keepportret=0, portretname=vixportm, 
      begindate="1Feb&beginyear"d,enddate="30Nov&endyear"d, datafilter=shrcd in (10 11) and filterprc>=1 and 
      compme>me20 and year(rankdate) not in (&yearexclude),  
      betalist=vixbeta,longterm=6, charnw=1,nw=13, nwkernel=qs, modellist=&modellist, doublesort=&ds, 
      dsvar=&dsvar, nds=&nds, shortversion=&shortversion, nhorizon=&nhorizon, vw=&vw, vixposportname=vixpportrobmds1);
      
%mend factorzooalpha;
      
      
         
      %factorzooalpha(posjumpoutdsa, jumpbetapos, 2004, 2023, dataname=vixbeta_components, ds=1, dsvar=jumpbetaneg);    
      %factorzooalpha(negjumpoutdsa, jumpbetaneg, 2004, 2023, dataname=vixbeta_components, ds=1, dsvar=jumpbetapos);
      
      %factorzooalpha(posbvoutdsa, bvbetapos, 2004, 2023, dataname=vixbeta_components, ds=1, dsvar=bvbetaneg);    
      %factorzooalpha(negbvoutdsa, bvbetaneg, 2004, 2023, dataname=vixbeta_components, ds=1, dsvar=bvbetapos);
 
 
      %factorzooalpha(posbvoutdsa, bvbetapos, 2004, 2023, dataname=vixbeta_components_med, ds=1, dsvar=bvbetaneg);    
      %factorzooalpha(negbvoutdsa, bvbetaneg, 2004, 2023, dataname=vixbeta_components_med, ds=1, dsvar=bvbetapos);
 
      %factorzooalpha(posjumpoutdsa, jumpbetapos, 2004, 2023, dataname=vixbeta_components_med, ds=1, dsvar=jumpbetaneg);    
      %factorzooalpha(negjumpoutdsa, jumpbetaneg, 2004, 2023, dataname=vixbeta_components_med, ds=1, dsvar=jumpbetapos);

      %factorzooalpha(pospremoutdsa, prembetapos, 2004, 2023, dataname=vixbeta_components_med, ds=1, dsvar=prembetaneg);    
      %factorzooalpha(negpremoutdsa, prembetaneg, 2004, 2023, dataname=vixbeta_components_med, ds=1, dsvar=prembetapos);

 
  
      %factorzooalpha(posltvoutdsa, ltvbetapos, 2004, 2023, dataname=ltvbetas, ds=1, dsvar=ltvbetaneg);    
      %factorzooalpha(negltvoutdsa, ltvbetaneg, 2004, 2023, dataname=ltvbetas, ds=1, dsvar=ltvbetapos);
   
 
 
%portrettable(bvbetapos, vixbeta_components, storage.vixout, ng=5, keepportret=1, portretname=bvposportm, 
   begindate="1feb2004"d,enddate="30Nov2023"d, nw=13, datafilter=shrcd in (10 11) and  compme>me20 and filterprc>1,  
   betalist=beme logme, longterm=6, charnw=13,charvw=0, charwtvar=meone, shortversion=0, 
   vintage=2022,fvbsuffix=full,nwkernel=qs,msfretname=msfret,formfvixbeta=0,doublesort=1,nds=5,dsvar=bvbetaneg);

%portrettable(bvbetaneg, vixbeta_components, storage.vixout, ng=5, keepportret=1, portretname=bvnegportm, 
   begindate="1feb2004"d,enddate="30Nov2023"d, nw=13, datafilter=shrcd in (10 11) and  compme>me20 and filterprc>1,  
   betalist=beme logme, longterm=6, charnw=13,charvw=0, charwtvar=meone, shortversion=0, 
   vintage=2022,fvbsuffix=full,nwkernel=qs,msfretname=msfret,formfvixbeta=0,doublesort=1,nds=5,dsvar=bvbetapos);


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


proc sql;create table vixcomponents
as select distinct a.*, exp(sum(log(1+b.mktrf)))-1 as mktret
from vixcomponents a left join ff.factors_daily(keep=date mktrf where=(date>'1jan1986'd)) b 
on a.lagdate<b.date<=a.date
group by a.date;
quit;


proc sql;
create table bvposportmds1
as select a.*, b.djumpm, b.dpremm, b.dpremmpos, b.djumpmpos, b.djump2m, 
b.djump2mpos, b.mktret, b.lagjumpm, b.jump_hat, b.lagjump2m, b.djump_hat, b.djump_hatpos, b.dvix, b.dvixpos,
b.dbvm, b.dbvmpos
from storage.bvposportmds1 a left join vixcomponents b 
on a.rankdate=b.monthend;
quit;

proc sort data=bvposportmds1; by port retdate; run;

proc model data=bvposportmds1(where=(retdate>'1mar2004'd));
   by port;
   instruments dvix dvixpos mktret;
   exret=b0+b1*dvix+b2*dvixpos+b3*mktret;
   fit exret/ gmm kernel=qs vardef=n;
   ods output ParameterEstimates=estimates  ResidSummary=fitout;
run;

proc model data=bvposportmds1(where=(retdate>'1mar2004'd));
   by port;
   instruments dbvm dbvmpos mktret ;
   exret=b0+b1*dbvm+b2*dbvmpos+b3*mktret;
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
proc model data=bvnegportmds1(where=(retdate>'1mar2004'd));
   by port;
   instruments dvix dvixpos mktret;
   exret=b0+b1*dvix+b2*dvixpos+b3*mktret;
   fit exret/ gmm kernel=qs vardef=n;
   ods output ParameterEstimates=estimates  ResidSummary=fitout;
run;

proc model data=bvnegportmds1(where=(retdate>'1mar2004'd));
   by port;
   instruments dbvm dbvmpos mktret;
   exret=b0+b1*dbvm+b2*dbvmpos+b3*mktret;
   fit exret/ gmm kernel=qs vardef=n;
   ods output ParameterEstimates=estimates  ResidSummary=fitout;
run;