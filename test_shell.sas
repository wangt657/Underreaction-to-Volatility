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
       %include "&workpath/macros/portrettable_factorzoo_twotime.sas";
       %include "&workpath/macros/portreturn_factorzoo_twotime.sas";
     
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
      
      %vixfactor(&g_beginyear, &g_endyear,switchdate=7jan2021);
        
        
      %let repfilter= shrcd in (10 11) and  compme>me20 and filterprc>1; 
      %let repdsffilter= shrcd in (10 11);      
      %let g_suffix=robust;
     
      %makereptable(robustsecondvxo, 2000, 2022, &repfilter, &repdsffilter, &g_suffix, indataname=vixbetavxo,formfvixbeta=1, robustfvixb=0);
 
      %let repfilter= shrcd in (10 11) and  compme>me20 and filterprc>1 and exchcd^=3; 
      %let repdsffilter= shrcd in (10 11) and exchcd^=3;      
      %let g_suffix=robustnas;
  
      %makereptable(nonassecondvxo, 2000, 2022, &repfilter, &repdsffilter, &g_suffix, indataname=vixbetavxo,formfvixbeta=1, robustfvixb=0);
  
  
      proc transpose data=storage.fullsecond out=tmp1;run;
      proc transpose data=storage.robustsecondvxo out=tmp2;run;
      proc transpose data=storage.nonassecondvxo out=tmp3;run;
      data tmp1; set tmp1; keep _name_ col1 col8 col9  col12 col13 col14; run;
      data tmp2; set tmp2; keep  col1 col8 col9  col12 col13 col14; run;
      data tmp3; set tmp3; keep  col1 col8 col9  col12 col13 col14; run;
      data tmp; 
      merge tmp1 tmp2(rename=(col1=col1b col8=col8b col9=col9b col12=col12b col13=col13b col14=col14b))
      tmp3(rename=(col1=col1c col8=col8c col9=col9c col12=col12c col13=col13c col14=col14c));
      run;
      proc export data=tmp outfile="&workpath/tables/update2024/Dissection/TABLE1_PANEL_VXO.xlsx" dbms=xlsx replace; run;

      
      %let repfilter=shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3); 
      %let repdsffilter=shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3);      

      %makedsasymtable(fullsecond, 2000, 2022, &repfilter, &repdsffilter,indataname=vixbetavxo);
  
      %let repfilter= shrcd in (10 11) and  compme>me20 and filterprc>1 and exchcd^=3; 
      %let repdsffilter= shrcd in (10 11) and exchcd^=3;   
    
      %makedsasymtable(nonassecond, 2000, 2022, &repfilter, &repdsffilter,indataname=vixbetavxo);
  
      %let repfilter= shrcd in (10 11) and  compme>me20 and filterprc>1; 
      %let repdsffilter= shrcd in (10 11);   
    
      %makedsasymtable(robustsecond, 2000, 2022, &repfilter, &repdsffilter,indataname=vixbetavxo);
 
 
      proc transpose data=storage.fullsecondposds out=fullsecondpos;run;
      proc transpose data=storage.robustsecondposds out=robustsecondpos;run;
      proc transpose data=storage.nonassecondposds out=nonassecondpos;run;
      
      proc transpose data=storage.fullsecondnegds out=fullsecondneg;run;
      proc transpose data=storage.robustsecondnegds out=robustsecondneg;run;
      proc transpose data=storage.nonassecondnegds out=nonassecondneg;run;
 
      data tmpsecond;
      merge fullsecondpos(keep=COL1 rename=(COL1=fullp)) fullsecondneg(keep=COL1  rename=(COL1=fulln))
      robustsecondpos(keep=COL1 rename=(COL1=robustp)) robustsecondneg(keep=COL1  rename=(COL1=robustn))
      nonassecondpos(keep=COL1 rename=(COL1=nonasp))  nonassecondneg(keep=COL1  rename=(COL1=nonasn));
      run;
      
      proc export data=tmpsecond outfile="&workpath/tables/update2024/Dissection/TABLE3_PANEL_VXO.xlsx" dbms=xlsx replace; run;

   