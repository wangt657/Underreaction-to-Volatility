       libname storage '/scratch/ou/wangtong';
    
       %global workpath g_beginyear g_endyear;
       %let workpath=/home/ou/wangt657/Underreaction to volatility;
          
       %let g_beginyear=1986;
       %let g_endyear=2023;
       
       
       
       %include "&workpath/macros/readdata.sas";
       %include "&workpath/macros/vixfactor.sas";
       %include "&workpath/experiments/rvbeta_ar.sas";
       %include "&workpath/experiments/bvbeta_ar.sas";
       %include "&workpath/experiments/vixbeta_ar.sas";
       %include "&workpath/experiments/vixbeta_ar_qtr.sas";

       %include "&workpath/experiments/vixbeta_har.sas";
       %include "&workpath/experiments/vixbeta_har_qtr.sas";
       /*%rvbeta_ar(&g_beginyear, &g_endyear);
      %vixbeta_ar(1992, &g_endyear);
      %vixbeta_har(1992, &g_endyear);
    
      
      %vixbeta_har_qtr(1992, &g_endyear);
     
     
      %vixbeta_ar(1992, &g_endyear);*/
         
      %rvbeta_ar(&g_beginyear, &g_endyear);
      
      
