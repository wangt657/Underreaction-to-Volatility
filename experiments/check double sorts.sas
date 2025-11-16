%let begindate='1jan1986'd;
%let enddate= '31dec2020'd;

%let dataname=vixbeta2;
%let prevar=niyear;
%let sortvar1=vixbeta;
%let filters=not missing(&prevar) and not missing(&sortvar1);
%let form_date=rankdate;
%let npre2=5;
%let npre=3;
%let prevar2=meone;
%let nport=5;
%let paras=ret;
%let nmin=30;

proc sort data=vixbeta2; by rankdate; run;

%if &presortlevel=single %then %do;
proc rank data=&dataname(where=(&begindate<=&form_date<=&enddate and &filters and not missing(&prevar)
 and not missing(&sortvar1))) group=&npre out=tmp;
by &form_date;
var &prevar;
ranks prerank;
run;
%end;
%else %do;
proc rank data=&dataname(where=(&begindate<=&form_date<=&enddate and &filters and not missing(&prevar2)
 and not missing(&prevar) and not missing(&sortvar1))) group=&npre2 out=tmp;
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

proc rank data=tmp group=&nport out=port0;
by  &form_date;
var &sortvar1;
ranks rank;
run;


%put &paras;
proc means data=&dataname; var &paras; run;
proc means data=port0; var &paras; run;
%put &paras;

proc sort data=port0(rename=(&form_date=form_date)); by form_date prerank rank; run;
%if &valueweight=1 %then %do;
proc means data=port0(where=(&begindate<=form_date<=&enddate and not missing(me))) noprint; var &paras; weight me; by form_date prerank rank; output out=portret mean=&paras; run;
%end;
%else %do;
proc means data=port0(where=(&begindate<=form_date<=&enddate)) noprint; var &paras; by form_date prerank rank; output out=portret mean=&paras; run;
%end;

data portret;
set portret;
where _freq_>=10;
format form_date yymmdd8.;
run;

proc sort data=portret; by prerank rank; run;
proc means data=portret noprint; by prerank rank; var _freq_; output out=obscount mean=N; run;

data obscount;
set obscount;
rankp=compress('port'||put(rank+1,3.0));
run;
		
proc transpose data=obscount out=obscount;  
	   by prerank;
	   id rankp;
	   var N;
run;


data portretsub(drop=prerank);
		set portret;
		where prerank=2;
run;

proc sort data=portretsub; by form_date; run;
	    data portretsub;
		set portretsub;
		rankp=compress('port'||put(rank+1,3.0));
run;

proc transpose data=portretsub out=ewretdat;  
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


data tmp; set ewretdat2; where port5_1=.; run;		
