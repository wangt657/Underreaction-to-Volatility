%macro crsreg(dataname, depvar, form_date, indepvars, outputname, nsubsample, subsample, prevar, filters, nw, enddate='1jan2050'd, begindate='1jan1997'd, nedf=50, nsubsample0=5, prevar0=me, doublesort=0, cleanup=1, showint=1, weighted=0, weightvar=me, showstar=1, digit=2);
 
ods exclude all; 
ods noresults;
%local count paraname indepvars;

proc sort data=&dataname; by &form_date; run;

%if &doublesort=1 %then %do;
proc rank data=&dataname(where=(&filters and &enddate>&form_date>&begindate)) group=&nsubsample0 out=tmp;
by  &form_date;
var &prevar0;
ranks prerank0;
run;
proc sort data=tmp; by &form_date prerank0; run;
proc rank data=tmp group=&nsubsample out=tmp;
by  &form_date prerank0;
var &prevar;
ranks prerank;
run;
%end;

%else %do;
proc rank data=&dataname(where=(&filters and &enddate>&form_date>&begindate)) group=&nsubsample out=tmp;
by  &form_date;
var &prevar;
ranks prerank;
run;
%end;

%if &weighted=0 %then %do;
proc reg data=tmp(where=(prerank in (&subsample))) noprint adjrsq outest=tmpcrs;
by &form_date;
model &depvar=&indepvars;
run;
%end;
%else %do;
proc reg data=tmp(where=(prerank in (&subsample))) noprint adjrsq outest=tmpcrs;
by &form_date;
model &depvar=&indepvars;
 weight &weightvar;
run;
%end;

proc datasets;
delete estimates:;
run;

data tmp1d(keep=&form_date nobs);
set tmpcrs;
nobs=_P_+_EDF_;
run;

proc means data=tmp1d noprint; var nobs; output out=tmp1d max=maxn min=minn; run;

proc sort data=tmpcrs; by &form_date; run;

%if &showint=1 %then %do;
%let indepvars=intercept &indepvars _adjrsq_;
%end;
%else %do;
%let indepvars=&indepvars _adjrsq_;
%end;

%let count=0;

%do %while(%qscan(&indepvars,&count+1,%str( )) ne %str());

%let count = %eval(&count+1); 
 %put &count;
 %put %scan(&indepvars,&count," ");

proc model data=tmpcrs(where=(_EDF_>=&nedf));
   instruments /intonly;
   %scan(&indepvars,&count," ")=b&count;
   fit %scan(&indepvars,&count," ")/ gmm kernel=(bart,&nw,0) vardef=n;
   ods output ParameterEstimates=estimates&count;
run; 

%let paraname=%scan(&indepvars,&count," ");
data estimates&count;
set estimates&count;
paraname="&paraname";
ind=&count;
run;

%end;

%if &showstar=1 %then %do;
data tmp0; length paraname $18; set estimates1-estimates&count; 
 stderr=put(tvalue,7.&digit); if probt<0.1 then p='*  ';
 if probt<0.05  then p='** '; if probt<0.01  then p='***';
 STD=compress('('||stderr||p||')'); 
 PARAM=compress(put(estimate,7.&digit));
 N=compress(put(df+1,8.0));
run;
%end;
%else %do;
data tmp0; length paraname $18; set estimates1-estimates&count; 
 stderr=put(tvalue,7.&digit); if probt<0.1 then p='*  ';
 if probt<0.05  then p='** '; if probt<0.01  then p='***';
 STD=compress('('||stderr||')');
 PARAM=compress(put(estimate,7.&digit));
 N=compress(put(df+1,8.0));
run;
%end;

data tmp1a; set tmp0; keep parameter coef _name_ paraname ind; 
 format paraname $18.;
 _name_='PARAM'; coef=put(PARAM,12.&digit); run;

data tmp1b; set tmp0; keep parameter coef _name_ paraname ind;
 format paraname $18.;
 _name_='T'; coef=STD; run;

 data tmp1c; set tmp0(where=(paraname="_adjrsq_")); keep parameter coef _name_ paraname ind;
 format paraname $18.;
 _name_='Total'; coef=N; run;

 data tmp1e; set tmp1d;
 keep paraname parameter ind _name_ coef;
 paraname="maxobs"; parameter="b100"; ind=100; _name_="maxobs"; coef=put(maxn,8.0);
 run;
 data tmp1f; set tmp1d;
 keep paraname parameter ind _name_ coef;
 paraname="minobs"; parameter="b100"; ind=100; _name_="minobs"; coef=put(minn,8.0);
 run;


data est&outputname; set tmp1a tmp1b tmp1c tmp1e tmp1f;  run;
proc sort data= est&outputname; by paraname _name_; run;

ods exclude none;
ods results;

%if &cleanup=1 %then %do;
proc datasets nolist;
delete estimates: tmp1: tmpcrs;
run;quit;
%end;

%mend;
