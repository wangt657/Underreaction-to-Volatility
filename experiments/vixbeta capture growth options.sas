 %let repfilter= exchcd^=3; 
 %let repdsffilter=exchcd^=3;
      *shrcd in (10 11) and  compme>me20 and filterprc>1 and exchcd=3;
        *shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3);
 %let repbeginy=2001;
 %let rependy=2022;
 
 proc sql;
 create table storage.vixbeta1y
 as select a.*, b.me_p20
 from storage.vixbeta1y a left join storage.vixbeta b 
 on a.permno=b.permno
 and a.rankdate=b.rankdate;
 quit;
 
 data tmp; set storage.vixbeta1y; where meone>me_p20;run;
 
 %postform_portbeta(Day,vixholdbeta,keepport=1,betadata=vixbeta1y, portname=vixportd,START=1jan&repbeginy,
  END=31dec&rependy, filters=&repfilter, dsffilters=&repdsffilter);
  
  
 %portrettable_factorzoo(vixbeta, vixbeta1y, storage.vixoutb3, ng=5, keepportret=1, portretname=vixportm, 
      begindate='1Jan2001'd,enddate='30Nov2022'd, datafilter=  exchcd^=3 ,  
      betalist=vixbeta,longterm=6, charnw=1,nw=13, nwkernel=qs);
    
 %portrettable_factorzoo(vixbetapos, vixbetaallstk, storage.vixoutb3, ng=5, keepportret=1, portretname=vixportm, 
      begindate='1Jan2001'd,enddate='30Nov2022'd, datafilter= shrcd in (10 11) and  exchcd^=3 ,  
      betalist=vixbeta,longterm=6, charnw=1,nw=13, nwkernel=qs, doublesort=0, dsvar=vixbetaneg, nds=5);
  
 %portrettable_factorzoo(dvixpos, vixbeta, storage.vixoutb3, ng=5, keepportret=1, portretname=vixportm, 
      begindate='1Jan2001'd,enddate='30Nov2022'd, datafilter=   exchcd^=3 ,  
      betalist=vixbeta,longterm=6, charnw=1,nw=13, nwkernel=qs, doublesort=0, dsvar=vixbetaneg, nds=5);
 
   proc sql;
   create table vixbeta1y
   as select a.*, b.rd 
   from storage.vixbeta1y a left join storage.annualfundamentals b 
   on a.permno=b.permno
   and year(b.date)=year(a.rankdate);
   quit;
   
   
   
   proc sort data=storage.vixbeta; by rankdate; run;
   
   proc means data=storage.vixbeta(where=(rankdate>'1jan2001'd and exchcd^=3)) noprint; 
   var vixbeta; by rankdate; weight meone; output out=tmp mean=vixbeta; run;
   proc means data=tmp; var vixbeta; run;
   
   proc means data=storage.vixbeta(where=(rankdate>'1jan2001'd and exchcd=3)) noprint; 
   var vixbeta; by rankdate; weight meone; output out=tmp mean=vixbeta; run;
   proc means data=tmp; var vixbeta; run;
 
   
   proc means data=storage.vixbeta1y(where=(rankdate>'1jan2001'd)) noprint; var vixbeta; by vixbeta; run;