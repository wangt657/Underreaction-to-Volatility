 %include "&workpath/macros/fvix_BGL.sas";
 %fvix_BGL(calbeta=0,endyear=&g_endyear,vintage=&g_endyear,portnamedaily=vixportdfull);
 
 
 %fvix(calbeta=1,endyear=2000,vintage=2000, fname=fvix&suffix);
 
 
 
  
      
      
      %fvix_BGL(calbeta=0,endyear=1986,vintage=2000, portnamedaily=vixportdfull);
      %fvixbeta(1986, 2000, full);
 
 
      %let repfilter=shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3);
 
      %portrettable(vixbeta, vixbetaallstk, storage.vixout, ng=5, keepportret=1, portretname=vixportm, 
      begindate="1Jan1986"d,enddate="30Nov2000"d, nw=13, datafilter=&repfilter,  
      betalist=beme logme, longterm=6, charnw=13,charvw=0, charwtvar=meone, shortversion=0, 
      vintage=2000,fvbsuffix=full,nwkernel=qs,msfretname=msfret,formfvixbeta=0);
      
      %fvix_BGL(calbeta=1,endyear=2000,vintage=2000, fname=fvixfull);
 
  