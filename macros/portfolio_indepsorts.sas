%macro portfolio_indepsorts(dataname, paras,scales,nport,form_date,outname,
prevar, sortvar1, npre, begindate, enddate, valueweight,
 returntype, factordata=na, factorlist=na, nf=1, factordate=monthenddate, 
 cleanup=0, layout=v, portoutput=0, hmlonly=0, noname=0, 
filters=not missing(&prevar) and not missing (&sortvar1),  
presortlevel=single, npre2=5, prevar2=na, 
portretname=portreturn, portchoice=port&nport._1, keepallt=0, formatt=1,nmin=50,
specialgroup=0,specialfilter=meone>0, specialgrouppre=0);


/*This WRDS version does not write to excel file;
At most, one of specialgroup and specialgrouppre can be 1;*/

/* two way independent sorts*/
/* this macro only works for one dependent variable */
/* obscount reports the average number of obs in each subsample. */

/*
keepportts=1 will keep portfolio returns in ewretdat2, it will be renamed porttsname

 Example: 
 factor data must be constructed before running this program

to add new rows into an existing spreadsheet, use newtype=0, 
to add a new spreadsheet to an excel file, use newtype=1.
to create a new excel file, use outputtype=N, in this case newtype=0.
to modify an excel file, use outputtype=M. 

to add a new spreadsheet to an excel file, must use a template file even an empty one, by default
the template sheet name must be sheet1.

Note: layout value uses lower case letters.  

%include 'C:\HOME\sas\my macros\exportxl.sas';

data ffmommonthly;
set data.ffmommonthly;
keep monthenddate mktrf smb umd hml rf;
run;
proc sort data=ffmommonthly; by descending monthenddate; run;
data ffmommonthly;
set ffmommonthly;
rf2=lag(rf);
mktrf2=lag(mktrf);
smb2=lag(smb);
umd2=lag(umd);
hml2=lag(hml);
rf3=lag(rf);
mktrf3=lag2(mktrf);
smb3=lag2(smb);
umd3=lag2(umd);
hml3=lag2(hml);
monthend=intnx('month',monthenddate,-1,'E');
run;

proc sql;
create table tmpbeta
as select distinct a.*, a.ret-b.rf as exret, a.retp2-b.rf2 as exretp2, a.retp3-b.rf3 as exretp3
from tmpbeta a left join ffmommonthly b
on a.monthend=b.monthend;
quit;


%portfolio_sorts(tmpbeta, exret exretp2 exretp3 , 
100 100 100, 5, monthend, dvixalpha, 0 1, me, dvol, me, 2, 2, '1jan1986'd, '1jan2016'd,  1, 
sheetname=dvixalpha, location=A1,  directory=F:\option factors\tables, returntype=alpha, sortlevel=single, 
factordata=ffmommonthly, factordate=monthend, 
factorlist=mktrf smb umd hml mktrf2 smb2 umd2 hml2 mktrf3 smb3 umd3 hml3, nf=4,layout=h);

*/

ods exclude all; 
ods noresults;

%local nportm selectport npre2m nprem subcountp countpara para count paraname fcount fcount2 thisvar rhs subcount;

%put &portchoice;

%let nportm=%eval(&nport-1);
%let selectport=&hmlonly;
/*hmlonly is the oldname, now it changes to selectport;*/

proc sort data=&dataname; by &form_date; run;
%put &sortvar1;

%if &specialgroup=0 %then %do; 
	%if &presortlevel=single %then %do;
	proc rank data=&dataname(where=(&begindate<=&form_date<=&enddate and &filters and not missing(&prevar) and not missing(&sortvar1))) group=&npre out=tmp;
	by &form_date;
	var &prevar;
	ranks prerank;
	run;
	%end;
	
	%else %if &specialgrouppre=0 %then %do;
	proc rank data=&dataname(where=(&begindate<=&form_date<=&enddate and &filters and not missing(&prevar2) and not missing(&prevar) and not missing(&sortvar1))) group=&npre2 out=tmp;
	by &form_date;
	var &prevar2;
	ranks prerank2;
	run;
	proc sort data=tmp; by &form_date prerank2; run;
	proc rank data=tmp group=&npre out=tmp;
	by &form_date prerank2;
	var &prevar;
	ranks prerank;
	run;
	%end;
	
	%else %do;
	
	%let npre2m=%eval(&npre2-1);
    data filtereddata;
    set &dataname(where=(&begindate<=&form_date<=&enddate and &filters and not missing(&prevar) and not missing(&sortvar1)));
    run;
    data filtereddataspec;
    set filtereddata;
    where &specialfilter;
    prerank2=0;
    run; 	
	proc rank data=filtereddata(where=(not(&specialfilter))) group=&npre2m out=tmp;
	by &form_date;
	var &prevar2;
	ranks prerank2;
	run;
	data tmp;
	set tmp; 
	prerank2=prerank2+1;
	run;
	data tmp;
	set filtereddataspec
	tmp;
	run;
	proc sort data=tmp; by &form_date prerank2; run;
	proc rank data=tmp group=&npre out=tmp;
	by &form_date prerank2;
	var &prevar;
	ranks prerank;
	run;
	
	%end;

%end;

%else %do;
    %let nprem=%eval(&npre-1);
    data filtereddata;
    set &dataname(where=(&begindate<=&form_date<=&enddate and &filters and not missing(&prevar) and not missing(&sortvar1)));
    run;
    data filtereddataspec;
    set filtereddata;
    where &specialfilter;
    prerank=0;
    run; 
    
    %if &presortlevel=single %then %do;
    
	proc rank data=filtereddata(where=(not(&specialfilter))) group=&nprem out=tmp;
	by &form_date;
	var &prevar;
	ranks prerank;
	run;
	data tmp;
	set tmp; 
	prerank=prerank+1;
	run;
	data tmp;
	set filtereddataspec
	tmp;
	run;
	
	%end;

    %else %do;
	proc rank data=filtereddata(where=(not(&specialfilter))) group=&npre2 out=tmp;
	by &form_date;
	var &prevar2;
	ranks prerank2;
	run;
	proc sort data=tmp; by &form_date prerank2; run;
	proc rank data=tmp group=&nprem out=tmp;
	by &form_date prerank2;
	var &prevar;
	ranks prerank;
	run;
	data tmp;
	set tmp; 
	prerank=prerank+1;
	run;
	data tmp;
	set filtereddataspec
	tmp;
	%end;


%end;

proc sort data=tmp; by &form_date;run;

proc rank data=tmp group=&nport out=port0;
by  &form_date;
var &sortvar1;
ranks rank;
run;

proc sort data=port0(rename=(&form_date=form_date)); by prerank form_date ; run;
%if &valueweight=1 %then %do;
proc means data=port0(where=(&begindate<=form_date<=&enddate and not missing(me))) noprint; var &prevar; by prerank form_date; weight me; output out=prevarstat mean=&prevar; run;
%end;
%else %do;
proc means data=port0(where=(&begindate<=form_date<=&enddate and not missing(me))) noprint; var &prevar; by prerank form_date; output out=prevarstat mean=&prevar; run;
%end;
proc means data=prevarstat noprint; by prerank; var &prevar; output out=&outname.ps mean=&prevar; run;

%put &paras;
proc means data=&dataname; var &paras; run;
proc means data=port0; var &paras; run;
%put &paras;

proc sort data=port0; by form_date prerank rank; run;
%if &valueweight=1 %then %do;
proc means data=port0(where=(&begindate<=form_date<=&enddate and not missing(me))) noprint; var &paras; weight me; by form_date prerank rank; output out=portret mean=&paras; run;
%end;
%else %do;
proc means data=port0(where=(&begindate<=form_date<=&enddate)) noprint; var &paras; by form_date prerank rank; output out=portret mean=&paras; run;
%end;

data portret;
set portret;
where _freq_>&nmin;
format form_date yymmdd8.;
run;

proc sort data=portret; by prerank rank; run;
proc means data=portret noprint; by prerank rank; var _freq_; output out=obscount mean=N; run;

data obscount;
set obscount;
rankp=compress('port'||put(rank+1,3.0));
run;
		
proc transpose data=obscount out=&outname.nob;  
	   by prerank;
	   id rankp;
	   var N;
run;

%let subcount=0;
%do %while(&subcount<=&npre);
        %put &subcount;
        %let subcountp=%eval(&subcount+1);
	%if &subcount<&npre %then %do;
	    data portretsub(drop=prerank);
		set portret;
		where prerank=&subcount;
	    run;
	    proc sort data=portretsub; by form_date; run;
	    data portretsub;
		set portretsub;
		rankp=compress('port'||put(rank+1,3.0));
		run;
		proc transpose data=portretsub out=ewretdat
		  ;  
		   by form_date;
		   id rankp;
		   var &paras;
		run;

		data ewretdat2;
		set ewretdat;
		port&nport._1=port&nport-port1;
		run;

		proc transpose data=ewretdat2 out=ewretdat2(drop=_label_) name=port;
		by form_date ;
		var port: ;
		id _name_;
		run;

		proc sort data=ewretdat2; by port; run;

		proc datasets;
		delete estimates:;
		run;

		 
	    %if &subcount=0 %then %do;
	    data lowsub;
		set ewretdat2;
		keep form_date port &paras;
		run;
	    %end;
	    %if &subcountp=&npre %then %do;
	    data highsub;
		set ewretdat2;
		keep form_date port &paras;
		run;
	    %end; 
        %end;
	%else %do;
	    %let countpara=0;
            %do %while(%qscan(&paras,&countpara+1,%str( )) ne %str());
			 %let countpara = %eval(&countpara+1); 
			
			 %let para=%scan(&paras,&countpara," ");

			proc sql;
			create table retdattmp
			as select a.form_date, a.port, b.&para-a.&para as &para
			from lowsub a, highsub b
			where a.form_date=b.form_date
			and a.port=b.port;
			quit;
			 
			%if &countpara=1 %then %do;
               data ewretdat2;
			   set retdattmp;
			   run;
               %end;
			%else %do;
			   proc sql;
			   create table ewretdat2
			   as select a.*, b.&para 
			   from ewretdat2 a left join retdattmp b
			   on a.form_date=b.form_date
			   and a.port=b.port;
			   quit;
			%end;
		%end;	
	%end;

	proc sql;
	create table ewretdat2
	as select a.*, b.*
	from ewretdat2 a left join &factordata b
	on a.form_date=b.&factordate
	order by a.port;
	quit;


	%if &portoutput=1 %then %do;
	data &portretname;
	set ewretdat2;
	run; 
	%end;



	%if &returntype=raw %then %do;

		%let count=0;
		%do %while(%qscan(&paras,&count+1,%str( )) ne %str());
			 %let count = %eval(&count+1); 
			 %put &count;
			 %put %scan(&paras,&count," ");

			 data ewretdat2;
			 set ewretdat2;
			 %scan(&paras,&count," ")=%scan(&paras,&count," ")*%scan(&scales,&count," ");
			 run;

            proc sort data=ewretdat2; by port form_date; run;
			proc model data=ewretdat2;
			   by port;
			   instruments /intonly;
			   %scan(&paras,&count," ")=b&count;
			   fit %scan(&paras,&count," ")/ gmm kernel=QS;
			   ods output ParameterEstimates=estimates&count  ResidSummary=fitout;
			run; 
			%let paraname=%scan(&paras,&count," ");
			data estimates&count;
			set estimates&count;
			paraname="&paraname";
			ind=&count;
			run;
		%end;

	%end;


	%if &returntype=alpha %then %do;

		%let count=0;
		%let fcount=0;
		%let fcount2=0;

		%do %while(%qscan(&paras,&count+1,%str( )) ne %str());
			 %let count = %eval(&count+1); 
			 %put &count;
			 %put %scan(&paras,&count," ");
			 

			%do %while(&fcount+1<=&nf*&count and %qscan(&factorlist,&fcount+1,%str( )) ne %str());

				%let fcount = %eval(&fcount+1); 
				%let fcount2 = %eval(&fcount2+1); 
				%let thisvar=%scan(&factorlist,&fcount," ");
				%put &factorlist;
				%put &thisvar;
				%if &fcount2=1 %then %do;
				%let rhs=b0+b1*&thisvar; 
				%end;
				%else %do;
				%let rhs=&rhs+b&fcount.*&thisvar; 
				%end;

			%end;

			%let fcount2=0;
			%put &rhs;


			 data ewretdat2;
			 set ewretdat2;
			 %scan(&paras,&count," ")=%scan(&paras,&count," ")*%scan(&scales,&count," ");
			 run;
 
            proc sort data=ewretdat2; by port form_date; run;

			proc model data=ewretdat2;
			   by port;
			   instruments &factorlist;
			   %scan(&paras,&count," ")=&rhs;
			   fit %scan(&paras,&count," ")/ gmm kernel=QS;
			   ods output ParameterEstimates=estimates&count  ResidSummary=fitout;
			run; 

			%let paraname=%scan(&paras,&count," ");
			data estimates&count;
			set estimates&count;
			where parameter="b0";
			paraname="&paraname";
			ind=&count;
			run;
		%end;
   /* end if &returntype=alpha;*/
	%end;
	/*
	data tmp; length paraname $ 10; 
	 set estimates1-estimates&count; 
	 stderr=put(tvalue,7.2); if probt<0.1 and port="port&nport._1" then p='*  ';
	 if probt<0.05 and port="port&nport._1" then p='** '; if probt<0.01 and port="port&nport._1" then p='***';
	 STD=compress('('||stderr||p||')'); PARAM=compress(put(estimate,7.2));
	run;
	*/
     %if &formatt=1 %then %do;
	 data tmp; length paraname $ 20; 
	 set estimates1-estimates&count; 
	 estimate=estimate;
	 stderr=put(tvalue,7.3); 
     if probt<0.1 then p='*  ';
	 if probt<0.05  then p='** '; if probt<0.01  then p='***';
     STD=compress('('||stderr||p||')');
     PARAM=compress(put(estimate,7.3));
	 run;
     %end;
     %else %do;
     data tmp; length paraname STD $ 20; 
	 set estimates1-estimates&count; 
	 estimate=estimate;
	 stderr=put(tvalue,7.3); if probt<0.1 and port="port&nport._1" then p='*  ';
	 if probt<0.05 and port="port&nport._1" then p='** '; if probt<0.01 and port="port&nport._1" then p='***';
	 STD=compress(stderr); 
     PARAM=compress(put(estimate,7.3));
	 run;
     %end;


	data tmp1a; set tmp; keep port parameter coef _name_ paraname ind; 
	 _name_='PARAM'; coef=put(PARAM,12.2); run;

	data tmp1b; set tmp; keep port parameter coef _name_ paraname ind;
	 _name_='STD'; coef=STD; run;

	%if &layout=v %then %do;

		proc sort data=tmp1a; by port; run;
		proc sort data=tmp1b; by port; run;

		 proc transpose data=tmp1a out=tmp1a0;  
		   by port;
		   id paraname;
		   var coef;
		run;
		 proc transpose data=tmp1b out=tmp1b0;  
		   by port;
		   id paraname;
		   var coef;
		run;



		%if &selectport=1 %then %do;
			%if &noname=0 %then %do;
			data estimates(drop=_NAME_); set 
			tmp1a0(where=(port in ("&portchoice")))  tmp1b0(where=(port="&portchoice"));  run;
			%end;

			%else %do;
			data estimates(drop=_NAME_); set 
			tmp1a0(where=(port in ("&portchoice")))  tmp1b0(where=(port="&portchoice")); drop port; run;
			%end;
		%end;
		%else %do; 
			%if &noname=0 %then %do;
			data estimates(drop=_NAME_); set tmp1a0(where=(port not in ("port&nport" "port&nport._1")))  
			tmp1a0(where=(port in ("port&nport" "port&nport._1")))  tmp1b0(where=(port="port&nport._1"));  run;
			%end;

			%else %do;
			data estimates(drop=_NAME_); set tmp1a0(where=(port not in ("port&nport" "port&nport._1")))  
			tmp1a0(where=(port in ("port&nport" "port&nport._1")))  tmp1b0(where=(port="port&nport._1")); drop port; run;

			%end;

		%end;

    /*end layout=v;*/
	%end;


	%if &layout=h %then %do;

		proc sort data=tmp1a; by ind paraname; run;
		proc transpose data=tmp1a out=tmp1a0;  
		   by ind paraname;
		   id port;
		   var coef;
		run;
		proc sort data=tmp1b; by ind paraname; run;
		proc transpose data=tmp1b out=tmp1b0;  
		   by ind paraname;
		   id port;
		   var coef;
		run;

		%if &selectport=1 %then %do;
			%if &noname=0 %then %do;
			data estimates(drop=ind);
			merge 
			tmp1a0(keep=ind paraname &portchoice drop=_name_) 
			tmp1b0(keep=ind paraname &portchoice rename=(&portchoice=&portchoice.t) drop=_name_);
			by ind;
			run;
			%end;
			%else %do;
		    data estimates(drop=ind paraname);
			merge 
			tmp1a0(keep=ind paraname &portchoice drop=_name_) 
			tmp1b0(keep=ind paraname &portchoice rename=(&portchoice=&portchoice.t) drop=_name_);
			by ind;
			run;
		    %end;
		%end;

		%else %do;
	      %if &keepallt=0 and &subcount<&npre %then %do;
			%if &noname=0 %then %do;
			data estimates(drop=ind);
			merge tmp1a0(drop=port&nport port&nport._1 _name_) 
			tmp1a0(keep=ind paraname port&nport port&nport._1 drop=_name_) 
			tmp1b0(keep=ind paraname port&nport._1 rename=(port&nport._1=port&nport._1t) drop=_name_);
			by ind;
			run;
			%end;
			%else %do;
			data estimates(drop=ind paraname);
			merge tmp1a0(drop=port&nport port&nport._1 _name_) 
			tmp1a0(keep=ind paraname port&nport port&nport._1 drop=_name_) 
			tmp1b0(keep=ind paraname port&nport._1 rename=(port&nport._1=port&nport._1t) drop=_name_);
			by ind;
			run;
			%end;
	      %end;
		  %else %do;
	        %if &noname=0 %then %do;
			data estimatesa(drop=ind);
			merge tmp1a0(drop=port&nport port&nport._1 _name_) 
			tmp1a0(keep=ind paraname port&nport port&nport._1 drop=_name_);
			by ind;
			run;
			data estimatesb(drop=ind);
			merge tmp1b0(drop=port&nport port&nport._1 _name_) 
			tmp1b0(keep=ind paraname port&nport port&nport._1 drop=_name_); 
			by ind;
			run;
			data estimates;
			set estimatesa
			estimatesb;
			run;
			%end;
			%else %do;
	        data estimatesa(drop=ind);
			merge tmp1a0(drop=port&nport port&nport._1 _name_) 
			tmp1a0(keep=ind paraname port&nport port&nport._1 drop=_name_);
			by ind;
			run;
			data estimatesb(drop=ind);
			merge tmp1b0(drop=port&nport port&nport._1 _name_) 
			tmp1b0(keep=ind paraname port&nport port&nport._1 drop=_name_); 
			by ind;
			run;
			data estimates(drop=paraname);
			set estimatesa
			estimatesb;
			run;
			%end;
	      %end;
	    %end;
		 /*end layout=h;*/
	%end;

	%if &layout=v %then %do;
		%if &subcount=0 %then %do;
		data estall;
		set estimates;
		run;
		%end;
		%else %do;
		data estall;
		merge estall estimates;
		run;
		%end;
	%end;
	%else %do;
		%if &subcount=0 %then %do;
		data estall;
		set estimates;
		run;
		%end;
		%else %do;
		data estall;
		set estall estimates;
		run;
		%end;
	%end;
        %let subcount=%eval(&subcount+1); 
/*The end below is for do loop through subcount;*/
%end;

data &outname;
set estall;
run;


ods exclude none; 
ods results;


%if &cleanup=1 %then %do;
proc datasets nolist;
delete estimates: tmp1a tmp1b fitout ewretdat ewretdat2 port0 portret;
run;quit;
%end;


%mend;


