%macro skewness(beginyear, endyear);

%local START END sfilter msfvars msevars i;

ods exclude all;
ods noresults;
options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;

%let START=01JAN&beginyear;  
%let END  =31DEC&endyear;
%let sfilter = (exchcd in (1 2 3) and shrcd in (10,11) and ret>=-1);
%let msfvars = permno date ret;
%let msevars = exchcd shrcd;

%crspmerge(s=d,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

proc sql;
	create table crsp_d
	as select a.*, b.mktrf, b.smb,  b.hml, a.ret-b.rf as exret
	from crsp_d a left join ff.factors_daily b 
	on a.date=b.date;
quit;
proc sort data=crsp_d; by permno; run;
	
/*%do i= 1 %to 480;*/
%do i=1 %to 504;

	%let monthstart=%sysfunc(intnx(month,"&START"d,&i-2,E));
	%let monthend=%sysfunc(intnx(month,"&START"d,&i+58,E));
			
	%put &i;
	%put %sysfunc(putn(&monthstart,yymmddd10.));
	%put %sysfunc(putn(&monthend,yymmddd10.));
	
	proc reg data=crsp_d(where=(not missing(exret) and not missing(mktrf) and not missing(smb) and not missing(hml) and &monthstart<date<=&monthend)) noprint;
	by permno;
	model exret=mktrf smb hml;
	output out=iret residual=iret;
	run;
	data iret; set iret; r2=iret**2; r3=iret**3; run;
	
	proc means data=iret noprint; by permno; var r2 r3; output out=moments mean=r2 r3; run; 
	data momentssave&i; set moments; date=&monthend; format date yymmdd10.; drop _type_; run;
	
%end;

data storage.moments;
set momentssave:;
run;

proc sort data=storage.moments; by date; run;


PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;
PROC DATASETS LIB=work NOlist MEMTYPE=view kill;RUN; QUIT;

ods exclude none;
ods results;

%mend;




