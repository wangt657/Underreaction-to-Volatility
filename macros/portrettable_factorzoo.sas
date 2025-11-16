%macro portrettable_factorzoo(sortvarlist, datalist, outputname, 
doublesort=0, calbeta=0, datafilter= filterprc>1,  begindate='1jan1996'd, enddate='1jan2018'd,
ds=0,ng=10,vw=1,nw=1,charnw=11,nm=1,keepportret=0,portretname=portret,
shortversion=1,betalist=beta,chardataname=char,dsvar=meone,
subsetvar=meone, nsub=3, subsample=0 1 2, nds=10, msfretname=msfret,longterm=12, 
indepsort=0, indeprange=na,ff5f=0, charvw=1,retname=ret,modellist=ff6 q bs6 m6, nwkernel=(bart,&nw,0),nhorizon=1, vixposportname=vixposportmds1);

%local count countm sortname dataname;
%let count=0;

%do %while(%qscan(&sortvarlist,&count+1,%str( )) ne %str());

	 %let count = %eval(&count+1); 
	
	 %let sortname=%scan(&sortvarlist,&count," ");
	 %let dataname=%scan(&datalist,&count," ");
	
	 
	 data indata;
	 set storage.&dataname;
	 where &datafilter;
	 run;
	
	
	proc sort data=indata; by rankdate; run;
	proc rank data=indata group=&nsub out=indata;
	by rankdate;
	var &subsetvar;
	ranks subr;
	run;
	data indata;set indata; where subr in (&subsample); run;
	
	
	

	%let countm=0;
    %do %while(%qscan(&modellist,&countm+1,%str( )) ne %str());

	%let countm = %eval(&countm+1); 
	%let modelname=%scan(&modellist,&countm," ");
	
	%portreturnzoo(&dsvar, &sortname, &begindate, &vw, &retname, &nw, &nhorizon, indata, 
	enddate=&enddate, doublesort=0, ngroup=&ng,  shortversion=&shortversion, 
	keepportret=&keepportret,portretname=&portretname.1,msfretname=&msfretname, 
	indepsort=&indepsort, indeprange=&indeprange, nds=&nds, factormodel=&modelname, nwkernel=&nwkernel,vixposportname=&vixposportname);
	%if &shortversion>0 %then %do;
	%if &countm=1 %then %do;
	data finalestimates&count;
	set estimates(keep=port&ng._1 tstat rename=(port&ng._1=&modelname tstat=&modelname.t));
	sortname="&sortname";
	run;
	%end;
	%else %do;
	data finalestimates&count;
	merge finalestimates&count estimates(keep=port&ng._1 tstat rename=(port&ng._1=&modelname tstat=&modelname.t));
	run;	
	%end;
	%end;
	
	%else %do;
	%if &countm=1 %then %do;
	data finalestimates&count;
	set estimates;
	%end;
	%else %do;
	data finalestimates&count;
	set finalestimates&count estimates;
	run;
	%end;
	%end;
	
	
	%if &doublesort=1 %then %do;

		%portreturnzoo(&dsvar, &sortname, &begindate, &vw, &retname, &nw, &nhorizon, indata,  
		enddate=&enddate, doublesort=1, ngroup=&ng, nds=&nds, shortversion=&shortversion,
		keepportret=&keepportret,portretname=&portretname.ds1,msfretname=&msfretname, factormodel=&modelname, nwkernel=&nwkernel,vixposportname=&vixposportname);
		%if &shortversion>0 %then %do;
	    %if &countm=1 %then %do;
	    data dsfinalestimates&count;
	    set estimates(keep=port&ng._1 tstat rename=(port&ng._1=&modelname tstat=&modelname.t));
	    sortname="&sortname";
	  
	    run;
	    %end;
	    %else %do;
	    data dsfinalestimates&count;
	    merge dsfinalestimates&count estimates(keep=port&ng._1 tstat rename=(port&ng._1=&modelname tstat=&modelname.t));
	    run;	
	    %end;			
	    %end;
	    
	    %else %do;
     	%if &countm=1 %then %do;
    	data dsfinalestimates&count;
	    set estimates;
	    %end;
	    %else %do;
	    data dsfinalestimates&count;
	    set dsfinalestimates&count estimates;
	    run;
	    %end;
	%end;
	    
	%end;

    %end;

        %if &calbeta=1 %then %do;

		%if &doublesort=1 %then %do;
		
		%portchar(&dsvar, &sortname, &begindate, &charvw, &betalist, &charnw, &nm, indata,  enddate=&enddate, doublesort=1, ngroup=&ng, 
		 weightvar=meone, nds=&nds);
		
		data dsbetaestimates&count;
		set charestimates;
		sortname="&sortname";
		ind=&count;
		run;
		
		%end;
		
		
		%portchar(&sortname, &sortname, &begindate, &charvw, &betalist, &charnw, &nm, indata,  enddate=&enddate, doublesort=0, ngroup=&ng, 
		 weightvar=meone);
		
		data betaestimates&count;
		set charestimates;
		sortname="&sortname";
		ind=&count;
		run;
	
	   %end;


%end;


%if &doublesort=1 %then %do;
	data &outputname; length sortname $18; set finalestimates1-finalestimates&count 
	 dsfinalestimates1-dsfinalestimates&count; 
	run;
	%end;
	%else %do;
	data &outputname; length sortname $18; 
	set finalestimates1-finalestimates&count; 
	run;
%end;


%if &calbeta=1 %then %do;

	data &outputname.beta; length sortname $18; set betaestimates1-betaestimates&count;run;
 
	%if &doublesort=1 %then %do;
	
		data &outputname.betads; length sortname $18; set dsbetaestimates1-dsbetaestimates&count;run;
		
	%end;
	
%end;


proc datasets nolist;
delete finalestimates1-finalestimates&count dsfinalestimates1-dsfinalestimates&count betaestimates1-betaestimates&count
charestimates1-charestimates&count sizeestimates1-sizeestimates&count indata;
run;quit;

%mend;

