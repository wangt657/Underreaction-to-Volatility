       libname storage '/scratch/ou/wangtong';
    
       %global workpath g_beginyear g_endyear;
       %let workpath=/home/ou/wangt657/Public/Underreaction to volatility;
          
       %let g_beginyear=1986;
       %let g_endyear=2022;
       
       
       %include "&workpath/macros/readdata.sas";
       %include "&workpath/macros/vixfactor.sas";
       
       %include "&workpath/macros/vixbeta_allstock.sas";
       %include "&workpath/macros/fvixbeta.sas";
       %include "&workpath/macros/fundamentals_annual.sas";
       
       %include "&workpath/experiments/portrettable_test.sas";
       %include "&workpath/experiments/portreturn_test.sas";
       %include "&workpath/experiments/portchar_test.sas";
       
       %include "&workpath/macros/portrettable_factorzoo.sas";
       %include "&workpath/macros/portreturn_factorzoo.sas";
       
       %include "&workpath/macros/ffmebe.sas";
       %include "&workpath/macros/postform_portbeta.sas";
       %include "&workpath/macros/fvix.sas";
       %include "&workpath/macros/stockreturns.sas";
       %include "&workpath/macros/stockreturnsndl.sas";
       
       %include "&workpath/macros/asymmetricvixbeta_ts.sas";
       %include "/home/ou/wangt657/mymacros/regression.sas";
       %include "&workpath/macros/portfolio_indepsorts.sas";

       %include "&workpath/macros/vixportsubperiod_v2.sas";
       %include "&workpath/macros/winsor.sas";
       %include "&workpath/macros/crsreg.sas";
       %include "&workpath/macros/crs_regressions_v2.sas";
       %include "&workpath/macros/expfridays.sas";
       %include "&workpath/macros/spxstraddlereturn.sas";


       %include "&workpath/macros/Deltahedgedstraddle.sas";
       %include "&workpath/macros/oexstraddles.sas";
       %include "&workpath/macros/sp100dataprepare.sas";
       %include "&workpath/macros/oexAMoption_pre96.sas";
       
       %include  "&workpath/macros/portfolio_analysis.sas";
  
  
      %let repfilter=shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3); 
      %let repdsffilter=shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3);      
      %let g_suffix=full;
  
        
      %postform_portbeta(Day,vixholdbeta,keepport=1, betadata=vixbetaallstk, portname=vixportd&g_suffix, START=1jan&g_beginyear,
      END=31dec&g_endyear, filters=&repfilter, dsffilters=&repdsffilter);     
      %fvix(calbeta=0,endyear=&g_endyear,vintage=&g_endyear,portnamedaily=vixportd&g_suffix, suffix=&g_suffix);
      %fvixbeta(&g_beginyear, &g_endyear, &g_suffix);
      
      %makereptable(fullfirst, 1986, 2000, &repfilter, &repdsffilter, &g_suffix, msfname=msfretndl);
   
   