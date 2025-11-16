%macro q5betas; 
    ods exclude all; 
    ods noresults;  
    %portrettable(vixbeta, vixbetaallstk, storage.vixout, ng=5, keepportret=1, portretname=vixportfullm, 
      begindate='1Jan1986'd,enddate='30Nov2022'd, nw=13, datafilter=shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3),  
      betalist=beme logme, longterm=6, charnw=13,charvw=0, charwtvar=meone, shortversion=0, 
      vintage=2022,fvbsuffix=full,nwkernel=qs,msfretname=msfret);
          
	proc sql;
		create table vixportfullm1
		as select a.*, -1*smb as bms, -1*b.r_ia as ia, -1*b.r_roe as roe, -1*b.r_eg as eg 
		from storage.vixportfullm1 a left join storage.q5 b 
		on a.retdate=b.monthend
		order by a.port;
	quit;
		
	proc model data=vixportfullm1(where=(retdate<'1jan2001'd and port="port5_1"));
		   by port;
		   instruments  mktrf bms ia roe eg;
		   exret=b0+b1*mktrf+b2*bms+b3*ia+b4*roe+b5*eg;
		   fit exret/ gmm kernel=qs vardef=n;
		   ods output ParameterEstimates=estimates1;
	run; 
	proc model data=vixportfullm1(where=(retdate>'1jan2001'd and port="port5_1"));
		   by port;
		   instruments  mktrf bms ia roe eg;
		   exret=b0+b1*mktrf+b2*bms+b3*ia+b4*roe+b5*eg;
		   fit exret/ gmm kernel=qs vardef=n;
		   ods output ParameterEstimates=estimates2;
	run;
	
	data storage.q5betafull;
	merge estimates1(keep=parameter estimate tvalue rename=(estimate=estf1 tvalue=tf1)) 
	estimates2(keep=parameter estimate tvalue rename=(estimate=estf2 tvalue=tf2));
	by parameter;
	run;
	
	 %portrettable(vixbeta, vixbetaallstk, storage.vixout, ng=5, keepportret=1, portretname=vixportrobustm, 
      begindate='1Jan1986'd,enddate='30Nov2022'd, nw=13, datafilter=shrcd in (10 11) and  compme>me20 and filterprc>1,  
      betalist=beme logme, longterm=6, charnw=13,charvw=0, charwtvar=meone, shortversion=0, 
      vintage=2022,fvbsuffix=full,nwkernel=qs,msfretname=msfret);
          
	proc sql;
		create table vixportrobustm1
		as select a.*, -1*smb as bms, -1*b.r_ia as ia, -1*b.r_roe as roe, -1*b.r_eg as eg 
		from storage.vixportrobustm1 a left join storage.q5 b 
		on a.retdate=b.monthend
		order by a.port;
	quit;
		
	proc model data=vixportrobustm1(where=(retdate<'1jan2001'd and port="port5_1"));
		   by port;
		   instruments  mktrf bms ia roe eg;
		   exret=b0+b1*mktrf+b2*bms+b3*ia+b4*roe+b5*eg;
		   fit exret/ gmm kernel=qs vardef=n;
		   ods output ParameterEstimates=estimates1;
	run; 
	proc model data=vixportrobustm1(where=(retdate>'1jan2001'd and port="port5_1"));
		   by port;
		   instruments  mktrf bms ia roe eg;
		   exret=b0+b1*mktrf+b2*bms+b3*ia+b4*roe+b5*eg;
		   fit exret/ gmm kernel=qs vardef=n;
		   ods output ParameterEstimates=estimates2;
	run;
	
	data storage.q5betarobust;
    merge estimates1(keep=parameter estimate tvalue rename=(estimate=estr1 tvalue=tr1)) 
	estimates2(keep=parameter estimate tvalue rename=(estimate=estr2 tvalue=tr2));
	by parameter;
	run;
	
	
	 %portrettable(vixbeta, vixbetaallstk, storage.vixout, ng=5, keepportret=1, portretname=vixportnonasm, 
      begindate='1Jan1986'd,enddate='30Nov2022'd, nw=13, datafilter=shrcd in (10 11) and  compme>me20 and filterprc>1 and exchcd^=3,  
      betalist=beme logme, longterm=6, charnw=13,charvw=0, charwtvar=meone, shortversion=0, 
      vintage=2022,fvbsuffix=full,nwkernel=qs,msfretname=msfret);
          
	proc sql;
		create table vixportnonasm1
		as select a.*, -1*smb as bms, -1*b.r_ia as ia, -1*b.r_roe as roe, -1*b.r_eg as eg 
		from storage.vixportnonasm1 a left join storage.q5 b 
		on a.retdate=b.monthend
		order by a.port;
	quit;
		
	proc model data=vixportnonasm1(where=(retdate<'1jan2001'd and port="port5_1"));
		   by port;
		   instruments  mktrf bms ia roe eg;
		   exret=b0+b1*mktrf+b2*bms+b3*ia+b4*roe+b5*eg;
		   fit exret/ gmm kernel=qs vardef=n;
		   ods output ParameterEstimates=estimates1;
	run; 
	proc model data=vixportnonasm1(where=(retdate>'1jan2001'd and port="port5_1"));
		   by port;
		   instruments  mktrf bms ia roe eg;
		   exret=b0+b1*mktrf+b2*bms+b3*ia+b4*roe+b5*eg;
		   fit exret/ gmm kernel=qs vardef=n;
		   ods output ParameterEstimates=estimates2;
	run;
	
	data storage.q5betanonas;
	merge estimates1(keep=parameter estimate tvalue rename=(estimate=estn1 tvalue=tn1)) 
	estimates2(keep=parameter estimate tvalue rename=(estimate=estn2 tvalue=tn2));
	by parameter;
	run;
	
	data storage.q5betall;
	merge storage.q5betafull(keep=estf1 tf1) storage.q5betarobust(keep=estr1 tr1) storage.q5betanonas(keep=estn1 tn1)
	storage.q5betafull(keep=estf2 tf2) storage.q5betarobust(keep=estr2 tr2) storage.q5betanonas(keep=estn2 tn2);
	run;
	
	
  ods exclude none; 
  ods results;
  
  
PROC DATASETS LIB=work NOlist MEMTYPE=view kill;RUN; QUIT;
PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;

 %mend q5betas;