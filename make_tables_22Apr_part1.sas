       libname storage '/scratch/ou/wangtong';
       libname mydata '/home/ou/wangt657/data';

       %global workpath g_beginyear g_endyear;
       %let workpath=/home/ou/wangt657/Underreaction to volatility;
          
       %let g_beginyear=1986;
       %let g_endyear=2022;
         
       %include "&workpath/macros/readdata.sas";
       %include "&workpath/macros/vixfactor.sas";
       %include "&workpath/macros/vixbeta.sas";
       %include "&workpath/macros/garch_beta.sas";
       %include "&workpath/macros/vixbeta_daily1y.sas";
       %include "&workpath/macros/vixbeta_monthlyall.sas";
      
       %include "&workpath/macros/stockreturns.sas";
       
       %include "&workpath/macros/getspxdata.sas";
       %include "&workpath/macros/expfridays.sas";
       %include "&workpath/macros/spxstraddlereturn.sas";
       
       %include "&workpath/macros/dvixmonthly.sas";
       %include "&workpath/macros/forecastrv.sas";
       %include "&workpath/macros/winsor.sas";
       %include "&workpath/macros/fundamentals_annual.sas";
       %include "&workpath/macros/ivol.sas";
       %include "&workpath/macros/crs control variables.sas";
      
       %include "&workpath/macros/welchbeta.sas";
       %include "&workpath/macros/skewness.sas";
       %include "&workpath/macros/predictskewness.sas";
       %include "&workpath/macros/get_cols.sas";     
       
       %include "&workpath/macros/addvarstovixbeta.sas";
       %include "&workpath/macros/welchivol.sas";
       
       %include "&workpath/macros/generatepatents.sas";
       %include '/home/ou/wangt657/mymacros/suefinal.sas';
       %include "&workpath/macros/oibregressions.sas";
       %include "&workpath/macros/event_windows.sas";
       %include "&workpath/macros/vixbetawinsor.sas";
       *upload:  impact1 polygon_stats spxprc all 4 files in patent/upload folder;
       
       %vixbetawinsor(1986, 2022); 
       
       %welchbeta(startyear=2022, endyear=2022);
       %readdata;
       %vixfactor(&g_beginyear, &g_endyear);   
       %vixbeta(&g_beginyear, &g_endyear);    
       %stockreturns(0, 1, &g_beginyear, &g_endyear);       
       %fundamentals_annual(1984);
       %spxstraddlereturn;
       %dvixmonthly;
       %forecastrv;
       %suefinal;       
       %vixbetanoevent;
       %taqoibbetas;     
       %generatepatents;       
       %welchivol(1985,&g_endyear);
       %ivol(1985);
       %skewness(1976, &g_endyear);
       %predictskewness(&g_endyear);
       %crscontrols(1985);