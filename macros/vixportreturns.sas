%macro vixportreturns(betalist1, betalist2, outname);

*betalist1= vixbeta1 vixbeta3 vixbeta6 vixbeta12 rvbeta1 rvbeta3 rvbeta6 rvbeta12
vixbetaraw1 vixbetaraw3 vixbetaraw6 vixbetaraw12 rvbetaraw1 rvbetaraw3 rvbetaraw6 rvbetaraw12;

*betalist2= rvbeta36 rvbeta60 rvbetaraw36 rvbetaraw60;

 
********** Daily *************;
%let ncount=0;

%do %while(%qscan(&betalist1,&ncount+1,%str( )) ne %str());

	%let ncount = %eval(&ncount+1); 
	%put &ncount;
	%let thisbeta=%scan(&betalist1,&ncount," ");
	%put &thisbeta;
	
	%portrettable(&thisbeta, vixbetadaily, vixout, ng=5, keepportret=0, portretname=vixportm, 
	begindate='1Jan1986'd,enddate='31Dec2019'd, datafilter=filterprc>1 and exchcd^=3 and not missing(&thisbeta),  
	betalist=&thisbeta,longterm=6);
	data vixout; set vixout; sortvarname="&thisbeta"; run;
	%if &ncount=1 %then %do;
	
		data storage.dayportret1m;
		set vixout(keep=port5_1 tstat obs=2 firstobs=2);
		run;
		
		data storage.dayportret6m;
		set vixout(keep=port5_1 tstat obs=4 firstobs=4);
		run;
	
	%end;
	
	%else %do;
	
		data storage.dayportret1m;
		set storage.dayportret1m
		vixout(keep=port5_1 tstat obs=2 firstobs=2);
		run;
		
		data storage.dayportret6m;
		set storage.dayportret6m
		vixout(keep=port5_1 tstat obs=4 firstobs=4);
		run;
	
	%end;

%end;

************** weekly **********************;
%let ncount=0;
%do %while(%qscan(&betalist1,&ncount+1,%str( )) ne %str());

	%let ncount = %eval(&ncount+1); 
	
	%let thisbeta=%scan(&betalist1,&ncount," ");
	%put &thisbeta;
	%portrettable(&thisbeta, vixbetawkly, vixout, ng=5, keepportret=0, portretname=vixportm, 
	begindate='1Jan1986'd,enddate='31Dec2019'd, datafilter=filterprc>1 and exchcd^=3 and not missing(&thisbeta),  
	betalist=&thisbeta,longterm=6);
	data vixout; set vixout; sortvarname="&thisbeta"; run;
	%if &ncount=1 %then %do;
	
		data storage.wkportret1m;
		set vixout(keep=port5_1 tstat obs=2 firstobs=2);
		run;
		
		data storage.wkportret6m;
		set vixout(keep=port5_1 tstat obs=4 firstobs=4);
		run;
	
	%end;
	
	%else %do;
	
		data storage.wkportret1m;
		set storage.wkportret1m
		vixout(keep=port5_1 tstat obs=2 firstobs=2);
		run;
		
		data storage.wkportret6m;
		set storage.wkportret6m
		vixout(keep=port5_1 tstat obs=4 firstobs=4);
		run;
	
	%end;

%end;

********************** Monthly *****************************;
%let ncount=0;
%do %while(%qscan(&betalist2,&ncount+1,%str( )) ne %str());

	%let ncount = %eval(&ncount+1); 
	
	%let thisbeta=%scan(&betalist2,&ncount," ");
	%put &thisbeta;
	%portrettable(&thisbeta, vixbetamonthly, vixout, ng=5, keepportret=0, portretname=vixportm, 
	begindate='1Jan1986'd,enddate='31Dec2019'd, datafilter=filterprc>1 and exchcd^=3 and not missing(&thisbeta),  
	betalist=&thisbeta,longterm=6);
	
	data vixout; set vixout; sortvarname="&thisbeta"; run;
	%if &ncount=1 %then %do;
	
		data storage.monthportret1m;
		set vixout(keep=port5_1 tstat obs=2 firstobs=2);
		run;
		
		data storage.monthportret6m;
		set vixout(keep=port5_1 tstat obs=4 firstobs=4);
		run;
	
	%end;
	
	%else %do;
	
		data storage.monthportret1m;
		set storage.monthportret1m
		vixout(keep=port5_1 tstat obs=2 firstobs=2);
		run;
		
		data storage.monthportret6m;
		set storage.monthportret6m
		vixout(keep=port5_1 tstat obs=4 firstobs=4);
		run;
	
	%end;

%end;


%mend;
