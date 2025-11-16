%macro portrettable(sortvarlist, datalist, outputname, 
doublesort=0, calbeta=1, datafilter= filterprc>1,  begindate='1jan1996'd, enddate='1jan2018'd,
ds=0,ng=10,vw=1,nw=1,charnw=11,nm=1,keepportret=0,portretname=portret,
shortversion=1,betalist=beta,chardataname=char,dsvar=meone,
subsetvar=meone, nsub=3, subsample=0 1 2, nds=10, msfretname=msfret,longterm=12, 
indepsort=0, indeprange=na,ff5f=0, charvw=1,retname=ret,charwtvar=meone,vintage=2005,fvbsuffix=full,nwkernel=qs,formfvixbeta=1);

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
	
	%if &formfvixbeta=1 %then %do;
	proc sql;
	create table indata
	as select a.*, b.fvixbeta
	from indata a left join storage.fvixbeta&fvbsuffix b 
	on a.permno=b.permno
	and a.rankdate=b.rankdate;
	quit;
	%end;
	

	
	%portreturn(&dsvar, &sortname, &begindate, &vw, &retname, &nw, 1, indata, 
	enddate=&enddate, doublesort=0, ngroup=&ng,  shortversion=1, 
	keepportret=&keepportret,portretname=&portretname.1,msfretname=&msfretname, indepsort=&indepsort, 
	indeprange=&indeprange, nds=&nds, ff5f=mkt,vintage=&vintage, nwkernel=&nwkernel);
	
	data finalestimates&count;
	set estimates(obs=1);
	sortname="&sortname";
	ind=&count;
	run;
	
	%portreturn(&dsvar, &sortname, &begindate, &vw, &retname, &nw, 1, indata, 
	enddate=&enddate, doublesort=0, ngroup=&ng,  shortversion=&shortversion, 
	keepportret=&keepportret,portretname=&portretname.1,msfretname=&msfretname, indepsort=&indepsort, 
	indeprange=&indeprange, nds=&nds, ff5f=mkt,vintage=&vintage, nwkernel=&nwkernel);

    data finalmktestimates&count;
	set estimates(firstobs=3);
	sortname="&sortname";
	ind=&count;
	run;
	
	
	%portreturn(&dsvar, &sortname, &begindate, &vw, &retname, &nw, 1, indata,  
	enddate=&enddate, doublesort=0, ngroup=&ng,  shortversion=&shortversion, 
	keepportret=0,portretname=&portretname.2,msfretname=&msfretname, indepsort=&indepsort,
	indeprange=&indeprange, nds=&nds, ff5f=ff3,vintage=&vintage, nwkernel=&nwkernel);
	
	data finalffestimates&count;
	set estimates(firstobs=3);
	sortname="&sortname";
	ind=&count;
	run;
	
	%if &doublesort=1 %then %do;

		%portreturn(&dsvar, &sortname, &begindate, &vw, &retname, &nw, 1, indata,  
		enddate=&enddate, doublesort=1, ngroup=&ng, nds=&nds, shortversion=1,
		 keepportret=&keepportret,portretname=&portretname.ds1,msfretname=&msfretname, 
		 ff5f=mkt,vintage=&vintage, nwkernel=&nwkernel);
		
		data dsfinalestimates&count;
		set estimates(obs=1);
		sortname="&sortname";
		ind=&count;
		run;
		
		%portreturn(&dsvar, &sortname, &begindate, &vw, &retname, &nw, 1, indata,  
		enddate=&enddate, doublesort=1, ngroup=&ng, nds=&nds, shortversion=&shortversion,
		 keepportret=&keepportret,portretname=&portretname.ds1,msfretname=&msfretname, 
		 ff5f=mkt,vintage=&vintage, nwkernel=&nwkernel);
		
		data dsfinalmktestimates&count;
		set estimates(firstobs=3);
		sortname="&sortname";
		ind=&count;
		run;
		
		%portreturn(&dsvar, &sortname, &begindate, &vw, &retname, &nw, 1, indata,  
		enddate=&enddate, doublesort=1, ngroup=&ng, nds=&nds, shortversion=&shortversion,
		 keepportret=&keepportret,portretname=&portretname.ds1,msfretname=&msfretname, 
		 ff5f=ff3,vintage=&vintage, nwkernel=&nwkernel);
		
		data dsfinalffestimates&count;
		set estimates(firstobs=3);
		sortname="&sortname";
		ind=&count;
		run;
	
	%end;



        %if &calbeta=1 %then %do;

		%if &doublesort=1 %then %do;
		
		%portchar(&dsvar, &sortname, &begindate, 0, logme, &charnw, &nm, indata,  enddate=&enddate, doublesort=1, ngroup=&ng, 
		 weightvar=meone, nds=&nds);
		
		data dsmeestimates&count;
		set charestimates;
		sortname="&sortname";
		ind=&count;
		run;
		
		
		%portchar(&dsvar, &sortname, &begindate, 1, beme, &charnw, &nm, indata,  enddate=&enddate, doublesort=1, ngroup=&ng, 
		 weightvar=meone, nds=&nds);
		
		data dsbmestimates&count;
		set charestimates;
		sortname="&sortname";
		ind=&count;
		run;
		
		%portchar(&dsvar, &sortname, &begindate, 1, vixbeta, &charnw, &nm, indata,  enddate=&enddate, doublesort=1, ngroup=&ng, 
		 weightvar=meone, nds=&nds);
		
		data dsvbestimates&count;
		set charestimates;
		sortname="&sortname";
		ind=&count;
		run;
		%if &formfvixbeta=1 %then %do;
		%portchar(&dsvar, &sortname, &begindate, 1, fvixbeta, &charnw, &nm, indata,  enddate=&enddate, doublesort=1, ngroup=&ng, 
		 weightvar=meone, nds=&nds);
		
		data dsfvbestimates&count;
		set charestimates;
		sortname="&sortname";
		ind=&count;
		run;
	    %end;
		
	    %portchar(&dsvar, &sortname, &begindate, 0, compme, &charnw, &nm, indata,  enddate=&enddate, doublesort=1, ngroup=&ng, 
		 weightvar=meone, nds=&nds, sumstat=sum, percvalue=true);
		
		data dspercmeestimates&count;
		set charestimates;
		sortname="&sortname";
		ind=&count;
		run;
		
		%if &formfvixbeta=1 %then %do;
		data dsbetaestimates&count;
		set dspercmeestimates&count
		dsmeestimates&count
		dsbmestimates&count
		dsvbestimates&count
		dsfvbestimates&count;
		run;
		%end;
		%else %do;
		data dsbetaestimates&count;
		set dspercmeestimates&count
		dsmeestimates&count
		dsbmestimates&count
		dsvbestimates&count
	    ;
		run;
		%end;
		
		%end;
		
		
		%portchar(&sortname, &sortname, &begindate, 0, logme, &charnw, &nm, indata,  enddate=&enddate, doublesort=0, ngroup=&ng, 
		 weightvar=meone);
		
		data meestimates&count;
		set charestimates;
		sortname="&sortname";
		ind=&count;
		run;
		
		%portchar(&sortname, &sortname, &begindate, 1, beme, &charnw, &nm, indata,  enddate=&enddate, doublesort=0, ngroup=&ng, 
		 weightvar=&charwtvar);

        data bmestimates&count;
		set charestimates;
		sortname="&sortname";
		ind=&count;
		run;
		
		%portchar(&sortname, &sortname, &begindate, 1, vixbeta, &charnw, &nm, indata,  enddate=&enddate, doublesort=0, ngroup=&ng, 
		 weightvar=&charwtvar);

        data vbestimates&count;
		set charestimates;
		sortname="&sortname";
		ind=&count;
		run;
		%if &formfvixbeta=1 %then %do;
		%portchar(&sortname, &sortname, &begindate, 1, fvixbeta, &charnw, &nm, indata,  enddate=&enddate, doublesort=0, ngroup=&ng, 
		 weightvar=&charwtvar);

        data fvbestimates&count;
		set charestimates;
		sortname="&sortname";
		ind=&count;
		run;
		%end;
		%portchar(&sortname, &sortname, &begindate, 0, compme, &charnw, &nm, indata,  enddate=&enddate, doublesort=0, ngroup=&ng, 
		 weightvar=meone, sumstat=sum, percvalue=true);	
		
		data percmeestimates&count;
		set charestimates;
		sortname="&sortname";
		ind=&count;
		run;
		%if &formfvixbeta=1 %then %do;
		data betaestimates&count;
		set percmeestimates&count
		meestimates&count
		bmestimates&count
		vbestimates&count
		fvbestimates&count;
		run;
	    %end;
	    %else %do;
	    data betaestimates&count;
		set percmeestimates&count
		meestimates&count
		bmestimates&count
		vbestimates&count
		;
		run;
	    %end;
	    
	%end;


%end;


%if &doublesort=1 %then %do;
	data &outputname; length sortname $18; set finalestimates1-finalestimates&count finalmktestimates1-finalmktestimates&count
	finalffestimates1-finalffestimates&count dsfinalestimates1-dsfinalestimates&count 
	dsfinalmktestimates1-dsfinalmktestimates&count dsfinalffestimates1-dsfinalffestimates&count; 
	run;
	%end;
	%else %do;
	data &outputname; length sortname $18; set finalestimates1-finalestimates&count finalmktestimates1-finalmktestimates&count
	finalffestimates1-finalffestimates&count ; 
	run;
%end;


%if &calbeta=1 %then %do;

	data &outputname.beta; length sortname $18; set betaestimates1-betaestimates&count;run;
 
	%if &doublesort=1 %then %do;
	
		data &outputname.betads; length sortname $18; set dsbetaestimates1-dsbetaestimates&count;run;
		
	%end;
	
%end;


proc datasets nolist;
delete finalestimates1-finalestimates&count dsfinalestimates1-dsfinalestimates&count 
finalmktestimates1-finalmktestimates&count
	finalffestimates1-finalffestimates&count 
	dsfinalmktestimates1-dsfinalmktestimates&count dsfinalffestimates1-dsfinalffestimates&count
betaestimates1-betaestimates&count
charestimates1-charestimates&count sizeestimates1-sizeestimates&count indata;
run;quit;

%mend;

