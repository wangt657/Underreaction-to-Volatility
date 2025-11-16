%macro regression(indata, depvar, indepvars, nw=1, outname=outest, star=1);
/*run simple regressions such as time series regressions*/

ods exclude all;
ods noresults;

%local count;
%local thisvar;
%local rhs;
%let count=0;

%do %while(%qscan(&indepvars,&count+1,%str( )) ne %str());

%let count = %eval(&count+1); 
%let thisvar=%scan(&indepvars,&count," ");
%if &count=1 %then %do;
%let rhs=b0+b1*&thisvar; 
%end;
%else %do;
%let rhs=&rhs+b&count.*&thisvar; 
%end;

%end;

%put &rhs;

proc model data=&indata;    
  instruments &indepvars;
   &depvar=&rhs;   
   fit &depvar / gmm kernel=(bart,&nw,0);
   ods output ParameterEstimates=estimates ResidSummary=fit1;
run; 

%let count=0;

%do %while(%qscan(&indepvars,&count+1,%str( )) ne %str());

%let count = %eval(&count+1); 

%let paraname=%scan(&indepvars,&count," ");
data estimates;
set estimates;
if _n_=1 then paraname="intercept";
else if _n_=&count+1 then
paraname="&paraname";
ind=_n_;
run;

%end;

%if &star=1 %then %do;
data tmp0;  set estimates; 
 stderr=put(tvalue,7.2); if probt<0.1 then p='*  ';
 if probt<0.05  then p='** '; if probt<0.01  then p='***';
 STD=compress('('||stderr||p||')'); 
 PARAM=compress(put(estimate,7.2));
 N=compress(put(df+1,8.0));
run;
%end;
%if &star=0 %then %do;
data tmp0;  set estimates; 
 stderr=put(tvalue,7.2); if probt<0.1 then p='*  ';
 if probt<0.05  then p='** '; if probt<0.01  then p='***';
 STD=compress('('||stderr||')'); 
 PARAM=compress(put(estimate,7.2));
 N=compress(put(df+1,8.0));
run;
%end;

data tmp1a; set tmp0; keep  coef _name_ paraname ind; 
 format paraname $18.;
 _name_='PARAM'; coef=put(PARAM,12.2); run;

data tmp1b; set tmp0; keep  coef _name_ paraname ind;
 format paraname $18.;
 _name_='STD'; coef=STD; run;

data tmp1c; set fit1; paraname="rsq"; coef=put(rsquare,12.3); ind=99; keep paraname coef ind; run; 
data &outname; set tmp1a tmp1b tmp1c;  run;
proc sort data= &outname; by ind _name_; run;


ods exclude none;
ods results;

%mend;
