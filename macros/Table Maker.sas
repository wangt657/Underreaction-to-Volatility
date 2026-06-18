/***************************************************************************************/  
     
      %macro makereptable(tableout, repbeginy, rependy, repfilter, repdsffilter, suffix,  msfname=msfret, formfvixbeta=1, indataname=vixbetaallstk, robustfvixb=1);
      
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
      %fvix_bgl(calbeta=1,endyear=&rependy,vintage=&rependy, fname=fvix&suffix, fvixoutname=fvixrepbgl);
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
 
      storage.fvixrepbgl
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
      
/***********************************************************************************/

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
      data tmp(where=(not missing(stradret))); set storage.oexdailystraddle(keep=date stradret) storage.oexoptions(where=(date<'5jan1996'd)); run; 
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
      proc model data=tmp(where=('1jan2024'd>date>'1jan2014'd));
      instruments dvix mktrf;
      stradexret=b0+b1*dvix+b2*mktrf;
      fit stradexret / gmm kernel=(bart,1,0) vardef=n;
      ods output ParameterEstimates=omloading3;
      run;
      proc model data=tmp(where=('1jan2024'd>date>'1jan1996'd));
      instruments dvix mktrf;
      stradexret=b0+b1*dvix+b2*mktrf;
      fit stradexret / gmm kernel=(bart,1,0) vardef=n;
      ods output ParameterEstimates=omloading;
      run;
      proc model data=tmp(where=('1jan2024'd>date>='1jan2001'd));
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
      proc model data=tmp2(where=('1jan2024'd>date>='1jan2001'd));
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
      proc model data=tmp3(where=('1jan2024'd>date>='1jan2001'd));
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
      proc model data=tmp(where=('1jan2024'd>date>='1jan2001'd));
      instruments /intonly;
      stradexret=b0;
      fit stradexret / gmm kernel=(bart,1,0) vardef=n;
      ods output ParameterEstimates=postoexmean;
      run;
      proc model data=tmp2(where=('1jan2024'd>date>='1jan2001'd));
      instruments /intonly;
      stradexret=b0;
      fit stradexret / gmm kernel=(bart,1,0) vardef=n;
      ods output ParameterEstimates=postspxmean;
      run;
      proc model data=tmp3(where=('1jan2024'd>date>='1jan2001'd));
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
              

      /*(-52*2519-20*1260)/(2519+1260)=-41.33;*/
      ods exclude none;
      ods results;
      
     %mend;
     
     
     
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