%macro portrettable(sortvarlist, datalist, outputname, 
doublesort=0, calbeta=1, datafilter= filterprc>1,  begindate='1jan1996'd, enddate='1jan2018'd,
ds=0,ng=10,vw=1,nw=1,charnw=11,nm=1,keepportret=0,portretname=portret,
shortversion=1,betalist=beta,chardataname=char,dsvar=meone,
subsetvar=meone, nsub=3, subsample=0 1 2, nds=10, msfretname=msfret,longterm=12, indepsort=0, indeprange=na,ff5f=0, charvw=1,retname=ret);

%local count sortname dataname;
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
	
	
	

	
	%portreturn(&dsvar, &sortname, &begindate, &vw, &retname, &nw, 1, indata, 
	enddate=&enddate, doublesort=0, ngroup=&ng,  shortversion=&shortversion, 
	keepportret=&keepportret,portretname=&portretname.1,msfretname=&msfretname, indepsort=&indepsort, indeprange=&indeprange, nds=&nds, ff5f=&ff5f);
	
	data finalestimates&count;
	set estimates;
	sortname="&sortname";
	ind=&count;
	run;
	
	%portreturn(&dsvar, &sortname, &begindate, &vw, &retname, &nw, &longterm, indata,  
	enddate=&enddate, doublesort=0, ngroup=&ng,  shortversion=&shortversion, 
	keepportret=&keepportret,portretname=&portretname.12,msfretname=&msfretname, indepsort=&indepsort, indeprange=&indeprange, nds=&nds, ff5f=&ff5f);
	
	data final12mestimates&count;
	set estimates;
	sortname="&sortname";
	ind=&count;
	run;
	
	%if &doublesort=1 %then %do;

		%portreturn(&dsvar, &sortname, &begindate, &vw, &retname, &nw, 1, indata,  
		enddate=&enddate, doublesort=1, ngroup=&ng, nds=&nds, shortversion=&shortversion,
		 keepportret=&keepportret,portretname=&portretname.ds1,msfretname=&msfretname, ff5f=&ff5f);
		
		data dsfinalestimates&count;
		set estimates;
		sortname="&sortname";
		ind=&count;
		run;
		
		%portreturn(&dsvar, &sortname, &begindate, &vw, &retname, &nw, &longterm, indata,  
		enddate=&enddate, doublesort=1, ngroup=&ng, nds=&nds, shortversion=&shortversion,
		 keepportret=&keepportret,portretname=&portretname.ds12,msfretname=&msfretname, ff5f=&ff5f);
		
		data dsfinal12mestimates&count;
		set estimates;
		sortname="&sortname";
		ind=&count;
		run;
	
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
	data &outputname; length sortname $18; set finalestimates1-finalestimates&count final12mestimates1-final12mestimates&count
	 dsfinalestimates1-dsfinalestimates&count dsfinal12mestimates1-dsfinal12mestimates&count; 
	run;
	%end;
	%else %do;
	data &outputname; length sortname $18; set finalestimates1-finalestimates&count final12mestimates1-final12mestimates&count; 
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

