       libname storage '/scratch/ou/wangtong';
       libname mydata '/home/ou/wangt657/data';

       %global workpath g_beginyear g_endyear;
       %let workpath=/home/ou/wangt657/Underreaction to volatility;
          
       %let g_beginyear=1986;
       %let g_endyear=2023;
       
       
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
       %include "&workpath/macros/portrettable_factorzoo_twotime.sas";
       %include "&workpath/macros/portreturn_factorzoo_twotime.sas";
     
       %include "&workpath/macros/portrettable_factorzoo_nyse.sas";
       %include "&workpath/macros/portreturn_factorzoo_nyse.sas";
       
       %include "&workpath/experiments/portchar_test.sas";
       %include "&workpath/macros/ffmebe.sas";
       %include "&workpath/macros/postform_portbeta_v2.sas";
       %include "&workpath/macros/fvix_BGL.sas";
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
       %include "&workpath/macros/winsor.sas";
       %include "&workpath/macros/crsreg.sas";
       %include "&workpath/macros/crs_regressions_v2.sas";
       %include "&workpath/macros/expfridays.sas";
       %include "&workpath/macros/spxstraddlereturn.sas";
       %include "&workpath/macros/dvixmonthly.sas";
       %include "&workpath/macros/anomalybyvix.sas";
       %include "&workpath/macros/ff5_nyse.sas";
       %include "&workpath/macros/hxz_nyse.sas";
       %include "&workpath/macros/Deltahedgedstraddle_final.sas";
       %include "&workpath/macros/oexstraddles.sas";
       %include "&workpath/macros/sp100dataprepare.sas";
       %include "&workpath/macros/oexAMoption_pre96.sas";
 **************************************************************************************************************;
       
      %macro makereptable(tableout, repbeginy, rependy, repfilter, repdsffilter, suffix, msfname=msfret, formfvixbeta=1, indataname=vixbetaallstk, robustfvixb=1);
      
      
      %if &repbeginy=1986 %then %do;
      %postform_portbeta(Day,vixholdbeta,keepport=1,betadata=&indataname, portname=vixportd,START=1jan&repbeginy,
      END=31dec&rependy, filters=&repfilter, dsffilters=&repdsffilter);
      %portrettable(vixbeta, &indataname, storage.vixout, ng=5, keepportret=1, portretname=vixportm, 
      begindate="1Jan&repbeginy"d,enddate="30Nov&rependy"d, nw=13, datafilter=&repfilter,  
      betalist=beme logme, longterm=6, charnw=13,charvw=0, charwtvar=meone, shortversion=0, 
      vintage=&rependy,fvbsuffix=&suffix,nwkernel=qs,msfretname=&msfname,formfvixbeta=&formfvixbeta);
      
      %end;
      %else %do;
      %postform_portbeta(Day,vixholdbeta,keepport=1,betadata=&indataname, portname=vixportd,START=31dec&repbeginy,
      END=31dec&rependy, filters=&repfilter, dsffilters=&repdsffilter);
      %portrettable(vixbeta, &indataname, storage.vixout, ng=5, keepportret=1, portretname=vixportm, 
      begindate="31dec&repbeginy"d,enddate="30Nov&rependy"d, nw=13, datafilter=&repfilter,  
      betalist=beme logme, longterm=6, charnw=13,charvw=0, charwtvar=meone, shortversion=0, 
      vintage=&rependy,fvbsuffix=&suffix,nwkernel=qs,msfretname=&msfname,formfvixbeta=&formfvixbeta);
      %end;
      
      %fvix(calbeta=1,endyear=&rependy,vintage=&rependy, fname=fvix&suffix);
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
      storage.fvixrep
      ;
      drop sortname _name_ ind paraname;
      run;
      
      %if &robustfvixb=1 %then %do;
      %fvix(calbeta=1,endyear=&rependy,vintage=&rependy, fname=fvix&suffix, fvixoutname=fvixrepff6, model=ff6);
      %fvix(calbeta=1,endyear=&rependy,vintage=&rependy, fname=fvix&suffix, fvixoutname=fvixrepq, model=q);
      %fvix(calbeta=1,endyear=&rependy,vintage=&rependy, fname=fvix&suffix, fvixoutname=fvixrepbs6, model=bs6);
      %fvix(calbeta=1,endyear=&rependy,vintage=&rependy, fname=fvix&suffix, fvixoutname=fvixrepmisp6, model=misp6);
   
      data storage.alterfvixb&tableout;
      set storage.fvixrepff6 storage.fvixrepq storage.fvixrepbs6 storage.fvixrepmisp6;
      run;
      %end;
      
      %mend makereptable;
 

 
 
      %macro makeasymtable(tableout, beginy, endy, repfilter, repdsffilter, suffix=full);
      %if &beginy=1986 %then %do;
      %postform_portbeta(Day,pvholdbeta,betaname=vixbetapos, keepport=0,betadata=vixbetaallstk, 
      portname=vixportd,START=1jan&beginy,
      END=31dec&endy, filters=&repfilter, dsffilters=&repdsffilter, asymfactor=1);     
 
      %portrettable(vixbetapos, vixbetaallstk, storage.vixoutpos, ng=5, keepportret=1, portretname=vixportm, 
      begindate="1Jan&beginy"d,enddate="30Nov&endy"d, nw=13, datafilter=&repfilter,  
      betalist=beme logme, longterm=6, charnw=13,charvw=0, charwtvar=meone, shortversion=0, 
      vintage=&endy,fvbsuffix=&suffix,nwkernel=qs,formfvixbeta=0);


      %postform_portbeta(Day,nvholdbeta,betaname=vixbetaneg, keepport=0,betadata=vixbetaallstk, 
      portname=vixportd, START=1jan&beginy,
      END=31dec&endy, filters=&repfilter, dsffilters=&repdsffilter, asymfactor=1);     
 
      %portrettable(vixbetaneg, vixbetaallstk, storage.vixoutneg, ng=5, keepportret=1, portretname=vixportm, 
      begindate="1Jan&beginy"d,enddate="30Nov&endy"d, nw=13, datafilter=&repfilter,  
      betalist=beme logme, longterm=6, charnw=13,charvw=0, charwtvar=meone, shortversion=0, 
      vintage=&endy,fvbsuffix=&suffix,nwkernel=qs,formfvixbeta=0);
      %end;
      %else %do;
      %postform_portbeta(Day,pvholdbeta,betaname=vixbetapos, keepport=0,betadata=vixbetaallstk, 
      portname=vixportd,START=31dec&beginy,
      END=31dec&endy, filters=&repfilter, dsffilters=&repdsffilter, asymfactor=1);     
 
      %portrettable(vixbetapos, vixbetaallstk, storage.vixoutpos, ng=5, keepportret=1, portretname=vixportm, 
      begindate="31dec&beginy"d,enddate="30Nov&endy"d, nw=13, datafilter=&repfilter,  
      betalist=beme logme, longterm=6, charnw=13,charvw=0, charwtvar=meone, shortversion=0, 
      vintage=&endy,fvbsuffix=&suffix,nwkernel=qs,formfvixbeta=0);


      %postform_portbeta(Day,nvholdbeta,betaname=vixbetaneg, keepport=0,betadata=vixbetaallstk, 
      portname=vixportd, START=31dec&beginy,
      END=31dec&endy, filters=&repfilter, dsffilters=&repdsffilter, asymfactor=1);     
 
      %portrettable(vixbetaneg, vixbetaallstk, storage.vixoutneg, ng=5, keepportret=1, portretname=vixportm, 
      begindate="31dec&beginy"d,enddate="30Nov&endy"d, nw=13, datafilter=&repfilter,  
      betalist=beme logme, longterm=6, charnw=13,charvw=0, charwtvar=meone, shortversion=0, 
      vintage=&endy,fvbsuffix=&suffix,nwkernel=qs,formfvixbeta=0); 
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
      
      
      %macro makedsasymtable(tableout, beginy, endy, repfilter, repdsffilter, suffix=full, indataname=vixbetaallstk);
      
      %if &beginy=1986 %then %do;
      %postform_portbeta(Day,pvholdbeta,betaname=vixbetapos, keepport=0, betadata=&indataname, 
      portname=vixportd,START=1jan&beginy,
      END=31dec&endy, filters=&repfilter, dsffilters=&repdsffilter, asymfactor=1, ds=1, dsn=5, dsname=vixbetaneg);     
 
      %portrettable(vixbetapos, &indataname, storage.vixoutpos, ng=5, keepportret=1, portretname=vixportm, 
      begindate="1Jan&beginy"d,enddate="30Nov&endy"d, nw=13, datafilter=&repfilter,  
      betalist=beme logme, longterm=6, charnw=13,charvw=0, charwtvar=meone, shortversion=0, doublesort=1,nds=5,dsvar=vixbetaneg,
      vintage=&endy,fvbsuffix=&suffix,nwkernel=qs,formfvixbeta=0);

      %postform_portbeta(Day,nvholdbeta,betaname=vixbetaneg, keepport=0,betadata=&indataname, 
      portname=vixportd, START=1jan&beginy,
      END=31dec&endy, filters=&repfilter, dsffilters=&repdsffilter, asymfactor=1, ds=1, dsn=5, dsname=vixbetapos);     
 
      %portrettable(vixbetaneg, &indataname, storage.vixoutneg, ng=5, keepportret=1, portretname=vixportm, 
      begindate="1Jan&beginy"d,enddate="30Nov&endy"d, nw=13, datafilter=&repfilter,  
      betalist=beme logme, longterm=6, charnw=13,charvw=0, charwtvar=meone, shortversion=0, doublesort=1,nds=5,dsvar=vixbetapos,
      vintage=&endy,fvbsuffix=&suffix,nwkernel=qs,formfvixbeta=0);
      %end;
      %else %do;
      %postform_portbeta(Day,pvholdbeta,betaname=vixbetapos, keepport=0,betadata=&indataname, 
      portname=vixportd,START=31dec&beginy,
      END=31dec&endy, filters=&repfilter, dsffilters=&repdsffilter, asymfactor=1, ds=1, dsn=5, dsname=vixbetaneg);     
 
      %portrettable(vixbetapos, &indataname, storage.vixoutpos, ng=5, keepportret=1, portretname=vixportm, 
      begindate="31dec&beginy"d,enddate="30Nov&endy"d, nw=13, datafilter=&repfilter,  
      betalist=beme logme, longterm=6, charnw=13,charvw=0, charwtvar=meone, shortversion=0, doublesort=1,nds=5,dsvar=vixbetaneg,
      vintage=&endy,fvbsuffix=&suffix,nwkernel=qs,formfvixbeta=0);


      %postform_portbeta(Day,nvholdbeta,betaname=vixbetaneg, keepport=0,betadata=&indataname, 
      portname=vixportd, START=31dec&beginy,
      END=31dec&endy, filters=&repfilter, dsffilters=&repdsffilter, asymfactor=1, ds=1, dsn=5, dsname=vixbetapos);     
 
      %portrettable(vixbetaneg, &indataname, storage.vixoutneg, ng=5, keepportret=1, portretname=vixportm, 
      begindate="31dec&beginy"d,enddate="30Nov&endy"d, nw=13, datafilter=&repfilter,  
      betalist=beme logme, longterm=6, charnw=13,charvw=0, charwtvar=meone, shortversion=0, doublesort=1,nds=5,dsvar=vixbetapos,
      vintage=&endy,fvbsuffix=&suffix,nwkernel=qs,formfvixbeta=0); 
      %end;
      
      data storage.&tableout.posds;
      set storage.vixoutpos(firstobs=6 obs=6)
     
      storage.pvholdbetadsday(obs=2);
      drop sortname _name_ ind paraname;
      run;
      
      data storage.&tableout.negds;
      set storage.vixoutneg(firstobs=6 obs=6)
     
      storage.nvholdbetadsday(obs=2);
      drop sortname _name_ ind paraname;
      run;
      
      %mend makedsasymtable;
 
      
      %macro asymvixbetaport;
      
      %portrettable(vixbetapos, vixbetaallstk, storage.vixoutpos, ng=5, keepportret=1, portretname=vixpportfullm, 
      begindate="1Jan1996"d,enddate="30Nov2022"d, nw=13, datafilter=shrcd in (10 11) and  compme>me20 and filterprc>1,  
      betalist=beme logme, longterm=6, charnw=13,charvw=0, charwtvar=meone, shortversion=0, doublesort=1,nds=5,dsvar=vixbetaneg,
      vintage=2022,fvbsuffix=full,nwkernel=qs,formfvixbeta=0);
      %portrettable(vixbetapos, vixbetaallstk, storage.vixoutpos, ng=5, keepportret=1, portretname=vixpportrobm, 
      begindate="1Jan1996"d,enddate="30Nov2022"d, nw=13, datafilter=shrcd in (10 11) and  compme>me20 and filterprc>1,  
      betalist=beme logme, longterm=6, charnw=13,charvw=0, charwtvar=meone, shortversion=0, doublesort=1,nds=5,dsvar=vixbetaneg,
      vintage=2022,fvbsuffix=full,nwkernel=qs,formfvixbeta=0);
      %portrettable(vixbetapos, vixbetaallstk, storage.vixoutpos, ng=5, keepportret=1, portretname=vixpportnasm, 
      begindate="1Jan1996"d,enddate="30Nov2022"d, nw=13, datafilter=shrcd in (10 11) and  compme>me20 and filterprc>1 and exchcd^=3,  
      betalist=beme logme, longterm=6, charnw=13,charvw=0, charwtvar=meone, shortversion=0, doublesort=1,nds=5,dsvar=vixbetaneg,
      vintage=2022,fvbsuffix=full,nwkernel=qs,formfvixbeta=0);
   
         
      %portrettable(vixbetaneg, vixbetaallstk, storage.vixoutneg, ng=5, keepportret=1, portretname=vixnportfullm, 
      begindate="1Jan1996"d,enddate="30Nov2022"d, nw=13, datafilter=shrcd in (10 11) and  compme>me20 and filterprc>1,  
      betalist=beme logme, longterm=6, charnw=13,charvw=0, charwtvar=meone, shortversion=0, doublesort=1,nds=5,dsvar=vixbetapos,
      vintage=2022,fvbsuffix=full,nwkernel=qs,formfvixbeta=0);
      %portrettable(vixbetaneg, vixbetaallstk, storage.vixoutneg, ng=5, keepportret=1, portretname=vixnportrobm, 
      begindate="1Jan1996"d,enddate="30Nov2022"d, nw=13, datafilter=shrcd in (10 11) and  compme>me20 and filterprc>1,  
      betalist=beme logme, longterm=6, charnw=13,charvw=0, charwtvar=meone, shortversion=0, doublesort=1,nds=5,dsvar=vixbetapos,
      vintage=2022,fvbsuffix=full,nwkernel=qs,formfvixbeta=0);
      %portrettable(vixbetaneg, vixbetaallstk, storage.vixoutneg, ng=5, keepportret=1, portretname=vixnportnasm, 
      begindate="1Jan1996"d,enddate="30Nov2022"d, nw=13, datafilter=shrcd in (10 11) and  compme>me20 and filterprc>1 and exchcd^=3,  
      betalist=beme logme, longterm=6, charnw=13,charvw=0, charwtvar=meone, shortversion=0, doublesort=1,nds=5,dsvar=vixbetapos,
      vintage=2022,fvbsuffix=full,nwkernel=qs,formfvixbeta=0);
   
      %mend asymvixbetaport;
 **************************************************************************************************************;
      
  
     
       %welchbeta(startyear=2022, endyear=2022);
       %readdata;
       %stockreturns(0, 1, &g_beginyear, &g_endyear,stkfilters=exchcd in (1 2 3));   
       %vixfactor(&g_beginyear, &g_endyear);  
       %fundamentals_annual(1974,&g_endyear);
       %readfactorzoo;
       %ffmebe(&g_endyear);
       %vixbeta_allstock(&g_beginyear, &g_endyear);
       %stockreturnsndl(0, 1, &g_beginyear, &g_endyear,stkfilters=exchcd in (1 2 3)); 
       %suefinal;  
       %vixbetanoevent;
       %spxstraddlereturn;
       %deltahedgedstraddle;
      
       
       %dvixmonthly;
       %ff5_nyse;
       %hxz_nyse;
       
       %sp100dataprepare;
       /*run qsub oexoption.sh under Underreaction to Volatility/Python folder, then run the function below.*/
       %oexamoption_pre96;
       %oexstraddles;

 **************************************************************************************************************;
 
       
      %let repfilter=shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3); 
      %let repdsffilter=shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3);      
      %let g_suffix=full;
  
        
      %postform_portbeta(Day,vixholdbeta,keepport=1, betadata=vixbetaallstk, portname=vixportd&g_suffix, START=1jan&g_beginyear,
      END=31dec&g_endyear, filters=&repfilter, dsffilters=&repdsffilter);     
      %fvix(calbeta=0,endyear=&g_endyear,vintage=&g_endyear,portnamedaily=vixportd&g_suffix);
      %fvixbeta(&g_beginyear, &g_endyear, &g_suffix);
      
      
      %makereptable(fullfirst, 1986, 2000, &repfilter, &repdsffilter, &g_suffix, msfname=msfretndl);
      %makereptable(fullsecond, 2000, 2022, &repfilter, &repdsffilter, &g_suffix);
 
      
 
      %let repfilter= shrcd in (10 11) and  compme>me20 and filterprc>1; 
      %let repdsffilter= shrcd in (10 11);      
      %let g_suffix=robust;
  
        
      %postform_portbeta(Day,vixholdbeta,keepport=1,betadata=vixbetaallstk, portname=vixportd,START=1jan&g_beginyear,
      END=31dec&g_endyear, filters=&repfilter, dsffilters=&repdsffilter);     
      %fvix(calbeta=0,endyear=&g_endyear,vintage=&g_endyear);
      %fvixbeta(&g_beginyear, &g_endyear, &g_suffix);
      
      
      %makereptable(robustfirst, 1986, 2000, &repfilter, &repdsffilter, &g_suffix);
      %makereptable(robustsecond, 2000, 2022, &repfilter, &repdsffilter, &g_suffix);
 
 
 
      %let repfilter= shrcd in (10 11) and  compme>me20 and filterprc>1 and exchcd^=3; 
      %let repdsffilter= shrcd in (10 11) and exchcd^=3;      
      %let g_suffix=robustnas;
  
        
      %postform_portbeta(Day,vixholdbeta,keepport=1,betadata=vixbetaallstk, portname=vixportd,START=1jan&g_beginyear,
      END=31dec&g_endyear, filters=&repfilter, dsffilters=&repdsffilter);     
      %fvix(calbeta=0,endyear=&g_endyear,vintage=&g_endyear);
      %fvixbeta(&g_beginyear, &g_endyear, &g_suffix);
      
      
      %makereptable(nonasfirst, 1986, 2000, &repfilter, &repdsffilter, &g_suffix);
      %makereptable(nonassecond, 2000, 2022, &repfilter, &repdsffilter, &g_suffix);
 
 
      proc transpose data=storage.fullfirst out=tmp;run;
      proc export data=tmp outfile="&workpath/tables/update2024/Dissection/TABLE1_PANEL_A.xlsx" dbms=xlsx replace; run;

      proc transpose data=storage.robustfirst out=tmp1;run;
      proc transpose data=storage.nonasfirst out=tmp2;run;
      data tmp1; set tmp1; keep _name_ col1 col8 col9  col12 col13 col14; run;
      data tmp2; set tmp2; keep  col1 col8 col9  col12 col13 col14; run;
      data tmp; merge tmp1 tmp2(rename=(col1=col1b col8=col8b col9=col9b col12=col12b col13=col13b col14=col14b)); run;
      proc export data=tmp outfile="&workpath/tables/update2024/Dissection/TABLE1_PANEL_B.xlsx" dbms=xlsx replace; run;

      
      proc transpose data=storage.fullsecond out=tmp;run;
      proc export data=tmp outfile="&workpath/tables/update2024/Dissection/TABLE2_PANEL_A.xlsx" dbms=xlsx replace; run;

      proc transpose data=storage.robustsecond out=tmp1;run;
      proc transpose data=storage.nonassecond out=tmp2;run;
      data tmp1; set tmp1; keep _name_ col1 col8 col9  col12 col13 col14; run;
      data tmp2; set tmp2; keep  col1 col8 col9  col12 col13 col14; run;
      data tmp; merge tmp1 tmp2(rename=(col1=col1b col8=col8b col9=col9b col12=col12b col13=col13b col14=col14b)); run;
      proc export data=tmp outfile="&workpath/tables/update2024/Dissection/TABLE2_PANEL_B.xlsx" dbms=xlsx replace; run;
      
      data alterfvixb1;
      set storage.alterfvixbfullfirst(keep=port5_1) 
      storage.alterfvixbrobustfirst(keep=port5_1) 
      storage.alterfvixbnonasfirst(keep=port5_1);
      run;
      data alterfvixb2;
      set storage.alterfvixbfullsecond(keep=port5_1) 
      storage.alterfvixbrobustsecond(keep=port5_1) 
      storage.alterfvixbnonassecond(keep=port5_1);
      run;
      data alterfvixb; merge alterfvixb1 alterfvixb2(rename=(port5_1=second)); run;
      proc export data= alterfvixb outfile="&workpath/tables/update2024/Dissection/TABLE2_PANEL_FVIX.xlsx" dbms=xlsx replace; run;
 
****************************************************************************************************************;
    %macro optionsummary;
    ods exclude all;
    ods noresults;
    /* Estimate IV from VXO */
      proc sql;
      create table tmp 
      as select distinct date, vxo 
      from cboe.cboe;
      quit;
      proc sql;
      create table tmp
      as select a.*, b.iv*100 as iv
      from tmp a inner join storage.oexdailystraddle b 
      on a.date=b.date
      order by a.date;
      quit;
      data tmp; set tmp; dvxo=vxo-lag(vxo);  run;
      proc corr data=tmp; var iv vxo ; run;
      proc means data=tmp; var iv vxo ; run;
      *corr=.988;
      proc reg data=tmp; 
      model iv=vxo;
      run;*iv=.531+.843vxo;
   
      
     /* Calculate loadings and average straddle returns*/
      data tmp(where=(not missing(stradret))); set storage.oexdailystraddle(keep=date stradret) storage.eoxoptionsyn(where=(date<'5jan1996'd)); run; 
      proc sort data=tmp nodupkey; by date; run;
      proc sql;
      create table tmp
      as select distinct a.date, a.stradret*100 as stradret, (a.stradret-b.rf)*100 as stradexret, b.dvix, b.mktrf*100 as mktrf
      from tmp a left join storage.vixfactorday1 b 
      on a.date=b.futdate;
      quit;
      proc model data=tmp(where=(date<'1jan2001'd));
      instruments dvix mktrf;
      stradexret=b0+b1*dvix+b2*mktrf;
      fit stradexret / gmm kernel=(bart,1,0) vardef=n;
      ods output ParameterEstimates=ahxzloading ;
      run; 
      proc model data=tmp(where=('1jan2005'd>date>'1jan1996'd));
      instruments dvix mktrf;
      stradexret=b0+b1*dvix+b2*mktrf;
      fit stradexret / gmm kernel=(bart,1,0) vardef=n;
      ods output ParameterEstimates=omloading1;
      run; 
      proc model data=tmp(where=('1jan2014'd>date>'1jan2005'd));
      instruments dvix mktrf;
      stradret=b0+b1*dvix+b2*mktrf;
      fit stradret / gmm kernel=(bart,1,0) vardef=n;
      ods output ParameterEstimates=omloading2;
      run;
      proc model data=tmp(where=('1jan2023'd>date>'1jan2014'd));
      instruments dvix mktrf;
      stradexret=b0+b1*dvix+b2*mktrf;
      fit stradexret / gmm kernel=(bart,1,0) vardef=n;
      ods output ParameterEstimates=omloading3;
      run;
      proc model data=tmp(where=('1jan2023'd>date>'1jan1996'd));
      instruments dvix mktrf;
      stradexret=b0+b1*dvix+b2*mktrf;
      fit stradexret / gmm kernel=(bart,1,0) vardef=n;
      ods output ParameterEstimates=omloading;
      run;
      proc model data=tmp(where=('1jan2023'd>date>='1jan2001'd));
      instruments dvix mktrf;
      stradexret=b0+b1*dvix+b2*mktrf;
      fit stradexret / gmm kernel=(bart,1,0) vardef=n;
      ods output ParameterEstimates=postoexloading;
      run;

      proc sql;
      create table tmp2
      as select a.date, (a.stradret)*100 as stradret, (a.stradret-b.rf)*100 as stradexret, b.dvix, b.mktrf*100 as mktrf
      from storage.dailystraddle a left join storage.vixfactorday1 b 
      on a.date=b.futdate;
      quit;
      proc model data=tmp2(where=('1jan2023'd>date>='1jan2001'd));
      instruments dvix mktrf;
      stradexret=b0+b1*dvix+b2*mktrf;
      fit stradexret / gmm kernel=(bart,1,0) vardef=n;
      ods output ParameterEstimates=postspxloading;
      run;
   
       
      proc sql;
      create table tmp3
      as select a.date, (a.stradret)*100 as stradret, (a.stradret-b.rf)*100 as stradexret, b.dvix, b.mktrf*100 as mktrf
      from storage.dhstraddlereturns a left join storage.vixfactorday1 b 
      on a.date=b.futdate;
      quit;
      proc model data=tmp3(where=('1jan2023'd>date>='1jan2001'd));
      instruments dvix mktrf;
      stradexret=b0+b1*dvix+b2*mktrf;
      fit stradexret / gmm kernel=(bart,1,0) vardef=n;
      ods output ParameterEstimates=posthdgloading;
      run;
    
      proc model data=tmp(where=('1jan2001'd>date>='5jan1996'd));
      instruments /intonly;
      stradexret=b0;
      fit stradexret / gmm kernel=(bart,1,0) vardef=n;
      ods output ParameterEstimates=preoexmean;
      run;
      proc model data=tmp(where=('1jan2001'd>date>'1jan1986'd));
      instruments /intonly;
      stradexret=b0;
      fit stradexret / gmm kernel=(bart,1,0) vardef=n;
      ods output ParameterEstimates=ahxzmean;
      run;
      proc model data=tmp(where=('1jan2023'd>date>='1jan2001'd));
      instruments /intonly;
      stradexret=b0;
      fit stradexret / gmm kernel=(bart,1,0) vardef=n;
      ods output ParameterEstimates=postoexmean;
      run;
      proc model data=tmp2(where=('1jan2023'd>date>='1jan2001'd));
      instruments /intonly;
      stradexret=b0;
      fit stradexret / gmm kernel=(bart,1,0) vardef=n;
      ods output ParameterEstimates=postspxmean;
      run;
      proc model data=tmp3(where=('1jan2023'd>date>='1jan2001'd));
      instruments /intonly;
      stradexret=b0;
      fit stradexret / gmm kernel=(bart,1,0) vardef=n;
      ods output ParameterEstimates=posthdgmean;
      run;
      
 
      /*
      proc means data=tmp(where=('1jan2001'd>date>'1jan1996'd)); var stradexret; output out=preoexmean mean=stradret; run;
      proc means data=tmp(where=('1jan2001'd>date>'1jan1986'd)); var stradexret; output out=ahxzmean mean=stradret; run;
      proc means data=tmp(where=('1jan2023'd>date>='1jan2001'd)); var stradexret; output out=postoexmean mean=stradret; run;
      proc means data=tmp2(where=('1jan2023'd>date>='1jan2001'd)); var stradexret; output out=postspxmean mean=stradret; run;
      proc means data=tmp3(where=('1jan2023'd>date>='1jan2001'd)); var stradexret; output out=posthdgmean mean=stradret; run;
      */
      data storage.postvixloadings;
      merge ahxzloading(keep=estimate tvalue rename=(estimate=ahxz tvalue=ahxzt)) 
      omloading1(keep=estimate tvalue rename=(estimate=om1 tvalue=om1t)) 
      omloading2(keep=estimate tvalue rename=(estimate=om2 tvalue=om2t)) 
      omloading3(keep=estimate tvalue rename=(estimate=om3 tvalue=om3t)) 
      omloading(keep=estimate tvalue rename=(estimate=om tvalue=omt)) 
      postoexloading(keep=estimate tvalue rename=(estimate=poex tvalue=poext))
      postspxloading(keep=estimate tvalue rename=(estimate=pspx tvalue=pspxt))
      posthdgloading(keep=estimate tvalue rename=(estimate=phdg tvalue=phdgt))
      ;
      run;
      
      data storage.averagereturn;
      merge ahxzmean(keep=estimate tvalue rename=(estimate=ahxz tvalue=ahxzt)) 
      preoexmean(keep=estimate tvalue rename=(estimate=preoex tvalue=preoext)) 
      postoexmean(keep=estimate tvalue rename=(estimate=postoex tvalue=postoext)) 
      postspxmean(keep=estimate tvalue rename=(estimate=pspx tvalue=pspxt)) 
      posthdgmean(keep=estimate tvalue rename=(estimate=phdg tvalue=phdgt)) 
      ;
      run;
              
      proc export data=storage.postvixloadings 
	  outfile="&workpath/tables/update2024/Dissection/optionfactorloadings.csv" dbms=csv replace; run;
      proc export data=storage.averagereturn 
	  outfile="&workpath/tables/update2024/Dissection/optionaveragereturn.csv" dbms=csv replace; run;
 
      /*(-52*2519-20*1260)/(2519+1260)=-41.33;*/
      ods exclude none;
      ods results;
      
     %mend;
     
 
****************************************************************************************************************;
	
	options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;
	
	%let START=01JAN1986;  
	%let END  =31DEC2022;
	%let sfilter = (exchcd in (1 2 3) );
	%let msfvars = permno date ret ;
	%let msevars = exchcd shrcd;
	
	%crspmerge(s=m,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);
	
	data storage.crsp_monthly; set crsp_m; lagmonthend=intnx('month',date,-1,'E'); run;
	
	
	%priceofriskdata(shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3), shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3), full);
	
	%priceofriskdata(shrcd in (10 11) and  compme>me20 and filterprc>1, shrcd in (10 11), robust);
	
	%priceofriskdata(shrcd in (10 11) and  compme>me20 and filterprc>1 and exchcd^=3, shrcd in (10 11) and exchcd^=3, nonas);
	
	
	data storage.port25full; set storage.port25full; format rankdate yymmdd10.;run;
	proc export data=storage.port25full(drop=_type_ _freq_) 
	outfile="&workpath/tables/update2024/Dissection/priceofrisk_full.csv" dbms=csv replace; run;
	

	data storage.port25robust; set storage.port25robust; format rankdate yymmdd10.;run;
	proc export data=storage.port25robust(drop=_type_ _freq_) 
	outfile="&workpath/tables/update2024/Dissection/priceofrisk_robust.csv" dbms=csv replace; run;
	
	
	data storage.port25nonas; set storage.port25nonas; format rankdate yymmdd10.;run;
	proc export data=storage.port25nonas(drop=_type_ _freq_) 
	outfile="&workpath/tables/update2024/Dissection/priceofrisk_nonas.csv" dbms=csv replace; run;
	
	*Run Price of Risk.ipynb under Underreaction to Volatility/Python;
****************************************************************************************************************;
      
      %macro subperiodportreturn(repfilter,repdsffilter,g_suffix,sortvar=vixbeta) ;
      %portrettable(&sortvar, vixbetaallstk, storage.vixout, ng=5, keepportret=1, portretname=vixport&g_suffix.m, 
      begindate="1Jan&g_beginyear"d,enddate="30Nov&g_endyear"d, nw=13, datafilter=&repfilter,  
      betalist=beme logme, longterm=6, charnw=13,charvw=0, charwtvar=meone, shortversion=0, 
      vintage=2022,fvbsuffix=full,nwkernel=qs,msfretname=msfret);
  
      %portrettable(&sortvar, vixbetaallstk, storage.vixout, ng=5, keepportret=1, portretname=vixport&g_suffix.adjm, 
      begindate="1Jan&g_beginyear"d,enddate="30Nov&g_endyear"d, nw=13, datafilter=&repfilter,  
      betalist=beme logme, longterm=6, charnw=13,charvw=0, charwtvar=meone, shortversion=0, 
      vintage=2022,fvbsuffix=full,nwkernel=qs,msfretname=msfret, retname=mktadjret);
            
      %postform_portbeta(Day,vixholdbeta,keepport=1,betadata=vixbetaallstk, portname=vixportd&g_suffix, START=1jan&g_beginyear,
      END=31dec&g_endyear, filters=&repfilter, dsffilters=&repdsffilter, betaname=&sortvar); 
     
      %vixportsubperiod(vixport&g_suffix.m1, vixport&g_suffix.adjm1, vixportd&g_suffix, vixsubport&g_suffix);
      %mend subperiodportreturn;
    
      %subperiodportreturn(shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3),shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3),full);
      %subperiodportreturn(shrcd in (10 11) and  compme>me20 and filterprc>1,shrcd in (10 11), robust);
      %subperiodportreturn(shrcd in (10 11) and  compme>me20 and filterprc>1 and exchcd^=3,shrcd in (10 11) and exchcd^=3,nonas);
   
      %subperiodportreturn(shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3),shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3),fullp, sortvar=vixbetapos);
      %subperiodportreturn(shrcd in (10 11) and  compme>me20 and filterprc>1,shrcd in (10 11), robustp, sortvar=vixbetapos);
      %subperiodportreturn(shrcd in (10 11) and  compme>me20 and filterprc>1 and exchcd^=3,shrcd in (10 11) and exchcd^=3,nonasp, sortvar=vixbetapos);
  
      /* 
       %vixportsubperiod(vixportfullpm1, vixportfullpadjm1, vixportdfullp, vixsubportfullp);
       %vixportsubperiod(vixportrobustpm1, vixportrobustpadjm1, vixportdrobustp, vixsubportrobustp);
       %vixportsubperiod(vixportnonaspm1, vixportnonaspadjm1, vixportdnonasp, vixsubportnonasp);
         */
  
      data vixbyvixdaysub;
      merge 
      storage.vixsubportfulldsubp(keep=vixr rethdg stradret)
      storage.vixsubportrobustdsubp(keep=vixr rethdg  rename=(rethdg=rethdgrb))
      storage.vixsubportnonasdsubp(keep=vixr rethdg rename=(rethdg=rethdgnas))
      storage.vixsubportfulldsubp(keep=vixr rethdg2 stradret2)
      storage.vixsubportrobustdsubp(keep=vixr rethdg2  rename=(rethdg2=rethdgrb2))
      storage.vixsubportnonasdsubp(keep=vixr rethdg2 rename=(rethdg2=rethdgnas2));
      by vixr;
      run;   
  
      data vixbyvixmsub;
      merge 
      storage.vixsubportfullmsubp(keep=vixr rethdg stradret)
      storage.vixsubportrobustmsubp(keep=vixr rethdg  rename=(rethdg=rethdgrb))
      storage.vixsubportnonasmsubp(keep=vixr rethdg rename=(rethdg=rethdgnas))
      storage.vixsubportfullmsubp(keep=vixr rethdg2 stradret2)
      storage.vixsubportrobustmsubp(keep=vixr rethdg2  rename=(rethdg2=rethdgrb2))
      storage.vixsubportnonasmsubp(keep=vixr rethdg2 rename=(rethdg2=rethdgnas2));
      by vixr;
      run;
      
      data vixbyvixdaysubraw;
      merge 
      storage.vixsubportfulldsubp(keep=vixr ret stradret)
      storage.vixsubportrobustdsubp(keep=vixr ret  rename=(ret=retb))
      storage.vixsubportnonasdsubp(keep=vixr ret rename=(ret=retnas))
      storage.vixsubportfulldsubp(keep=vixr ret2 stradret2)
      storage.vixsubportrobustdsubp(keep=vixr ret2  rename=(ret2=retrb2))
      storage.vixsubportnonasdsubp(keep=vixr ret2 rename=(ret2=retnas2));
      by vixr;
      run;   
  
      data vixbyvixmsubraw;
      merge 
      storage.vixsubportfullmsubp(keep=vixr ret stradret)
      storage.vixsubportrobustmsubp(keep=vixr ret rename=(ret=retrb))
      storage.vixsubportnonasmsubp(keep=vixr ret rename=(ret=retnas))
      storage.vixsubportfullmsubp(keep=vixr ret2 stradret2)
      storage.vixsubportrobustmsubp(keep=vixr ret2  rename=(ret2=retrb2))
      storage.vixsubportnonasmsubp(keep=vixr ret2 rename=(ret2=retnas2));
      by vixr;
      run;
      
      data vixbyvixdaysubpos;
      merge 
      storage.vixsubportfullpdsubp(keep=vixr rethdg stradret)
      storage.vixsubportrobustpdsubp(keep=vixr rethdg  rename=(rethdg=rethdgrb))
      storage.vixsubportnonaspdsubp(keep=vixr rethdg rename=(rethdg=rethdgnas))
      storage.vixsubportfullpdsubp(keep=vixr rethdg2 stradret2)
      storage.vixsubportrobustpdsubp(keep=vixr rethdg2  rename=(rethdg2=rethdgrb2))
      storage.vixsubportnonaspdsubp(keep=vixr rethdg2 rename=(rethdg2=rethdgnas2));
      by vixr;
      run;   
  
      data vixbyvixmsubpos;
      merge 
      storage.vixsubportfullpmsubp(keep=vixr rethdg stradret)
      storage.vixsubportrobustpmsubp(keep=vixr rethdg  rename=(rethdg=rethdgrb))
      storage.vixsubportnonaspmsubp(keep=vixr rethdg rename=(rethdg=rethdgnas))
      storage.vixsubportfullpmsubp(keep=vixr rethdg2 stradret2)
      storage.vixsubportrobustpmsubp(keep=vixr rethdg2  rename=(rethdg2=rethdgrb2))
      storage.vixsubportnonaspmsubp(keep=vixr rethdg2 rename=(rethdg2=rethdgnas2));
      by vixr;
      run;
      
      data vixbyvixdaysubposraw;
      merge 
      storage.vixsubportfullpdsubp(keep=vixr ret stradret)
      storage.vixsubportrobustpdsubp(keep=vixr ret  rename=(ret=retb))
      storage.vixsubportnonaspdsubp(keep=vixr ret rename=(ret=retnas))
      storage.vixsubportfullpdsubp(keep=vixr ret2 stradret2)
      storage.vixsubportrobustpdsubp(keep=vixr ret2  rename=(ret2=retrb2))
      storage.vixsubportnonaspdsubp(keep=vixr ret2 rename=(ret2=retnas2));
      by vixr;
      run;   
  
      data vixbyvixmsubposraw;
      merge 
      storage.vixsubportfullpmsubp(keep=vixr ret stradret)
      storage.vixsubportrobustpmsubp(keep=vixr ret rename=(ret=retrb))
      storage.vixsubportnonaspmsubp(keep=vixr ret rename=(ret=retnas))
      storage.vixsubportfullpmsubp(keep=vixr ret2 stradret2)
      storage.vixsubportrobustpmsubp(keep=vixr ret2  rename=(ret2=retrb2))
      storage.vixsubportnonaspmsubp(keep=vixr ret2 rename=(ret2=retnas2));
      by vixr;
      run;
      
      proc export data=vixbyvixdaysub
	  outfile="&workpath/tables/update2024/Dissection/Figure1ab.csv" dbms=csv replace; run;
	  proc export data=vixbyvixmsub
	  outfile="&workpath/tables/update2024/Dissection/Figure1cd.csv" dbms=csv replace; run;

      proc export data=vixbyvixdaysubraw
	  outfile="&workpath/tables/update2024/Dissection/Figure1abraw.csv" dbms=csv replace; run;
	  proc export data=vixbyvixmsubraw
	  outfile="&workpath/tables/update2024/Dissection/Figure1cdraw.csv" dbms=csv replace; run;

      proc export data=vixbyvixdaysubpos
	  outfile="&workpath/tables/update2024/Dissection/Figure2ab.csv" dbms=csv replace; run;
	  proc export data=vixbyvixmsubpos
	  outfile="&workpath/tables/update2024/Dissection/Figure2cd.csv" dbms=csv replace; run;

      proc export data=vixbyvixdaysubposraw
	  outfile="&workpath/tables/update2024/Dissection/Figure2abraw.csv" dbms=csv replace; run;
	  proc export data=vixbyvixmsubposraw
	  outfile="&workpath/tables/update2024/Dissection/Figure2cdraw.csv" dbms=csv replace; run;

      %anomalybyvix;   
      
      proc export data=storage.anomalym
	  outfile="&workpath/tables/update2024/Dissection/Figure3.csv" dbms=csv replace; run;

****************************************************************************************************************;
 
      %let repfilter=shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3); 
      %let repdsffilter=shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3);      

 
      %makeasymtable(fullfirst, 1986, 2000, &repfilter, &repdsffilter);
      %makeasymtable(fullsecond, 2000, 2022, &repfilter, &repdsffilter);
      
      
      %let repfilter= shrcd in (10 11) and  compme>me20 and filterprc>1; 
      %let repdsffilter= shrcd in (10 11);   
    
      %makeasymtable(robustfirst, 1986, 2000, &repfilter, &repdsffilter);
      %makeasymtable(robustsecond, 2000, 2022, &repfilter, &repdsffilter);
  
  
      %let repfilter= shrcd in (10 11) and  compme>me20 and filterprc>1 and exchcd^=3; 
      %let repdsffilter= shrcd in (10 11) and exchcd^=3;   
    
      %makeasymtable(nonasfirst, 1986, 2000, &repfilter, &repdsffilter);
      %makeasymtable(nonassecond, 2000, 2022, &repfilter, &repdsffilter);
  

      proc transpose data=storage.fullfirstpos out=tmp1(keep=_name_ col1 col4 col5); run;
      proc transpose data=storage.robustfirstpos out=tmp2(keep=col1 col4 col5 rename=(col1=col1b col4=col4b col5=col5b)); run;
      proc transpose data=storage.nonasfirstpos out=tmp3(keep=col1 col4 col5 rename=(col1=col1c col4=col4c col5=col5c)); run;
      data tmp; merge tmp1 tmp2 tmp3; run;
      
      proc export data=tmp outfile="&workpath/tables/update2024/Dissection/TABLE3_PANEL_A.xlsx" dbms=xlsx replace; run;

      proc transpose data=storage.fullsecondpos out=tmp1(keep=_name_ col1 col4 col5); run;
      proc transpose data=storage.robustsecondpos out=tmp2(keep=col1 col4 col5 rename=(col1=col1b col4=col4b col5=col5b)); run;
      proc transpose data=storage.nonassecondpos out=tmp3(keep=col1 col4 col5 rename=(col1=col1c col4=col4c col5=col5c)); run;
      data tmp; merge tmp1 tmp2 tmp3; run;
   
      proc export data=tmp outfile="&workpath/tables/update2024/Dissection/TABLE3_PANEL_B.xlsx" dbms=xlsx replace; run;

      proc transpose data=storage.fullfirstneg out=tmp1(keep=_name_ col1 col4 col5); run;
      proc transpose data=storage.robustfirstneg out=tmp2(keep=col1 col4 col5 rename=(col1=col1b col4=col4b col5=col5b)); run;
      proc transpose data=storage.nonasfirstneg out=tmp3(keep=col1 col4 col5 rename=(col1=col1c col4=col4c col5=col5c)); run;
      data tmp; merge tmp1 tmp2 tmp3; run;
      
      proc export data=tmp outfile="&workpath/tables/update2024/Dissection/TABLE3_PANEL_C.xlsx" dbms=xlsx replace; run;

      proc transpose data=storage.fullsecondneg out=tmp1(keep=_name_ col1 col4 col5); run;
      proc transpose data=storage.robustsecondneg out=tmp2(keep=col1 col4 col5 rename=(col1=col1b col4=col4b col5=col5b)); run;
      proc transpose data=storage.nonassecondneg out=tmp3(keep=col1 col4 col5 rename=(col1=col1c col4=col4c col5=col5c)); run;
      data tmp; merge tmp1 tmp2 tmp3; run;
   
      proc export data=tmp outfile="&workpath/tables/update2024/Dissection/TABLE3_PANEL_D.xlsx" dbms=xlsx replace; run;


      %let repfilter=shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3); 
      %let repdsffilter=shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3);      

 
      %makedsasymtable(fullfirst, 1986, 2000, &repfilter, &repdsffilter);
      %makedsasymtable(fullsecond, 2000, 2022, &repfilter, &repdsffilter);
  
   
 
      %let repfilter= shrcd in (10 11) and  compme>me20 and filterprc>1 and exchcd^=3; 
      %let repdsffilter= shrcd in (10 11) and exchcd^=3;   
    
      %makedsasymtable(nonasfirst, 1986, 2000, &repfilter, &repdsffilter);
      %makedsasymtable(nonassecond, 2000, 2022, &repfilter, &repdsffilter);
  
      %let repfilter= shrcd in (10 11) and  compme>me20 and filterprc>1; 
      %let repdsffilter= shrcd in (10 11);   
    
      %makedsasymtable(robustfirst, 1986, 2000, &repfilter, &repdsffilter);
      %makedsasymtable(robustsecond, 2000, 2022, &repfilter, &repdsffilter);
      
      proc transpose data=storage.fullfirstposds out=fullfirstpos;run;
      proc transpose data=storage.fullsecondposds out=fullsecondpos;run;
  
      proc transpose data=storage.robustfirstposds out=robustfirstpos;run;
      proc transpose data=storage.robustsecondposds out=robustsecondpos;run;
  
      proc transpose data=storage.nonasfirstposds out=nonasfirstpos;run;
      proc transpose data=storage.nonassecondposds out=nonassecondpos;run;
      
      
      proc transpose data=storage.fullfirstnegds out=fullfirstneg;run;
      proc transpose data=storage.fullsecondnegds out=fullsecondneg;run;
  
      proc transpose data=storage.robustfirstnegds out=robustfirstneg;run;
      proc transpose data=storage.robustsecondnegds out=robustsecondneg;run;
  
      proc transpose data=storage.nonasfirstnegds out=nonasfirstneg;run;
      proc transpose data=storage.nonassecondnegds out=nonassecondneg;run;
      
      data tmpfirst;
      merge fullfirstpos(keep=COL1 rename=(COL1=fullp)) fullfirstneg(keep=COL1  rename=(COL1=fulln))
      robustfirstpos(keep=COL1 rename=(COL1=robustp)) robustfirstneg(keep=COL1  rename=(COL1=robustn))
      nonasfirstpos(keep=COL1 rename=(COL1=nonasp))  nonasfirstneg(keep=COL1  rename=(COL1=nonasn));
      run;
      
      data tmpsecond;
      merge fullsecondpos(keep=COL1 rename=(COL1=fullp)) fullsecondneg(keep=COL1  rename=(COL1=fulln))
      robustsecondpos(keep=COL1 rename=(COL1=robustp)) robustsecondneg(keep=COL1  rename=(COL1=robustn))
      nonassecondpos(keep=COL1 rename=(COL1=nonasp))  nonassecondneg(keep=COL1  rename=(COL1=nonasn));
      run;
      
      proc export data=tmpfirst outfile="&workpath/tables/update2024/Dissection/TABLE3_PANEL_A.xlsx" dbms=xlsx replace; run;
      proc export data=tmpsecond outfile="&workpath/tables/update2024/Dissection/TABLE3_PANEL_B.xlsx" dbms=xlsx replace; run;


      data tmpfirst;
      merge fullfirstpos(where=(_name_="port5_1") keep=_name_ COL2 COL3 rename=(COL2=fullpp COL3=fullpn)) fullfirstneg(where=(_name_="port5_1") keep=_name_ COL2 COL3  rename=(COL2=fullnp COL3=fullnn))
      robustfirstpos(where=(_name_="port5_1") keep=_name_ COL2 COL3 rename=(COL2=robustpp COL3=robustpn)) robustfirstneg(where=(_name_="port5_1") keep=_name_ COL2 COL3  rename=(COL2=robustnp COL3=robustnn))
      nonasfirstpos(where=(_name_="port5_1") keep=_name_ COL2 COL3 rename=(COL2=nonaspp COL3=nonaspn))  nonasfirstneg(where=(_name_="port5_1") keep=_name_ COL2 COL3  rename=(COL2=nonasnp COL3=nonasnn));
      run;
      
      data tmpsecond;
      merge fullsecondpos(where=(_name_="port5_1") keep=_name_ COL2 COL3 rename=(COL2=fullpp COL3=fullpn)) fullsecondneg(where=(_name_="port5_1") keep=_name_ COL2 COL3  rename=(COL2=fullnp COL3=fullnn))
      robustsecondpos(where=(_name_="port5_1") keep=_name_ COL2 COL3 rename=(COL2=robustpp COL3=robustpn)) robustsecondneg(where=(_name_="port5_1") keep=_name_ COL2 COL3  rename=(COL2=robustnp COL3=robustnn))
      nonassecondpos(where=(_name_="port5_1") keep=_name_ COL2 COL3 rename=(COL2=nonaspp COL3=nonaspn))  nonassecondneg(where=(_name_="port5_1") keep=_name_ COL2 COL3 rename=(COL2=nonasnp COL3=nonasnn));
      run;
      
      data asymbetas;
      set tmpfirst tmpsecond;
      run;
      proc export data=asymbetas outfile="&workpath/tables/update2024/Dissection/TABLE3_PANEL_C.xlsx" dbms=xlsx replace; run;


      %let repfilter=shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3); 
      %let repdsffilter=shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3);      

      %makedsasymtable(fullsecondvxo, 2000, 2022, &repfilter, &repdsffilter,indataname=vixbetavxo);
  
      %let repfilter= shrcd in (10 11) and  compme>me20 and filterprc>1 and exchcd^=3; 
      %let repdsffilter= shrcd in (10 11) and exchcd^=3;   
    
      %makedsasymtable(nonassecondvxo, 2000, 2022, &repfilter, &repdsffilter,indataname=vixbetavxo);
  
      %let repfilter= shrcd in (10 11) and  compme>me20 and filterprc>1; 
      %let repdsffilter= shrcd in (10 11);   
    
      %makedsasymtable(robustsecondvxo, 2000, 2022, &repfilter, &repdsffilter,indataname=vixbetavxo);
 
      proc transpose data=storage.fullsecondvxoposds out=fullsecondpos;run;
      proc transpose data=storage.robustsecondvxoposds out=robustsecondpos;run;
      proc transpose data=storage.nonassecondvxoposds out=nonassecondpos;run;
      
      proc transpose data=storage.fullsecondvxonegds out=fullsecondneg;run;
      proc transpose data=storage.robustsecondvxonegds out=robustsecondneg;run;
      proc transpose data=storage.nonassecondvxonegds out=nonassecondneg;run;
 
      data tmpsecond;
      merge fullsecondpos(keep=COL1 rename=(COL1=fullp)) fullsecondneg(keep=COL1  rename=(COL1=fulln))
      robustsecondpos(keep=COL1 rename=(COL1=robustp)) robustsecondneg(keep=COL1  rename=(COL1=robustn))
      nonassecondpos(keep=COL1 rename=(COL1=nonasp))  nonassecondneg(keep=COL1  rename=(COL1=nonasn));
      run;
      
      proc export data=tmpsecond outfile="&workpath/tables/update2024/Dissection/TABLE3_PANEL_VXO.xlsx" dbms=xlsx replace; run;
***************************************************************************************************************;
      
 
      %macro factorzooalpha(outname, sortvar, beginyear, endyear, dataname=vixbetaallstk, nhorizon=1, yearexclude=3000,  modellist=ff6 q bs6 m6, ds=0, dsvar=vixbeta, nds=5, shortversion=1,vw=1);
      %if &beginyear=1986 %then %do;
      %portrettable_factorzoo(&sortvar, &dataname, storage.&outname.1, ng=5, keepportret=0, portretname=vixportm, 
      begindate="1Jan&beginyear"d,enddate="30Nov&endyear"d, datafilter=shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3) and year(rankdate) not in (&yearexclude),  
      betalist=vixbeta,longterm=6, charnw=1,nw=13, nwkernel=qs, modellist=&modellist, doublesort=&ds, dsvar=&dsvar, nds=&nds, shortversion=&shortversion, nhorizon=&nhorizon, vw=&vw, vixposportname=vixpportfullmds1);
      
      
      %portrettable_factorzoo(&sortvar, &dataname, storage.&outname.2, ng=5, keepportret=0, portretname=vixportm, 
      begindate="1Jan&beginyear"d,enddate="30Nov&endyear"d, datafilter=shrcd in (10 11) and filterprc>=1 and compme>me20 and year(rankdate) not in (&yearexclude),  
      betalist=vixbeta,longterm=6, charnw=1,nw=13, nwkernel=qs, modellist=&modellist, doublesort=&ds, dsvar=&dsvar, nds=&nds, shortversion=&shortversion, nhorizon=&nhorizon, vw=&vw, vixposportname=vixpportrobmds1);
  
  
      %portrettable_factorzoo(&sortvar, &dataname, storage.&outname.3, ng=5, keepportret=0, portretname=vixportm, 
      begindate="1Jan&beginyear"d,enddate="30Nov&endyear"d, datafilter=shrcd in (10 11) and exchcd^=3 and filterprc>=1
      and compme>me20 and year(rankdate) not in (&yearexclude),  
      betalist=vixbeta,longterm=6, charnw=1,nw=13, nwkernel=qs, modellist=&modellist, doublesort=&ds, dsvar=&dsvar, nds=&nds, shortversion=&shortversion, nhorizon=&nhorizon, vw=&vw, vixposportname=vixpportnasmds1);
      %end;
      
      %else %do;
      %portrettable_factorzoo(&sortvar, &dataname, storage.&outname.1, ng=5, keepportret=0, portretname=vixportm, 
      begindate="31dec&beginyear"d,enddate="30Nov&endyear"d, datafilter=shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3) and year(rankdate) not in (&yearexclude),  
      betalist=vixbeta,longterm=6, charnw=1,nw=13, nwkernel=qs, modellist=&modellist, doublesort=&ds, dsvar=&dsvar, nds=&nds, shortversion=&shortversion, nhorizon=&nhorizon, vw=&vw, vixposportname=vixpportfullmds1);
      
      
      %portrettable_factorzoo(&sortvar, &dataname, storage.&outname.2, ng=5, keepportret=0, portretname=vixportm, 
      begindate="31dec&beginyear"d,enddate="30Nov&endyear"d, datafilter=shrcd in (10 11) and filterprc>=1 and compme>me20 and year(rankdate) not in (&yearexclude),  
      betalist=vixbeta,longterm=6, charnw=1,nw=13, nwkernel=qs, modellist=&modellist, doublesort=&ds, dsvar=&dsvar, nds=&nds, shortversion=&shortversion, nhorizon=&nhorizon, vw=&vw, vixposportname=vixpportrobmds1);
  
  
      %portrettable_factorzoo(&sortvar, &dataname, storage.&outname.3, ng=5, keepportret=1, portretname=vixportm, 
      begindate="31dec&beginyear"d,enddate="30Nov&endyear"d, datafilter=shrcd in (10 11) and exchcd^=3 and filterprc>=1
      and compme>me20 and year(rankdate) not in (&yearexclude),  
      betalist=vixbeta,longterm=6, charnw=1,nw=13, nwkernel=qs, modellist=&modellist, doublesort=&ds, dsvar=&dsvar, nds=&nds, shortversion=&shortversion, nhorizon=&nhorizon, vw=&vw, vixposportname=vixpportnasmds1);
      %end;
      
      %mend factorzooalpha;
            
      %factorzooalpha(vixouta, vixbeta, 1986, 2000);
      %factorzooalpha(vixoutb, vixbeta, 2000, 2022);
      *%factorzooalpha(vixoutc, vixbeta, 1995, 2000);
      *%factorzooalpha(vixoutd, vixbeta, 1986, 1995);
     
   
      %factorzooalpha(posvixouta, vixbetapos, 1986, 2000);
      %factorzooalpha(posvixoutb, vixbetapos, 2000, 2022);  
      
      %factorzooalpha(posvixoutdsa, vixbetapos, 1986, 2000, ds=1, dsvar=vixbetaneg);     
      %factorzooalpha(posvixoutdsb, vixbetapos, 2000, 2022, ds=1, dsvar=vixbetaneg);  
   
      
      %factorzooalpha(posvixoutb5, vixbetapos, 2000, 2022, shortversion=0); 
      
      %factorzooalpha(negvixouta, vixbetaneg, 1986, 2000);
      %factorzooalpha(negvixoutb, vixbetaneg, 2000, 2022);
      %factorzooalpha(negvixoutdsa, vixbetaneg, 1986, 2000, ds=1, dsvar=vixbetapos);
      %factorzooalpha(negvixoutdsb, vixbetaneg, 2000, 2022, ds=1, dsvar=vixbetapos);
   
      %factorzooalpha(negvixoutb5, vixbetaneg, 2000, 2022, shortversion=0); 
      %factorzooalpha(negvixoutb5, vixbetaneg, 2000, 2022, shortversion=0, ds=1, dsvar=vixbetapos); 
      
      *%factorzooalpha(noevposvixouta, vixbetaposnoev, 1986, 2000, dataname=vixbetaasymnoevent);     
      %factorzooalpha(noevposvixoutb, vixbetaposnoev, 2000, 2022, dataname=vixbetaasymnoevent, modellist=raw ff6 q bs6 m6);     
  
      *%factorzooalpha(noevnegvixouta, vixbetanegnoev, 1986, 2000, dataname=vixbetaasymnoevent);     
      %factorzooalpha(noevnegvixoutb, vixbetanegnoev, 2000, 2022, dataname=vixbetaasymnoevent, modellist=raw ff6 q bs6 m6);     
   
      %factorzooalpha(noevposvixoutdsb, vixbetaposnoev, 2000, 2022, dataname=vixbetaasymnoevent, modellist=raw ff6 q bs6 m6, ds=1, dsvar=vixbetanegnoev);         
      %factorzooalpha(noevnegvixoutdsb, vixbetanegnoev, 2000, 2022, dataname=vixbetaasymnoevent, modellist=raw ff6 q bs6 m6, ds=1, dsvar=vixbetaposnoev);     
  
      %factorzooalpha(posvixoutnocri, vixbetapos, 2000, 2022, yearexclude=2008 2009 2020 2021, modellist=raw ff6 q bs6 m6);     
      %factorzooalpha(negvixoutnocri, vixbetaneg, 2000, 2022, yearexclude=2008 2009 2020 2021, modellist=raw ff6 q bs6 m6);     
    
      %factorzooalpha(posvixoutnocrids, vixbetapos, 2000, 2022, yearexclude=2008 2009 2020 2021, modellist=raw ff6 q bs6 m6,ds=1, dsvar=vixbetaneg);     
      %factorzooalpha(negvixoutnocrids, vixbetaneg, 2000, 2022, yearexclude=2008 2009 2020 2021, modellist=raw ff6 q bs6 m6,ds=1, dsvar=vixbetapos);     
  
    %macro merge_with_suffix(ds1, ds2, mergedname, suffix);
    proc contents data=&ds2 out=vars(keep=name) noprint; run;

    data _null_;
        set vars end=last;
        if _n_ = 1 then call execute("data &mergedname;");
        if _n_ = 1 then call execute("merge &ds1 &ds2(rename=(");
        call execute(catx('=', name, catx('_', name, "&suffix")));
        if last then call execute("));  run;");
    run;
    %mend merge_with_suffix;
    
      data tmp1; set storage.vixouta1 storage.vixoutb1; run;
      data tmp2; set storage.vixouta2 storage.vixoutb2; drop sortname;run;
      data tmp3; set storage.vixouta3 storage.vixoutb3; drop sortname;run;
         
      %merge_with_suffix(tmp1, tmp2, merged1, s2);
      %merge_with_suffix(merged1, tmp3, merged2, s3);
    
      proc export data=merged2 outfile="&workpath/tables/update2024/Dissection/TABLE4_PANEL_A.xlsx" dbms=xlsx replace; run;

      data tmp1; set storage.posvixouta1 storage.posvixoutb1; run;
      data tmp2; set storage.posvixouta2 storage.posvixoutb2; drop sortname;run;
      data tmp3; set storage.posvixouta3 storage.posvixoutb3; drop sortname;run;
      
      %merge_with_suffix(tmp1, tmp2, merged1, s2);
      %merge_with_suffix(merged1, tmp3, merged2, s3);
   
   
      proc export data=merged2 outfile="&workpath/tables/update2024/Dissection/TABLE4_PANEL_B.xlsx" dbms=xlsx replace; run;

      data tmp1; set storage.negvixouta1 storage.negvixoutb1; run;
      data tmp2; set storage.negvixouta2 storage.negvixoutb2; drop sortname;run;
      data tmp3; set storage.negvixouta3 storage.negvixoutb3; drop sortname;run;
  
      %merge_with_suffix(tmp1, tmp2, merged1, s2);
      %merge_with_suffix(merged1, tmp3, merged2, s3);
   
   
      proc export data=merged2 outfile="&workpath/tables/update2024/Dissection/TABLE4_PANEL_C.xlsx" dbms=xlsx replace; run;
       
      data tmp1; set storage.posvixoutdsa1 storage.posvixoutdsb1; run;
      data tmp2; set storage.posvixoutdsa2 storage.posvixoutdsb2; drop sortname;run;
      data tmp3; set storage.posvixoutdsa3 storage.posvixoutdsb3; drop sortname;run;
      
      %merge_with_suffix(tmp1, tmp2, merged1, s2);
      %merge_with_suffix(merged1, tmp3, merged2, s3);
   
   
      proc export data=merged2 outfile="&workpath/tables/update2024/Dissection/TABLE4ds_PANEL_B.xlsx" dbms=xlsx replace; run;

      data tmp1; set storage.negvixoutdsa1 storage.negvixoutdsb1; run;
      data tmp2; set storage.negvixoutdsa2 storage.negvixoutdsb2; drop sortname;run;
      data tmp3; set storage.negvixoutdsa3 storage.negvixoutdsb3; drop sortname;run;
  
      %merge_with_suffix(tmp1, tmp2, merged1, s2);
      %merge_with_suffix(merged1, tmp3, merged2, s3);
   
   
      proc export data=merged2 outfile="&workpath/tables/update2024/Dissection/TABLE4ds_PANEL_C.xlsx" dbms=xlsx replace; run;

      data tmp1; set  storage.negvixoutnocrids1; run;
      data tmp2; set  storage.negvixoutnocrids2; drop sortname;run;
      data tmp3; set  storage.negvixoutnocrids3; drop sortname;run;
  
      %merge_with_suffix(tmp1, tmp2, merged1, s2);
      %merge_with_suffix(merged1, tmp3, mergedneg, s3);
   
      data tmp1; set  storage.posvixoutnocrids1; run;
      data tmp2; set  storage.posvixoutnocrids2; drop sortname;run;
      data tmp3; set  storage.posvixoutnocrids3; drop sortname;run;
  
      %merge_with_suffix(tmp1, tmp2, merged1, s2);
      %merge_with_suffix(merged1, tmp3, mergedpos, s3);
   
      data merged2; set mergedpos mergedneg; run;
      /*storage.posvixoutnyse3
      storage.negvixoutnyse3*/
      proc export data=merged2 outfile="&workpath/tables/update2024/Dissection/TABLE4ds_PANEL_D.xlsx" dbms=xlsx replace; run;
      
      
      %factorzooalpha(vixoutpvixa, vixbeta, 1986, 2000, modellist=vixp);
      %factorzooalpha(vixoutpvixb, vixbeta, 2000, 2022, modellist=vixp);
   
      data tmp1; set storage.vixoutpvixa1 storage.vixoutpvixb1; run;
      data tmp2; set storage.vixoutpvixa2 storage.vixoutpvixb2; drop sortname;run;
      data tmp3; set storage.vixoutpvixa3 storage.vixoutpvixb3; drop sortname;run;
         
      %merge_with_suffix(tmp1, tmp2, merged1, s2);
      %merge_with_suffix(merged1, tmp3, merged2, s3);
 
      proc export data=merged2 outfile="&workpath/tables/update2024/Dissection/TABLE4_PANEL_pvixfactor.xlsx" dbms=xlsx replace; run;

/*
      data tmp1; set storage.noevposvixouta1 storage.noevposvixoutb1; run;
      data tmp2; set storage.noevposvixouta2 storage.noevposvixoutb2; drop sortname;run;
      data tmp3; set storage.noevposvixouta3 storage.noevposvixoutb3; drop sortname;run;
  
      %merge_with_suffix(tmp1, tmp2, merged1, s2);
      %merge_with_suffix(merged1, tmp3, merged2, s3);
   
    
      proc export data=merged2 outfile="&workpath/tables/update2024/Dissection/TABLE4_PANEL_D.xlsx" dbms=xlsx replace; run;

      data tmp1; set storage.noevnegvixouta1 storage.noevnegvixoutb1; run;
      data tmp2; set storage.noevnegvixouta2 storage.noevnegvixoutb2; drop sortname;run;
      data tmp3; set storage.noevnegvixouta3 storage.noevnegvixoutb3; drop sortname;run;
  
      %merge_with_suffix(tmp1, tmp2, merged1, s2);
      %merge_with_suffix(merged1, tmp3, merged2, s3);
   
    
      proc export data=merged2 outfile="&workpath/tables/update2024/Dissection/TABLE4_PANEL_E.xlsx" dbms=xlsx replace; run;
 */
 
 
**************************************************************************************************************;
      %macro factorzooalphanyse(outname, sortvar, beginyear, endyear, dataname=vixbetaallstk);
      %if &beginyear=1986 %then %do;
     
  
      %portrettable_factorzoo_nyse(&sortvar, &dataname, storage.&outname.3, ng=5, keepportret=0, portretname=vixportm, 
      begindate="1Jan&beginyear"d,enddate="30Nov&endyear"d, datafilter=shrcd in (10 11) and exchcd^=3 and filterprc>=1
      and compme>me20,  
      betalist=vixbeta,longterm=6, charnw=1,nw=13, nwkernel=qs);
      %end;
      
      %else %do;
     
  
      %portrettable_factorzoo_nyse(&sortvar, &dataname, storage.&outname.3, ng=5, keepportret=1, portretname=vixportm, 
      begindate="31dec&beginyear"d,enddate="30Nov&endyear"d, datafilter=shrcd in (10 11) and exchcd^=3 and filterprc>=1
      and compme>me20,  
      betalist=vixbeta,longterm=6, charnw=1,nw=13, nwkernel=qs);
      %end;
      
      %mend factorzooalphanyse;
      
      *%factorzooalphanyse(posvixouta, vixbetapos, 1986, 2000);
      %factorzooalphanyse(posvixoutnyse, vixbetapos, 2000, 2022);     
      %factorzooalphanyse(negvixoutnyse, vixbetaneg, 2000, 2022);
      
      data merged; set
      storage.noevposvixoutb3
      storage.noevnegvixoutb3
      storage.posvixoutnocri3
      storage.negvixoutnocri3
      ;
      run;
      /*storage.posvixoutnyse3
      storage.negvixoutnyse3*/
      proc export data=merged outfile="&workpath/tables/update2024/Dissection/TABLE4_PANEL_D.xlsx" dbms=xlsx replace; run;
*******************************************************************************************************************;     
       
	%include "&workpath/macros/portrettable.sas";
	%include "&workpath/macros/portreturn.sas";
	%include "&workpath/macros/portchar.sas";     
	   
	%asymmetricvixbeta_ts(dvix, mktadjret, vixbeta, vixbetaneg, suffix=full, testmarket=1, startyear=1986, endyear=2022, vixbetadata=vixbetaallstk, istart=6, dsind=0, filters=shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3), portdata=vixportm1);
	
	*%asymmetricvixbeta_ts(dvix, mktadjret, vixbeta, vixbetaneg, suffix=full, testmarket=1, startyear=2001, endyear=2022, vixbetadata=vixbetaallstk, istart=6, dsind=0, filters=shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3), portdata=vixportm1, yearselect=not in (2008 2009));

	
	proc export data=storage.mktpredsymlm outfile="&workpath/tables/update2024/Dissection/TABLE5_PANEL_A.xlsx" dbms=xlsx replace; run;
	
	proc export data=storage.mktpredsym outfile="&workpath/tables/update2024/Dissection/TABLE5_PANEL_A1.xlsx" dbms=xlsx replace; run;
	
	proc export data=storage.mktpredasym outfile="&workpath/tables/update2024/Dissection/TABLE5_PANEL_A2.xlsx" dbms=xlsx replace; run;
		
	
	%asymmetricvixbeta_ts(dvix, mktadjret, vixbeta, vixbetaneg, suffix=full, testmarket=1, startyear=1986, endyear=2000, vixbetadata=vixbetaallstk, istart=6, dsind=0, filters=shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3), portdata=vixportm1, mktsuffix=h1);
	%asymmetricvixbeta_ts(dvix, mktadjret, vixbeta, vixbetaneg, suffix=full, testmarket=1, startyear=2001, endyear=2022, vixbetadata=vixbetaallstk, istart=6, dsind=0, filters=shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3), portdata=vixportm1, mktsuffix=h2);

	data mktpredasym;
	set storage.mktpredasymh1 storage.mktpredasymh2;
	run;
	
	proc export data=mktpredasym outfile="&workpath/tables/update2024/Dissection/TABLE5_PANEL_A3.xlsx" dbms=xlsx replace; run;

       
    *%asymmetricvixbeta_ts(dvix, ret, vixbetaneg, vixbetapos, suffix=nonas, qs=0, controls=lagmktrf, usevixshock=0, startyear=2000, endyear=2022, vixbetadata=vixbetaallstk, istart=1, dsind=1, filters=shrcd in (10 11) and filterprc>1 and compme>me20 and exchcd^=3, portdata=vixportmds1, decemberind=1);
	*%asymmetricvixbeta_ts(dvix, ret, vixbetaneg, vixbetapos, suffix=nonas, qs=0, controls=lagmktrf, usevixshock=0, startyear=2000, endyear=2022, vixbetadata=vixbetaallstk, istart=1, dsind=1, filters=shrcd in (10 11) and filterprc>1 and compme>me20, portdata=vixportmds1, decemberind=1);
	*%asymmetricvixbeta_ts(dvix, ret, vixbetaneg, vixbetapos, suffix=nonas, qs=0, controls=lagmktrf, usevixshock=0, startyear=2000, endyear=2022, vixbetadata=vixbetaallstk, istart=1, dsind=1, filters=shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3), portdata=vixportmds1, decemberind=1);
	
	*%asymmetricvixbeta_ts(dvix, ret, vixbetapos, vixbetaneg, suffix=nonas, qs=0, controls=lagmktrf, usevixshock=0, startyear=2000, endyear=2022, vixbetadata=vixbetaallstk, istart=1, dsind=1, filters=shrcd in (10 11) and filterprc>1 and compme>me20 and exchcd^=3, portdata=vixportmds1, decemberind=1);
	*%asymmetricvixbeta_ts(dvix, ret, vixbetapos, vixbetaneg, suffix=nonas, qs=0, controls=lagmktrf, usevixshock=0, startyear=2000, endyear=2022, vixbetadata=vixbetaallstk, istart=1, dsind=1, filters=shrcd in (10 11) and filterprc>1 and compme>me20, portdata=vixportmds1, decemberind=1);
	*%asymmetricvixbeta_ts(dvix, ret, vixbetapos, vixbetaneg, suffix=nonas, qs=0, controls=lagmktrf, usevixshock=0, startyear=2000, endyear=2022, vixbetadata=vixbetaallstk, istart=1, dsind=1, filters=shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3), portdata=vixportmds1, decemberind=1);
	
	
	%macro asymtsshell(starty,endy,sortvar,predvar,outname, depvar=mktadjret, controls=lagmktrf, dsvar=vixbetaneg, qs=0, dsind=0, usevixshock=0, yearfilter=not in (3000),indataname=vixbetaallstk);
	
	%if &dsind=0 %then %let portdata=vixportm1;
	%else %let portdata=vixportmds1;
	
	%if &starty=1986 %then %let decemberind=0; %else %let decemberind=1;
	
	%asymmetricvixbeta_ts(&predvar, &depvar, &sortvar, &dsvar, suffix=full, qs=&qs, controls=&controls, usevixshock=&usevixshock, startyear=&starty, endyear=&endy, vixbetadata=&indataname, istart=6, dsind=&dsind, filters=shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3) and (year(rankdate) &yearfilter), portdata=&portdata, decemberind=&decemberind);
	 
	%asymmetricvixbeta_ts(&predvar, &depvar, &sortvar, &dsvar, suffix=robust, qs=&qs, controls=&controls, usevixshock=&usevixshock, startyear=&starty, endyear=&endy, vixbetadata=&indataname, istart=6, dsind=&dsind, filters=shrcd in (10 11) and filterprc>1 and compme>me20 and (year(rankdate) &yearfilter), portdata=&portdata, decemberind=&decemberind);
	 
	%asymmetricvixbeta_ts(&predvar, &depvar, &sortvar, &dsvar, suffix=nonas, qs=&qs, controls=&controls, usevixshock=&usevixshock, startyear=&starty, endyear=&endy, vixbetadata=&indataname, istart=6, dsind=&dsind, filters=shrcd in (10 11) and filterprc>1 and compme>me20 and exchcd^=3 and (year(rankdate) &yearfilter), portdata=&portdata, decemberind=&decemberind);
	
	data storage.&outname;
	merge pred1mlongfull pred1mlongrobust(keep=coef rename=(coef=coefrob)) pred1mlongnonas(keep=coef rename=(coef=coefnonas));
	run;  
	
	%mend asymtsshell;
	
    %asymtsshell(1986, 2000, vixbeta, dvix, tsdvixhalf1, depvar=ret); 
	%asymtsshell(2000, 2022, vixbeta, dvix, tsdvixhalf2, depvar=ret); 

    %asymtsshell(2000, 2022, vixbeta, dvix, tsdvxohalf2, depvar=ret, indataname=vixbetavxo); 

	*%asymtsshell(1986, 2022, vixbetapos, dvix, tsdvixposfull);
	%asymtsshell(1986, 2000, vixbetapos, dvix, tsdvixposhalf1); 
	%asymtsshell(2000, 2022, vixbetapos, dvix, tsdvixposhalf2); 
	
	*%asymtsshell(2000, 2022, vixbetapos, dvix, tsdvixposhalf2, controls=lagmktrf evrp);  

	*%asymtsshell(1986, 2022, vixbetapos, dervol, tsdvolposfull);
	*%asymtsshell(1986, 2000, vixbetapos, dervol, tsdvolposhalf1); 
	*%asymtsshell(2000, 2022, vixbetapos, dervol, tsdvolposhalf2);
	
    *%asymtsshell(2000, 2022, vixbetapos, dervol, tsdvolposhalf2, yearfilter=not in (2008 2009 2020 2021));   
   
    *%asymtsshell(1986, 2022, vixbetapos, surprise, tssurpposfull);
	*%asymtsshell(1986, 2000, vixbetapos, surprise, tssurpposhalf1); 
	*%asymtsshell(2001, 2022, vixbetapos, surprise, tssurpposhalf2);   

	*%asymtsshell(1986, 2022, vixbetaneg, dvix, tsdvixnegfull);
	%asymtsshell(1986, 2000, vixbetaneg, dvix, tsdvixneghalf1); 
	%asymtsshell(2000, 2022, vixbetaneg, dvix, tsdvixneghalf2);   
	    
	*%asymtsshell(1986, 2022, vixbetaneg, dervol, tsdvolnegfull);
	*%asymtsshell(1986, 2000, vixbetaneg, dervol, tsdvolneghalf1); 
	*%asymtsshell(2000, 2022, vixbetaneg, dervol, tsdvolneghalf2);   
	   
	*%asymtsshell(1986, 2022, vixbetaneg, surprise, tssurpnegfull);
	*%asymtsshell(1986, 2000, vixbetaneg, surprise, tssurpneghalf1); 
	*%asymtsshell(2001, 2022, vixbetaneg, surprise, tssurpneghalf2);   


    %asymtsshell(1986, 2000, vixbetapos, dvix, tsdvixposdshalf1, dsvar=vixbetaneg, dsind=1); 
	%asymtsshell(2000, 2022, vixbetapos, dvix, tsdvixposdshalf2, dsvar=vixbetaneg, dsind=1);   
	

	%asymtsshell(2000, 2022, vixbetapos, dvix, tsdvixposdshalf2vrp,dsvar=vixbetaneg, dsind=1, controls=lagmktrf evrp);   

	%asymtsshell(2000, 2022, vixbetapos, dvix, tsdvixposdshalf2vrp,dsvar=vixbetaneg, dsind=1, controls=lagmktrf evrp);   

	 	
	*%asymtsshell(1986, 2022, vixbetapos, dervol, tsdvolposfull);
	*%asymtsshell(1986, 2000, vixbetapos, dervol, tsdvolposdshalf1,dsvar=vixbetaneg, dsind=1); 
	*%asymtsshell(2000, 2022, vixbetapos, dervol, tsdvolposdshalf2,dsvar=vixbetaneg, dsind=1);   
   
   
	*%asymtsshell(1986, 2022, vixbetaneg, dvix, tsdvixnegfull);
	%asymtsshell(1986, 2000, vixbetaneg, dvix, tsdvixnegdshalf1,dsvar=vixbetapos, dsind=1); 
	%asymtsshell(2000, 2022, vixbetaneg, dvix, tsdvixnegdshalf2,dsvar=vixbetapos, dsind=1);   
	    
	*%asymtsshell(1986, 2022, vixbetaneg, dervol, tsdvolnegfull);
	*%asymtsshell(1986, 2000, vixbetaneg, dervol, tsdvolnegdshalf1,dsvar=vixbetapos, dsind=1); 
	*%asymtsshell(2000, 2022, vixbetaneg, dervol, tsdvolnegdshalf2,dsvar=vixbetapos, dsind=1);   
    %asymtsshell(2000, 2022, vixbetapos, dvix, tsdvixposdshalf2vs,dsvar=vixbetaneg, dsind=1, usevixshock=1, depvar=ret);   
    %asymtsshell(2000, 2022, vixbetaneg, dvix, tsdvixnegdshalf2vs,dsvar=vixbetapos, dsind=1, usevixshock=1, depvar=ret);   

    %asymtsshell(2000, 2022, vixbetapos, dvix, tsdvixposdshalfnocri2, dsvar=vixbetaneg, dsind=1,  yearfilter=not in (2008 2009 2020 2021));   
   	%asymtsshell(2000, 2022, vixbetaneg, dvix, tsdvixnegdshalfnocri2, dsvar=vixbetapos, dsind=1,  yearfilter=not in (2008 2009 2020 2021));

    %asymtsshell(2000, 2022, vixbetapos, dvix, tsdvixposdshalfnocri2vrp, dsvar=vixbetaneg, dsind=1,  yearfilter=not in (2008 2009 2020 2021), controls=lagmktrf evrp);   
   	%asymtsshell(2000, 2022, vixbetaneg, dvix, tsdvixnegdshalfnocri2vrp, dsvar=vixbetapos, dsind=1,  yearfilter=not in (2008 2009 2020 2021), controls=lagmktrf evrp);
  
  
    %asymtsshell(1986, 2000, vixbetapos, dvix, tsdvixposdshalf1, dsvar=vixbetaneg, dsind=1, depvar=ret); 
	%asymtsshell(2000, 2022, vixbetapos, dvix, tsdvixposdshalf2, dsvar=vixbetaneg, dsind=1, depvar=ret);   

	%asymtsshell(2000, 2022, vixbetapos, dvix, tsdvxoposdshalf2, dsvar=vixbetaneg, dsind=1, indataname=vixbetavxo, depvar=ret);   

    %asymtsshell(2000, 2022, vixbetapos, dvix, tsdvixposdshalf2, dsvar=vixbetaneg, dsind=1, depvar=ret, controls= );   

	%asymtsshell(1986, 2000, vixbetaneg, dvix, tsdvixnegdshalf1, dsvar=vixbetapos, dsind=1, depvar=ret); 
	%asymtsshell(2000, 2022, vixbetaneg, dvix, tsdvixnegdshalf2, dsvar=vixbetapos, dsind=1, depvar=ret);   

	%asymtsshell(2000, 2022, vixbetaneg, dvix, tsdvxonegdshalf2, dsvar=vixbetapos, dsind=1, indataname=vixbetavxo, depvar=ret);   

    %asymtsshell(2000, 2022, vixbetapos, dvix, tsdvixposdshalf2vrp, dsvar=vixbetaneg, dsind=1, depvar=ret, controls=lagmktrf evrp);
    %asymtsshell(2000, 2022, vixbetapos, dvix, tsdvixposdshalf2gbvp, dsvar=vixbetaneg, dsind=1, depvar=ret, controls=vp_good vp_bad);   

    %asymtsshell(2000, 2022, vixbetapos, dvix, tsdvixposdshalf2, dsvar=vixbetaneg, dsind=1, depvar=ret, controls=evrp);   


    %asymtsshell(2000, 2022, vixbetaneg, dvix, tsdvixnegdshalf2vrp, dsvar=vixbetapos, dsind=1, depvar=ret, controls=lagmktrf evrp);   

	%asymtsshell(2000, 2022, vixbetapos, dvix, tsdvixposdshalf2vs,dsvar=vixbetaneg, dsind=1, usevixshock=1, depvar=ret);   
    %asymtsshell(2000, 2022, vixbetaneg, dvix, tsdvixnegdshalf2vs,dsvar=vixbetapos, dsind=1, usevixshock=1, depvar=ret);   

    %asymtsshell(2000, 2022, vixbetapos, dvix, tsdvixposdshalfnocri2, dsvar=vixbetaneg, dsind=1,  yearfilter=not in (2008 2009 2020 2021), depvar=ret);   
   	%asymtsshell(2000, 2022, vixbetaneg, dvix, tsdvixnegdshalfnocri2, dsvar=vixbetapos, dsind=1,  yearfilter=not in (2008 2009 2020 2021), depvar=ret);




	%asymmetricvixbeta_ts(dvix, ret, vixbetaneg, vixbetapos, suffix=robn6, qs=0, controls=lagmktrf, usevixshock=0, startyear=2000, endyear=2022, vixbetadata=vixbetaallstk, istart=1, dsind=1, filters=shrcd in (10 11) and filterprc>1 and compme>me20 , portdata=vixportmds1, decemberind=1);
	%asymmetricvixbeta_ts(dvix, ret, vixbetapos, vixbetaneg, suffix=robp6, qs=0, controls=lagmktrf, usevixshock=0, startyear=2000, endyear=2022, vixbetadata=vixbetaallstk, istart=1, dsind=1, filters=shrcd in (10 11) and filterprc>1 and compme>me20 , portdata=vixportmds1, decemberind=1);
   
   
   	%asymmetricvixbeta_ts(dvix, ret, vixbeta, vixbetaneg, suffix=robp6, qs=0, controls=lagmktrf, usevixshock=0, startyear=2000, endyear=2022, vixbetadata=vixbetaallstk, istart=1, dsind=0, filters=shrcd in (10 11) and filterprc>1 and compme>me20 , portdata=vixportm1, decemberind=1);
    %asymmetricvixbeta_ts(dvix, ret, vixbeta, vixbetaneg, suffix=robp6f2, qs=0, controls=lagmktrf, usevixshock=0, startyear=1986, endyear=2000, vixbetadata=vixbetaallstk, istart=1, dsind=0, filters=shrcd in (10 11) and filterprc>1 and compme>me20 , portdata=vixportm1, decemberind=0);
 
    proc export data=pred1mlongnonasp6(drop=ind _name_) outfile="&workpath/tables/update2024/Dissection/TABLE6_PANEL_B1.xlsx" dbms=xlsx replace; run;
    proc export data=pred1mlongnonasn6(drop=ind _name_) outfile="&workpath/tables/update2024/Dissection/TABLE6_PANEL_B2.xlsx" dbms=xlsx replace; run;
  
    proc export data=pred1mlongrobp6(drop=ind _name_) outfile="&workpath/tables/update2024/Dissection/TABLE6_PANEL_vixbetaq1.xlsx" dbms=xlsx replace; run;
    proc export data=pred1mlongrobp6f2(drop=ind _name_) outfile="&workpath/tables/update2024/Dissection/TABLE6_PANEL_vixbetaq2.xlsx" dbms=xlsx replace; run;
  
  
    %asymmetricvixbeta_ts(dvix, ret, vixbetaneg, vixbetapos, suffix=robn6f, qs=0, controls=lagmktrf evrp, usevixshock=0, startyear=1986, endyear=2000, vixbetadata=vixbetaallstk, istart=1, dsind=1, filters=shrcd in (10 11) and filterprc>1 and compme>me20 , portdata=vixportmds1, decemberind=0);
	%asymmetricvixbeta_ts(dvix, ret, vixbetapos, vixbetaneg, suffix=robp6f, qs=0, controls=lagmktrf evrp, usevixshock=0, startyear=1986, endyear=2000, vixbetadata=vixbetaallstk, istart=1, dsind=1, filters=shrcd in (10 11) and filterprc>1 and compme>me20 , portdata=vixportmds1, decemberind=0);
   

    proc export data=pred1mlongrobp6f(drop=ind _name_) outfile="&workpath/tables/update2024/Dissection/TABLE6_PANEL_C1.xlsx" dbms=xlsx replace; run;
    proc export data=pred1mlongrobn6f(drop=ind _name_) outfile="&workpath/tables/update2024/Dissection/TABLE6_PANEL_C2.xlsx" dbms=xlsx replace; run;
  
  
    %asymmetricvixbeta_ts(dvix, ret, vixbetaneg, vixbetapos, suffix=robn6sall, qs=0,  usevixshock=0, startyear=2000, endyear=2022, vixbetadata=vixbetaallstk, istart=1, dsind=1, filters=shrcd in (10 11) and filterprc>1 and compme>me20 , portdata=vixportmds1, decemberind=1, controls=lagmktrf evrp);
	%asymmetricvixbeta_ts(dvix, ret, vixbetapos, vixbetaneg, suffix=robp6sall, qs=0,  usevixshock=0, startyear=2000, endyear=2022, vixbetadata=vixbetaallstk, istart=1, dsind=1, filters=shrcd in (10 11) and filterprc>1 and compme>me20 , portdata=vixportmds1, decemberind=1, controls=lagmktrf evrp);
   
    proc export data=pred1mlongrobp6sall(drop=ind _name_) outfile="&workpath/tables/update2024/Dissection/TABLE6_PANEL_D1.xlsx" dbms=xlsx replace; run;
    proc export data=pred1mlongrobn6sall(drop=ind _name_) outfile="&workpath/tables/update2024/Dissection/TABLE6_PANEL_D2.xlsx" dbms=xlsx replace; run;
  
   
   
    %asymmetricvixbeta_ts(dvix, ret, vixbetaneg, vixbetapos, suffix=nonasn6fall, qs=0,  usevixshock=0, startyear=1986, endyear=2000, vixbetadata=vixbetaallstk, istart=1, dsind=1, filters=shrcd in (10 11) and filterprc>1 and compme>me20 and exchcd^=3, portdata=vixportmds1, decemberind=0, controls=lagmktrf evrp);
	%asymmetricvixbeta_ts(dvix, ret, vixbetapos, vixbetaneg, suffix=nonasp6fall, qs=0,  usevixshock=0, startyear=1986, endyear=2000, vixbetadata=vixbetaallstk, istart=1, dsind=1, filters=shrcd in (10 11) and filterprc>1 and compme>me20 and exchcd^=3, portdata=vixportmds1, decemberind=0, controls=lagmktrf evrp);
   
    proc export data=pred1mlongnonasp6fall(drop=ind _name_) outfile="&workpath/tables/update2024/Dissection/TABLE_APC_nasp1.xlsx" dbms=xlsx replace; run;
    proc export data=pred1mlongnonasn6fall(drop=ind _name_) outfile="&workpath/tables/update2024/Dissection/TABLE_APC_nasn1.xlsx" dbms=xlsx replace; run;

    %asymmetricvixbeta_ts(dvix, ret, vixbetaneg, vixbetapos, suffix=nonasn6sall, qs=0,  usevixshock=0, startyear=2000, endyear=2022, vixbetadata=vixbetaallstk, istart=1, dsind=1, filters=shrcd in (10 11) and filterprc>1 and compme>me20 and exchcd^=3, portdata=vixportmds1, decemberind=1, controls=lagmktrf evrp);
	%asymmetricvixbeta_ts(dvix, ret, vixbetapos, vixbetaneg, suffix=nonasp6sall, qs=0,  usevixshock=0, startyear=2000, endyear=2022, vixbetadata=vixbetaallstk, istart=1, dsind=1, filters=shrcd in (10 11) and filterprc>1 and compme>me20 and exchcd^=3, portdata=vixportmds1, decemberind=1, controls=lagmktrf evrp);
   
    proc export data=pred1mlongnonasp6sall(drop=ind _name_) outfile="&workpath/tables/update2024/Dissection/TABLE_APC_nasp2.xlsx" dbms=xlsx replace; run;
    proc export data=pred1mlongnonasn6sall(drop=ind _name_) outfile="&workpath/tables/update2024/Dissection/TABLE_APC_nasn2.xlsx" dbms=xlsx replace; run;
 
 
 
    %asymmetricvixbeta_ts(dvix, ret, vixbetaneg, vixbetapos, suffix=nonasn6fall, qs=0,  usevixshock=0, startyear=1986, endyear=2000, vixbetadata=vixbetaallstk, istart=1, dsind=1, filters=shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3), portdata=vixportmds1, decemberind=0, controls=lagmktrf evrp);
	%asymmetricvixbeta_ts(dvix, ret, vixbetapos, vixbetaneg, suffix=nonasp6fall, qs=0,  usevixshock=0, startyear=1986, endyear=2000, vixbetadata=vixbetaallstk, istart=1, dsind=1, filters=shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3), portdata=vixportmds1, decemberind=0, controls=lagmktrf evrp);
   
    proc export data=pred1mlongnonasp6fall(drop=ind _name_) outfile="&workpath/tables/update2024/Dissection/TABLE_APC_allp1.xlsx" dbms=xlsx replace; run;
    proc export data=pred1mlongnonasn6fall(drop=ind _name_) outfile="&workpath/tables/update2024/Dissection/TABLE_APC_alln1.xlsx" dbms=xlsx replace; run;

    %asymmetricvixbeta_ts(dvix, ret, vixbetaneg, vixbetapos, suffix=nonasn6sall, qs=0,  usevixshock=0, startyear=2000, endyear=2022, vixbetadata=vixbetaallstk, istart=1, dsind=1, filters=shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3), portdata=vixportmds1, decemberind=1, controls=lagmktrf evrp);
	%asymmetricvixbeta_ts(dvix, ret, vixbetapos, vixbetaneg, suffix=nonasp6sall, qs=0,  usevixshock=0, startyear=2000, endyear=2022, vixbetadata=vixbetaallstk, istart=1, dsind=1, filters=shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3), portdata=vixportmds1, decemberind=1, controls=lagmktrf evrp);
   
    proc export data=pred1mlongnonasp6sall(drop=ind _name_) outfile="&workpath/tables/update2024/Dissection/TABLE_APC_allp2.xlsx" dbms=xlsx replace; run;
    proc export data=pred1mlongnonasn6sall(drop=ind _name_) outfile="&workpath/tables/update2024/Dissection/TABLE_APC_alln2.xlsx" dbms=xlsx replace; run;
 
 
 
	%asymmetricvixbeta_ts(dvix, ret, vixbetaneg, vixbetapos, suffix=nonasn6, qs=0, controls=lagmktrf, usevixshock=0, startyear=2000, endyear=2022, vixbetadata=vixbetaallstk, istart=1, dsind=1, filters=shrcd in (10 11) and filterprc>1 and compme>me20 and year(rankdate) not in (2008 2009 2020 2021), portdata=vixportmds1, decemberind=1);
	%asymmetricvixbeta_ts(dvix, ret, vixbetapos, vixbetaneg, suffix=nonasp6, qs=0, controls=lagmktrf, usevixshock=0, startyear=2000, endyear=2022, vixbetadata=vixbetaallstk, istart=1, dsind=1, filters=shrcd in (10 11) and filterprc>1 and compme>me20 and year(rankdate) not in (2008 2009 2020 2021), portdata=vixportmds1, decemberind=1);
 
    
    data tmp;
    merge storage.tsdvixposdshalf1(drop=ind _name_) 
    storage.tsdvixposdshalf2(drop=ind _name_ paraname rename=(coef=coef2 coefrob=coefrob2 coefnonas=coefnonas2)); 
    run;
    
    proc export data=tmp outfile="&workpath/tables/update2024/Dissection/TABLE6_PANEL_A.xlsx" dbms=xlsx replace; run;
    
    /*
    data tmp;
    merge storage.tsdvolposhalf1(drop=ind _name_) 
    storage.tsdvolposhalf2(drop=ind _name_ paraname rename=(coef=coef2 coefrob=coefrob2 coefnonas=coefnonas2)); 
    run;
   
    proc export data=tmp outfile="&workpath/tables/update2024/Dissection/TABLE6_PANEL_B.xlsx" dbms=xlsx replace; run;
    */
   
    data tmp;
    merge storage.tsdvixnegdshalf1(drop=ind _name_) 
    storage.tsdvixnegdshalf2(drop=ind _name_ paraname rename=(coef=coef2 coefrob=coefrob2 coefnonas=coefnonas2)); 
    run;
    
    proc export data=tmp outfile="&workpath/tables/update2024/Dissection/TABLE6_PANEL_C.xlsx" dbms=xlsx replace; run;
    
    /*
    data tmp;
    merge storage.tsdvolneghalf1(drop=ind _name_) 
    storage.tsdvolneghalf2(drop=ind _name_ paraname rename=(coef=coef2 coefrob=coefrob2 coefnonas=coefnonas2)); 
    run;
   
    proc export data=tmp outfile="&workpath/tables/update2024/Dissection/TABLE6_PANEL_D.xlsx" dbms=xlsx replace; run;
    */

    data tmp;
    merge storage.tsdvixposdshalf1(drop=ind _name_) 
    storage.tsdvixposdshalf2(drop=ind _name_ paraname rename=(coef=coef2 coefrob=coefrob2 coefnonas=coefnonas2)); 
    run;
    
    proc export data=tmp outfile="&workpath/tables/update2024/Dissection/TABLE6_PANEL_Ads.xlsx" dbms=xlsx replace; run;
    
    /*
    data tmp;
    merge storage.tsdvolposdshalf1(drop=ind _name_) 
    storage.tsdvolposdshalf2(drop=ind _name_ paraname rename=(coef=coef2 coefrob=coefrob2 coefnonas=coefnonas2)); 
    run;
   
    proc export data=tmp outfile="&workpath/tables/update2024/Dissection/TABLE6_PANEL_Bds.xlsx" dbms=xlsx replace; run;
    */
   
    data tmp;
    merge storage.tsdvixnegdshalf1(drop=ind _name_) 
    storage.tsdvixnegdshalf2(drop=ind _name_ paraname rename=(coef=coef2 coefrob=coefrob2 coefnonas=coefnonas2)); 
    run;
    
    proc export data=tmp outfile="&workpath/tables/update2024/Dissection/TABLE6_PANEL_Cds.xlsx" dbms=xlsx replace; run;
    
    
    data tmp; set
    storage.tsdvixposdshalf2vs(drop=ind _name_ where=(paraname in ("dvix" "dvixn"))) 
    storage.tsdvixnegdshalf2vs(drop=ind _name_ where=(paraname in ("dvix" "dvixn")));
    run;
    
    proc export data=tmp outfile="&workpath/tables/update2024/Dissection/TABLE6_PANEL_D.xlsx" dbms=xlsx replace; run;

    /*
    data tmp;
    merge storage.tsdvolnegdshalf1(drop=ind _name_) 
    storage.tsdvolnegdshalf2(drop=ind _name_ paraname rename=(coef=coef2 coefrob=coefrob2 coefnonas=coefnonas2)); 
    run;
   
    proc export data=tmp outfile="&workpath/tables/update2024/Dissection/TABLE6_PANEL_Dds.xlsx" dbms=xlsx replace; run;
    */

    data tmp; set
    storage.tsdvixposdshalfnocri2(drop=ind _name_ where=(paraname in ("dvix" "dvixn"))) 
    storage.tsdvixnegdshalfnocri2(drop=ind _name_ where=(paraname in ("dvix" "dvixn")));
    run;
    
    proc export data=tmp outfile="&workpath/tables/update2024/Dissection/TABLE6_PANEL_E.xlsx" dbms=xlsx replace; run;


    
    data tmp; set
    storage.tsdvixposdshalf2vrp(drop=ind _name_ where=(paraname in ("dvix" "dvixn" "evrp"))) 
    storage.tsdvixnegdshalf2vrp(drop=ind _name_ where=(paraname in ("dvix" "dvixn" "evrp")));
    run;
 
    proc export data=tmp outfile="&workpath/tables/update2024/Dissection/TABLE6_PANEL_F.xlsx" dbms=xlsx replace; run;
    

    data tmp; set
    storage.tsdvixhalf1(drop=ind _name_ ) 
    storage.tsdvixhalf2(drop=ind _name_ );
    run;
    
    proc export data=tmp outfile="&workpath/tables/update2024/Dissection/TABLE6_PANEL_G.xlsx" dbms=xlsx replace; run;


    %asymtsshell(2000, 2022, vixbetapos, dvix, tsdvixposdshalf2mc, dsvar=vixbetaneg, dsind=1, depvar=ret, controls=lagmktrf tchi shtint tby lty tms pce crdstd i_k accrul gpce eqis);   
    %asymtsshell(2000, 2022, vixbetaneg, dvix, tsdvixnegdshalf2mc, dsvar=vixbetapos, dsind=1, depvar=ret, controls=lagmktrf tchi shtint tby lty tms pce crdstd i_k accrul gpce eqis);   
  
  
    data tmp; set
    storage.tsdvixposdshalf2mc(drop=ind _name_ ) 
    storage.tsdvixnegdshalf2mc(drop=ind _name_ );
    run;
    
    proc export data=tmp outfile="&workpath/tables/update2024/Dissection/TABLE6_PANEL_H.xlsx" dbms=xlsx replace; run;

    data tmp; set
    storage.tsdvxoposdshalf2
    storage.tsdvxonegdshalf2;
    run;
    
    proc export data=tmp outfile="&workpath/tables/update2024/Dissection/TABLE6_PANEL_VXO.xlsx" dbms=xlsx replace; run;

********************************************************************************************************;
**************************************** CRS Regressions ***********************************************;

%crs_regressions;
proc export data=storage.fullcrstable outfile="&workpath/tables/update2024/Dissection/TABLE10.xlsx" dbms=xlsx replace; run;



********************************************************************************************************;
**************************************** Real Options     **********************************************;
   
   data fundamentals;
   length exchname $13;
   set storage.annualfundamentals;
   where fyear>=1986 and shrcd in (10 11) and exchcd in (1 2 3) and not missing(lagat); 
      if missing(xrd) then xrd=0;
      if exchcd=3 then exchname="Nasdaq"; else exchname="NYSE and AMEX";   
       label exchname ="Exchange Name";
   if exchcd=3 
      then grouplinepattern = 20 ;  /* dashed */
      else grouplinepattern =  1 ;  /* solid */
   run;
  
 
   proc sort data=fundamentals; by exchname fyear; run;
   proc means data=fundamentals noprint; by exchname fyear; 
    var lagat xrd; output out=tmp1  sum(lagat)=at sum(xrd)=xrd; run;
   data tmp1; set tmp1; rd=xrd/at; if exchname="Nasdaq"
      then grouplinepattern = 20 ;  /* dashed */
      else grouplinepattern =  1 ;  /* solid */run;
   
    proc export data=tmp1 outfile="&workpath/tables/update2024/Dissection/TABLE7.xlsx" dbms=xlsx replace; run;

   ods graphics / reset=all noborder imagename="RDplot" imagefmt=png; /* Set image name and format */
   ods listing gpath="&workpath/tables/update2024/Dissection/"; /* Set the output folder */

   proc sgplot data=tmp1(where=(fyear<2023));

    series x=fyear y=rd / group=exchname 
                          lineattrs=(thickness=3px)  groupLP = grouplinepattern;
    
    keylegend / title="Exchange Name" noborder;
    xaxis label="Year";
    yaxis label="R&D Expenses/Total Assets" valuesformat=percent.;
   run;
  
   ods listing close;
   
   
	data vixdatardfilter; 
	set storage.vixbetaallstk;
	if month(rankdate)<=6 then year=year(rankdate)-2; else year=year(rankdate)-1;
	run;
	
	proc sql;
	create table vixdatardfilter
	as select a.*,  b.rd
	from vixdatardfilter a left join storage.annualfundamentals b 
	on a.permno=b.permno
	and a.year=b.fyear;
	quit;

   data vixdatardfilter;
   set vixdatardfilter;
   where shrcd in (10 11) and  compme>me20 and filterprc>1;
   if missing(rd) then rd=0;
   run;
   
   proc sort data=vixdatardfilter; by rankdate; run;
   
   data tmp1; set vixdatardfilter; where rd>0; run;
   proc rank data=tmp1 out=tmp1 groups=2;
   by rankdate;
   var rd;
   ranks rdrank;
   run;
   data tmp1; set tmp1; rdrank=rdrank+2; run;
   data tmp2; set vixdatardfilter; where rd=0; rdrank=1; run;
   data storage.vixdatardfilter;
   set tmp1 tmp2; 
   run;
   
   proc sort data=storage.vixdatardfilter; by rankdate; run;
   proc means data=storage.vixdatardfilter(where=(exchcd=3 and 2001<=year(rankdate)<=2022)) noprint; by rankdate; var vixbeta; output out=tmp; run;
   proc means data=tmp; run; *1320;
   proc means data=storage.vixdatardfilter(where=(rdrank=3 and 2001<=year(rankdate)<=2022)) noprint; by rankdate; var vixbeta; output out=tmp; run;
   proc means data=tmp; run; *365;
   
   data storage.vixdatardfilter;
   set storage.vixdatardfilter;
   where rdrank<3;
   run;
   
   %factorzooalpha(vixoutrdb, vixbeta, 2000, 2022, dataname=vixdatardfilter, modellist=raw ff6 q bs6 m6);
   %factorzooalpha(vixposoutrdb, vixbetapos, 2000, 2022, dataname=vixdatardfilter, modellist=raw ff6 q bs6 m6);
   %factorzooalpha(vixnegoutrdb, vixbetaneg, 2000, 2022, dataname=vixdatardfilter, modellist=raw ff6 q bs6 m6);

   %factorzooalpha(vixposoutrdbfh, vixbetapos, 1986, 2000, dataname=vixdatardfilter, modellist=raw ff6 q bs6 m6);
   %factorzooalpha(vixnegoutrdbfh, vixbetaneg, 1986, 2000, dataname=vixdatardfilter, modellist=raw ff6 q bs6 m6);
 
   data tmp; set  storage.vixposoutrdb1 storage.vixnegoutrdb1; run;
   proc export data=tmp outfile="&workpath/tables/update2024/Dissection/TABLE7_PANEL_A.xlsx" dbms=xlsx replace; run;
   data tmp; set  storage.vixposoutrdbfh1 storage.vixnegoutrdbfh1; run;
   proc export data=tmp outfile="&workpath/tables/update2024/Dissection/TABLE7_PANEL_B.xlsx" dbms=xlsx replace; run;
*********************************** Real Options (END) *************************************;

     %vixfactor(&g_beginyear, &g_endyear,switchdate=7jan2021);
     %vixbeta_allstock(&g_beginyear, &g_endyear,name=vxo);
     
     
      %let repfilter=shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3); 
      %let repdsffilter=shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3);      
      %let g_suffix=full;
  
      %makereptable(fullsecondvxo, 2000, 2022, &repfilter, &repdsffilter, &g_suffix, indataname=vixbetavxo,robustfvixb=0);
    
      %let repfilter= shrcd in (10 11) and  compme>me20 and filterprc>1; 
      %let repdsffilter= shrcd in (10 11);      
      %let g_suffix=robust;
     
      %makereptable(robustsecondvxo, 2000, 2022, &repfilter, &repdsffilter, &g_suffix, indataname=vixbetavxo,robustfvixb=0);
 
      %let repfilter= shrcd in (10 11) and  compme>me20 and filterprc>1 and exchcd^=3; 
      %let repdsffilter= shrcd in (10 11) and exchcd^=3;      
      %let g_suffix=robustnas;
  
      %makereptable(nonassecondvxo, 2000, 2022, &repfilter, &repdsffilter, &g_suffix, indataname=vixbetavxo,robustfvixb=0);
      
      
      proc transpose data=storage.fullsecond out=tmp1;run;
      proc transpose data=storage.robustsecondvxo out=tmp2;run;
      proc transpose data=storage.nonassecondvxo out=tmp3;run;
      
      data tmp1; set tmp1; keep _name_ col1 col8 col9  col12 col13 col14; run;
      data tmp2; set tmp2; keep  col1 col8 col9  col12 col13 col14; run;
      data tmp3; set tmp3; keep  col1 col8 col9  col12 col13 col14; run;
      data tmp; merge tmp1 
      tmp2(rename=(col1=col1b col8=col8b col9=col9b col12=col12b col13=col13b col14=col14b))
      tmp3(rename=(col1=col1c col8=col8c col9=col9c col12=col12c col13=col13c col14=col14c)); run;
      proc export data=tmp outfile="&workpath/tables/update2024/Dissection/TABLE2_PANEL_VXO.xlsx" dbms=xlsx replace; run;

**************************************************************************************************************;
  