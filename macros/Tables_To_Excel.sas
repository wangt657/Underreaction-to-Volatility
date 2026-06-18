      libname storage '/scratch/ou/wangtong';
      %let workpath=/home/ou/wangt657/Underreaction to volatility;
      %let tablefolder=update2026/Bayesian;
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
 
      
      proc transpose data=storage.fullfirst out=tmp;run;
      proc export data=tmp outfile="&workpath/tables/&tablefolder/TABLE1_PANEL_A.xlsx" dbms=xlsx replace; run;



      proc transpose data=storage.robustfirst out=tmp1;run;
      proc transpose data=storage.nonasfirst out=tmp2;run;
      data tmp1; set tmp1; keep _name_ col1 col8 col9  col12 col13 col14 col15 col16; run;
      data tmp2; set tmp2; keep  col1 col8 col9  col12 col13 col14  col15 col16; run;
      data tmp; merge tmp1 
      tmp2(rename=(col1=col1b col8=col8b col9=col9b col12=col12b col13=col13b col14=col14b col15=col15b col16=col16b)); run;
      proc export data=tmp outfile="&workpath/tables/&tablefolder/TABLE1_PANEL_B.xlsx" dbms=xlsx replace; run;
      
      
      
      
      proc transpose data=storage.fullsecond out=tmp;run;
      proc export data=tmp outfile="&workpath/tables/&tablefolder/TABLE3_PANEL_A.xlsx" dbms=xlsx replace; run;

      proc transpose data=storage.robustsecond out=tmp1;run;
      proc transpose data=storage.nonassecond out=tmp2;run;
      data tmp1; set tmp1; keep _name_ col1 col8 col9  col12 col13 col14 col15 col16; run;
      data tmp2; set tmp2; keep  col1 col8 col9  col12 col13 col14 col15 col16; run;
      data tmp; merge tmp1 tmp2(rename=(col1=col1b col8=col8b col9=col9b col12=col12b col13=col13b col14=col14b col15=col15b col16=col16b)); run;
      proc export data=tmp outfile="&workpath/tables/&tablefolder/TABLE3_PANEL_B.xlsx" dbms=xlsx replace; run;
  
 
   
      data tmp1; set storage.vixouta1 storage.vixoutb1; run;
      data tmp2; set storage.vixouta2 storage.vixoutb2; drop sortname;run;
      data tmp3; set storage.vixouta3 storage.vixoutb3; drop sortname;run;
         
      %merge_with_suffix(tmp1, tmp2, merged1, s2);
      %merge_with_suffix(merged1, tmp3, merged2, s3);
      /*s2, s3 refer to the robust and nonas sample, first row in the xlsx is ahxz sample, second row is post ahxz*/
      proc export data=merged2 outfile="&workpath/tables/&tablefolder/TABLE2&4_PANEL_A.xlsx"
      dbms=xlsx replace; run;


 
      proc export data=storage.postvixloadings 
	  outfile="&workpath/tables/&tablefolder/optionfactorloadings.csv" dbms=csv replace; run;
      proc export data=storage.averagereturn 
	  outfile="&workpath/tables/&tablefolder/optionaveragereturn.csv" dbms=csv replace; run;
 
    
 
 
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
      
      proc export data=tmpfirst outfile="&workpath/tables/&tablefolder/TABLEAsym1_PANEL_A.xlsx" dbms=xlsx replace; run;
      proc export data=tmpsecond outfile="&workpath/tables/&tablefolder/TABLEAsym1_PANEL_B.xlsx" dbms=xlsx replace; run;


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
      proc export data=asymbetas outfile="&workpath/tables/&tablefolder/TABLEAsym1_PANEL_C.xlsx" dbms=xlsx replace; run;


      data tmp1; set storage.posvixoutdsa1 storage.posvixoutdsb1; run;
      data tmp2; set storage.posvixoutdsa2 storage.posvixoutdsb2; drop sortname;run;
      data tmp3; set storage.posvixoutdsa3 storage.posvixoutdsb3; drop sortname;run;
      
      %merge_with_suffix(tmp1, tmp2, merged1, s2);
      %merge_with_suffix(merged1, tmp3, merged2, s3);
   
      proc export data=merged2 outfile="&workpath/tables/&tablefolder/TABLEAsym2_PANEL_A.xlsx" dbms=xlsx replace; run;

      data tmp1; set storage.negvixoutdsa1 storage.negvixoutdsb1; run;
      data tmp2; set storage.negvixoutdsa2 storage.negvixoutdsb2; drop sortname;run;
      data tmp3; set storage.negvixoutdsa3 storage.negvixoutdsb3; drop sortname;run;
  
      %merge_with_suffix(tmp1, tmp2, merged1, s2);
      %merge_with_suffix(merged1, tmp3, merged2, s3);
   
   
      proc export data=merged2 outfile="&workpath/tables/&tablefolder/TABLEAsym2_PANEL_B.xlsx" dbms=xlsx replace; run;


      data tmp1; set storage.vixoutdsposa1 storage.vixoutdsposb1; run;
      data tmp2; set storage.vixoutdsposa2 storage.vixoutdsposb2; drop sortname;run;
      data tmp3; set storage.vixoutdsposa3 storage.vixoutdsposb3; drop sortname;run;
  
      %merge_with_suffix(tmp1, tmp2, merged1, s2);
      %merge_with_suffix(merged1, tmp3, merged2, s3);
   
   
      proc export data=merged2 outfile="&workpath/tables/&tablefolder/TABLEAsym2_PANEL_C.xlsx" dbms=xlsx replace; run;


      data tmp1; set storage.posvixoutnocrids1; run;
      data tmp2; set storage.posvixoutnocrids2; drop sortname;run;
      data tmp3; set storage.posvixoutnocrids3; drop sortname;run;
  
      %merge_with_suffix(tmp1, tmp2, merged1, s2);
      %merge_with_suffix(merged1, tmp3, merged2, s3);
      
      
      data tmp1; set storage.negvixoutnocrids1; run;
      data tmp2; set storage.negvixoutnocrids2; drop sortname;run;
      data tmp3; set storage.negvixoutnocrids3; drop sortname;run;
  
      %merge_with_suffix(tmp1, tmp2, merged1, s2);
      %merge_with_suffix(merged1, tmp3, merged2neg, s3);
      
      data nocrs; set merged2(firstobs=2 obs=2) merged2neg(firstobs=2 obs=2); run;
      
      proc export data=nocrs outfile="&workpath/tables/&tablefolder/TABLEAsym2_PANEL_D.xlsx" dbms=xlsx replace; run;

      
      
 