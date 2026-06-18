       libname storage '/scratch/ou/wangtong';
       libname mydata '/home/ou/wangt657/data';

       %global workpath g_beginyear g_endyear;
       %let workpath=/home/ou/wangt657/Underreaction to volatility;
          
       %let g_beginyear=1986;
       %let g_endyear=2025;
             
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
       %include "&workpath/macros/addtospxprc.sas";
       %include "&workpath/macros/Table Maker.sas";
       %include "&workpath/macros/Create_Bayesian_Data.sas";
       %include "&workpath/macros/Vixbeta_Decompose.sas";
       %include "&workpath/macros/VIX_Decompose_OwnData.sas";
       %include "&workpath/macros/LTV_beta.sas";
       
       
     /* Upload spxprc, sp100, oexprice, spx_oex_2324, correlations_june, correlations_march */
    
      /*%readdata;*/      
      %stockreturns(0, 1, &g_beginyear, &g_endyear,stkfilters=exchcd in (1 2 3));   
      
      /*
      %vixfactor(&g_beginyear, &g_endyear);  
      %fundamentals_annual(1974,&g_endyear);
      %readfactorzoo;
      %ffmebe(&g_endyear);
      %vixbeta_allstock(&g_beginyear, &g_endyear);
     
      %stockreturnsndl(0, 1, &g_beginyear, &g_endyear,stkfilters=exchcd in (1 2 3)); 
      %suefinal; 
      %dvixmonthly;
    */
     /*
      %addtospxprc;
      %spxstraddlereturn;
      %deltahedgedstraddle;
      %sp100dataprepare;*/
      /*run qsub oexoption.sh under Underreaction to Volatility/Python folder, then run the function below.*/
     /* %oexamoption_pre96;
      %oexstraddles;
      */
     /* 
      %let repfilter=shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3); 
      %let repdsffilter=shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3);      
      %let g_suffix=full;
  
        
      %postform_portbeta(Day,vixholdbeta,keepport=1, betadata=vixbetaallstk, portname=vixportd&g_suffix, START=1jan&g_beginyear,
      END=31dec&g_endyear, filters=&repfilter, dsffilters=&repdsffilter);     
      %fvix(calbeta=0,endyear=&g_endyear,vintage=&g_endyear,portnamedaily=vixportd&g_suffix);
      %fvixbeta(&g_beginyear, &g_endyear, &g_suffix);
 
      %makereptable(fullfirst, 1986, 2000, &repfilter, &repdsffilter, &g_suffix, msfname=msfretndl, robustfvixb=0);
      %makereptable(fullsecond, 2000, 2023, &repfilter, &repdsffilter, &g_suffix, robustfvixb=0);
      
      
      %let repfilter= shrcd in (10 11) and  compme>me20 and filterprc>1; 
      %let repdsffilter= shrcd in (10 11);      
      %let g_suffix=robust;
  
        
      %postform_portbeta(Day,vixholdbeta,keepport=1,betadata=vixbetaallstk, portname=vixportd&g_suffix,START=1jan&g_beginyear,
      END=31dec&g_endyear, filters=&repfilter, dsffilters=&repdsffilter);     
      %fvix(calbeta=0,endyear=&g_endyear,vintage=&g_endyear,portnamedaily=vixportd&g_suffix);
      %fvixbeta(&g_beginyear, &g_endyear, &g_suffix);
      
      
      %makereptable(robustfirst, 1986, 2000, &repfilter, &repdsffilter, &g_suffix, robustfvixb=0);
      %makereptable(robustsecond, 2000, 2023, &repfilter, &repdsffilter, &g_suffix, robustfvixb=0);
 
 
      %let repfilter= shrcd in (10 11) and  compme>me20 and filterprc>1 and exchcd^=3; 
      %let repdsffilter= shrcd in (10 11) and exchcd^=3;      
      %let g_suffix=robustnas;
  
        
      %postform_portbeta(Day,vixholdbeta,keepport=1,betadata=vixbetaallstk, portname=vixportd&g_suffix,START=1jan&g_beginyear,
      END=31dec&g_endyear, filters=&repfilter, dsffilters=&repdsffilter);     
      %fvix(calbeta=0,endyear=&g_endyear,vintage=&g_endyear,portnamedaily=vixportd&g_suffix);
      %fvixbeta(&g_beginyear, &g_endyear, &g_suffix);
      
      
      %makereptable(nonasfirst, 1986, 2000, &repfilter, &repdsffilter, &g_suffix, robustfvixb=0);
      %makereptable(nonassecond, 2000, 2023, &repfilter, &repdsffilter, &g_suffix, robustfvixb=0);
      
      
      
      %optionsummary;
      
     
      %factorzooalpha(vixouta, vixbeta, 1986, 2000);
      %factorzooalpha(vixoutb, vixbeta, 2000, 2023);
  
      */
     
    /* 
      %let repfilter=shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3); 
      %let repdsffilter=shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3);      
 
      %makedsasymtable(fullfirst, 1986, 2000, &repfilter, &repdsffilter);
      %makedsasymtable(fullsecond, 2000, 2023, &repfilter, &repdsffilter);
   
 
      %let repfilter= shrcd in (10 11) and  compme>me20 and filterprc>1 and exchcd^=3; 
      %let repdsffilter= shrcd in (10 11) and exchcd^=3;   
    
      %makedsasymtable(nonasfirst, 1986, 2000, &repfilter, &repdsffilter);
      %makedsasymtable(nonassecond, 2000, 2023, &repfilter, &repdsffilter);
  
      %let repfilter= shrcd in (10 11) and  compme>me20 and filterprc>1; 
      %let repdsffilter= shrcd in (10 11);   
    
      %makedsasymtable(robustfirst, 1986, 2000, &repfilter, &repdsffilter);
      %makedsasymtable(robustsecond, 2000, 2023, &repfilter, &repdsffilter);
 

      %factorzooalpha(posvixoutdsa, vixbetapos, 1986, 2000, ds=1, dsvar=vixbetaneg);     
      %factorzooalpha(posvixoutdsb, vixbetapos, 2000, 2023, ds=1, dsvar=vixbetaneg);  
   
      %factorzooalpha(negvixoutdsa, vixbetaneg, 1986, 2000, ds=1, dsvar=vixbetapos);
      %factorzooalpha(negvixoutdsb, vixbetaneg, 2000, 2023, ds=1, dsvar=vixbetapos);
 
      %factorzooalpha(vixoutdsposa, vixbeta, 1986, 2000, ds=1, dsvar=vixbetapos);
      %factorzooalpha(vixoutdsposb, vixbeta, 2000, 2023, ds=1, dsvar=vixbetapos);

      %factorzooalpha(posvixoutnocrids, vixbetapos, 2000, 2023, yearexclude=2008 2009 2020 2021, modellist=raw ff6 q bs6 m6,ds=1, dsvar=vixbetaneg);     
      %factorzooalpha(negvixoutnocrids, vixbetaneg, 2000, 2023, yearexclude=2008 2009 2020 2021, modellist=raw ff6 q bs6 m6,ds=1, dsvar=vixbetapos);     


	  %asymtsshell(1986, 2000, vixbetapos, dvix, tsdvixposdshalf1, depvar=ret, dsvar=vixbetaneg, dsind=1); 
	  %asymtsshell(2000, 2023, vixbetapos, dvix, tsdvixposdshalf2, depvar=ret, dsvar=vixbetaneg, dsind=1);   

	  %asymtsshell(1986, 2000, vixbetaneg, dvix, tsdvixnegdshalf1, depvar=ret, dsvar=vixbetapos, dsind=1); 
	  %asymtsshell(2000, 2023, vixbetaneg, dvix, tsdvixnegdshalf2, depvar=ret, dsvar=vixbetapos, dsind=1);   


  	  %asymtsshell(2000, 2023, vixbetapos, dvix, tsdvixposdshalf2mc, dsvar=vixbetaneg, dsind=1, depvar=ret, controls=lagmktrf evrp tchi shtint tby lty tms pce crdstd i_k accrul gpce eqis);   
 	  %asymtsshell(2000, 2023, vixbetaneg, dvix, tsdvixnegdshalf2mc, dsvar=vixbetapos, dsind=1, depvar=ret, controls=lagmktrf evrp tchi shtint tby lty tms pce crdstd i_k accrul gpce eqis);   

	  %asymtsshell(2000, 2023, vixbetapos, dvix, tsdvixposdshalf2vs,dsvar=vixbetaneg, dsind=1, usevixshock=1, depvar=ret);   
      %asymtsshell(2000, 2023, vixbetaneg, dvix, tsdvixnegdshalf2vs,dsvar=vixbetapos, dsind=1, usevixshock=1, depvar=ret);   

*/
/*

	%include "&workpath/macros/portrettable.sas";
	%include "&workpath/macros/portreturn.sas";
	%include "&workpath/macros/portchar.sas";     
	   
	
	  %asymmetricvixbeta_ts(dvix, mktadjret, vixbeta, vixbetaneg, suffix=full, testmarket=1, startyear=1986, endyear=2023, vixbetadata=vixbetaallstk, istart=6, dsind=0, filters=shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3), portdata=vixportm1);
	
	
      proc export data=storage.mktpredsymlm outfile="&workpath/tables/update2024/Dissection/TABLE5_PANEL_A.xlsx" dbms=xlsx replace; run;
	
   	  proc export data=storage.mktpredsym outfile="&workpath/tables/update2024/Dissection/TABLE5_PANEL_A1.xlsx" dbms=xlsx replace; run;
	
	  proc export data=storage.mktpredasym outfile="&workpath/tables/update2024/Dissection/TABLE5_PANEL_A2.xlsx" dbms=xlsx replace; run;
		
	
	  %asymmetricvixbeta_ts(dvix, mktadjret, vixbeta, vixbetaneg, suffix=full, testmarket=1, startyear=1986, endyear=2000, vixbetadata=vixbetaallstk, istart=6, dsind=0, filters=shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3), portdata=vixportm1, mktsuffix=h1);
	  %asymmetricvixbeta_ts(dvix, mktadjret, vixbeta, vixbetaneg, suffix=full, testmarket=1, startyear=2001, endyear=2023, vixbetadata=vixbetaallstk, istart=6, dsind=0, filters=shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3), portdata=vixportm1, mktsuffix=h2);

	 data mktpredasym;
	 set storage.mktpredasymh1 storage.mktpredasymh2;
	 run;
	
	 proc export data=mktpredasym outfile="&workpath/tables/update2024/Dissection/TABLE5_PANEL_A3.xlsx" dbms=xlsx replace; run;

     %create_bayesian_data;*/
     /*Run Calculate Change in CE Jupyter Notebook*/
    /*
     %Vix_Decompose;
     %Vixbeta_Decompose(2004, 2023, inputdata=vixcomponents_med, suffix=med);
     %Vixbeta_Decompose(2004, 2023, inputdata=vixcomponents);
      %ltv_beta(&g_beginyear, &g_endyear);
    
    
    
      %asymtsshell(1986, 2000, vixbetapos, dvix, tsdvixposdshalf1, controls=lagmktrf evrp, depvar=ret, dsvar=vixbetaneg, dsind=1); 
	  %asymtsshell(2000, 2023, vixbetapos, dvix, tsdvixposdshalf2, controls=lagmktrf evrp, depvar=ret, dsvar=vixbetaneg, dsind=1);   

    
    */
    
    