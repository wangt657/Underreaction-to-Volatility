       libname storage '/scratch/ou/wangtong';
       libname mydata '/home/ou/wangt657/data';

       %global workpath g_beginyear g_endyear;
       %let workpath=/home/ou/wangt657/Underreaction to volatility;
          
       %let g_beginyear=1986;
       %let g_endyear=2022;
       
       %include "&workpath/macros/readdata.sas";
       %include "&workpath/macros/vixfactor.sas";
       
       %include "&workpath/macros/welchbeta.sas";
       %include "&workpath/macros/vixbeta_allstock.sas";
       %include "&workpath/macros/fvixbeta.sas";
       %include "&workpath/macros/fundamentals_annual.sas";
       
       %include "&workpath/experiments/portrettable_test.sas";
       %include "&workpath/experiments/portreturn_test.sas";
       
       %include "&workpath/macros/portrettable_factorzoo.sas";
       %include "&workpath/macros/portreturn_factorzoo.sas";
       
       %include "&workpath/macros/portrettable_factorzoo_nyse.sas";
       %include "&workpath/macros/portreturn_factorzoo_nyse.sas";
       
       %include "&workpath/experiments/portchar_test.sas";
       %include "&workpath/macros/ffmebe.sas";
       %include "&workpath/macros/postform_portbeta_v2.sas";
       %include "&workpath/macros/fvix.sas";
       %include "&workpath/macros/stockreturns.sas";
       %include "&workpath/experiments/stockreturns_test.sas";
       
       %include "&workpath/macros/asymmetricvixbeta_ts_v2.sas";
       
       %include "&workpath/macros/readfactors.sas";
       %include "/home/ou/wangt657/mymacros/regression.sas";
 
       %include "&workpath/macros/oibregressions.sas";
       %include "&workpath/macros/event_windows.sas";
       %include '/home/ou/wangt657/mymacros/suefinal.sas';
       %include "&workpath/macros/realoptionports.sas";
       %include "&workpath/macros/portfolio_indepsorts.sas";
       %include "&workpath/macros/priceofriskdata.sas";
       %include "&workpath/macros/vixportsubperiod_v2.sas";
      
       %include "&workpath/macros/expfridays.sas";
       %include "&workpath/macros/spxstraddlereturn.sas";
       %include "&workpath/macros/dvixmonthly.sas";
       %include "&workpath/macros/anomalybyvix.sas";
       %include "&workpath/macros/ff5_nyse.sas";
       %include "&workpath/macros/hxz_nyse.sas";
       
 **************************************************************************************************************;
       
      %macro makereptable(tableout, repbeginy, rependy, repfilter, repdsffilter, suffix, msfname=msfret);
      
      
      %if &repbeginy=1986 %then %do;
      %postform_portbeta(Day,vixholdbeta,keepport=1,betadata=vixbetaallstk, portname=vixportd,START=1jan&repbeginy,
      END=31dec&rependy, filters=&repfilter, dsffilters=&repdsffilter);
      %portrettable(vixbeta, vixbetaallstk, storage.vixout, ng=5, keepportret=1, portretname=vixportm, 
      begindate="1Jan&repbeginy"d,enddate="30Nov&rependy"d, nw=13, datafilter=&repfilter,  
      betalist=beme logme, longterm=6, charnw=13,charvw=0, charwtvar=meone, shortversion=0, 
      vintage=&rependy,fvbsuffix=&suffix,nwkernel=qs,msfretname=&msfname);
      
      %end;
      %else %do;
      %postform_portbeta(Day,vixholdbeta,keepport=1,betadata=vixbetaallstk, portname=vixportd,START=31dec&repbeginy,
      END=31dec&rependy, filters=&repfilter, dsffilters=&repdsffilter);
      %portrettable(vixbeta, vixbetaallstk, storage.vixout, ng=5, keepportret=1, portretname=vixportm, 
      begindate="31dec&repbeginy"d,enddate="30Nov&rependy"d, nw=13, datafilter=&repfilter,  
      betalist=beme logme, longterm=6, charnw=13,charvw=0, charwtvar=meone, shortversion=0, 
      vintage=&rependy,fvbsuffix=&suffix,nwkernel=qs,msfretname=&msfname);
      %end;
      
      %fvix(calbeta=1,endyear=&rependy,vintage=&rependy);
      
      proc sort data=storage.vixportm1; by port; run;
      proc means data=storage.vixportm1 noprint; by port; var ret; output out=tmp std=ret; run;      
      proc transpose data=tmp(drop=_freq_ _type_) out=tmp2(drop=_name_);
      id port;
      run;      
      
      data storage.&tableout;
      set storage.vixout(obs=1)
      tmp2
      storage.vixoutbeta(obs=3)
      storage.vixout(firstobs=2)
      storage.vixoutbeta(firstobs=4)
      storage.vixholdbetaday(obs=1)
      storage.fvixrep;
      drop sortname _name_ ind paraname;
      run;
      
      %mend makereptable;
 

 
 
      %macro makeasymtable(tableout, beginy, endy, repfilter, repdsffilter, suffix=full);
      %if &beginy=1986 %then %do;
      %postform_portbeta(Day,pvholdbeta,betaname=vixbetapos, keepport=0,betadata=vixbetaallstk, 
      portname=vixportd,START=1jan&beginy,
      END=31dec&endy, filters=&repfilter, dsffilters=&repdsffilter, asymfactor=1);     
 
      %portrettable(vixbetapos, vixbetaallstk, storage.vixoutpos, ng=5, keepportret=1, portretname=vixportm, 
      begindate="1Jan&beginy"d,enddate="30Nov&endy"d, nw=13, datafilter=&repfilter,  
      betalist=beme logme, longterm=6, charnw=13,charvw=0, charwtvar=meone, shortversion=0, 
      vintage=&endy,fvbsuffix=&suffix,nwkernel=qs);


      %postform_portbeta(Day,nvholdbeta,betaname=vixbetaneg, keepport=0,betadata=vixbetaallstk, 
      portname=vixportd, START=1jan&beginy,
      END=31dec&endy, filters=&repfilter, dsffilters=&repdsffilter, asymfactor=1);     
 
      %portrettable(vixbetaneg, vixbetaallstk, storage.vixoutneg, ng=5, keepportret=1, portretname=vixportm, 
      begindate="1Jan&beginy"d,enddate="30Nov&endy"d, nw=13, datafilter=&repfilter,  
      betalist=beme logme, longterm=6, charnw=13,charvw=0, charwtvar=meone, shortversion=0, 
      vintage=&endy,fvbsuffix=&suffix,nwkernel=qs);
      %end;
      %else %do;
      %postform_portbeta(Day,pvholdbeta,betaname=vixbetapos, keepport=0,betadata=vixbetaallstk, 
      portname=vixportd,START=31dec&beginy,
      END=31dec&endy, filters=&repfilter, dsffilters=&repdsffilter, asymfactor=1);     
 
      %portrettable(vixbetapos, vixbetaallstk, storage.vixoutpos, ng=5, keepportret=1, portretname=vixportm, 
      begindate="31dec&beginy"d,enddate="30Nov&endy"d, nw=13, datafilter=&repfilter,  
      betalist=beme logme, longterm=6, charnw=13,charvw=0, charwtvar=meone, shortversion=0, 
      vintage=&endy,fvbsuffix=&suffix,nwkernel=qs);


      %postform_portbeta(Day,nvholdbeta,betaname=vixbetaneg, keepport=0,betadata=vixbetaallstk, 
      portname=vixportd, START=31dec&beginy,
      END=31dec&endy, filters=&repfilter, dsffilters=&repdsffilter, asymfactor=1);     
 
      %portrettable(vixbetaneg, vixbetaallstk, storage.vixoutneg, ng=5, keepportret=1, portretname=vixportm, 
      begindate="31dec&beginy"d,enddate="30Nov&endy"d, nw=13, datafilter=&repfilter,  
      betalist=beme logme, longterm=6, charnw=13,charvw=0, charwtvar=meone, shortversion=0, 
      vintage=&endy,fvbsuffix=&suffix,nwkernel=qs); 
      %end;
      
      data storage.&tableout.pos;
      set storage.vixoutpos(obs=1)
      storage.vixoutpos(firstobs=4)
      storage.pvholdbetaday(obs=2);
      drop sortname _name_ ind paraname;
      run;
      data storage.&tableout.neg;
      set storage.vixoutneg(obs=1)
      storage.vixoutneg(firstobs=4)
      storage.nvholdbetaday(obs=2);
      drop sortname _name_ ind paraname;
      run;
      
      %mend makeasymtable;
      
  
 **************************************************************************************************************;
       
       %welchbeta(startyear=2022, endyear=2022);
       %readdata;
       %stockreturns(0, 1, &g_beginyear, &g_endyear,stkfilters=exchcd in (1 2 3));   
       %vixfactor(&g_beginyear, &g_endyear);  
       %fundamentals_annual(1974);
       %readfactorzoo;
       %ffmebe(&g_endyear);
       %vixbeta_allstock(&g_beginyear, &g_endyear);
       %stockreturnsndl(0, 1, &g_beginyear, &g_endyear,stkfilters=exchcd in (1 2 3)); 
      