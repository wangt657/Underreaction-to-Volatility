%macro portchar(presortv, sortv, begindate, vw, varlist, nw, nm, inname, enddate='1jan2016'd, 
 doublesort=1, weightvar=me, ngroup=10, nds=10, datename=rankdate, sumstat=mean, percvalue=false);


ods exclude all;
ods noresults;
%local ngroup1 countin thischar;
%let ngroup1=%eval(&ngroup-1);

proc sort data=&inname; by &datename; run;

proc rank data=&inname(where=(&enddate>&datename>&begindate)) group=&nds out=port0;
by &datename;
var &presortv;
ranks prerank;
run;

data port0;
set port0;
sortvar=&sortv;
run;

proc sort data=port0; by &datename prerank; run;

%if &doublesort=1 %then %do;
proc rank data=port0 group=&ngroup out=port0;
by &datename prerank;
var sortvar;
ranks rank;
run;
%end;
%else %do;
proc rank data=port0 group=&ngroup out=port0;
by &datename;
var sortvar;
ranks rank;
run;
%end;

proc sort data=port0 nodupkey; by &datename rank permno; run;

%if &vw=1 %then %do;
proc means data=port0 noprint; var &varlist; weight &weightvar; by &datename rank; output out=portret mean=&varlist; run;
%end;
%else %do;
proc means data=port0 noprint; var &varlist;                    by &datename rank; output out=portret &sumstat=&varlist; run;
%end;

data portret;
set portret;
rankp=compress('port'||put(rank+1,3.0));
run;

%let countin=0;

%do %while(%qscan(&varlist,&countin+1,%str( )) ne %str());

%let countin = %eval(&countin+1); 

%let thischar=%scan(&varlist,&countin," ");



proc transpose data=portret out=ewretdat; 
   by &datename;
   id rankp;
   var &thischar;
run;

%if &percvalue=true %then %do;
data ewretdat;
    set ewretdat;
    
    /* Calculate the sum of all port variables */
    sum_ports = 0;
    %do i = 1 %to &ngroup;
        sum_ports + port&i;
    %end;

    /* Replace original values with port&i / sum_ports */
    %do i = 1 %to &ngroup;
        port&i = port&i / sum_ports;
    %end;

    /* Drop the sum_ports variable if not needed */
    drop sum_ports;
run;
%end;

data ewretdat2;
set ewretdat;
port&ngroup._1=port&ngroup-port1;
run;

data storage.charstore;
set ewretdat2;
run;

proc transpose data=ewretdat2 out=ewretdat2(drop=_label_) name=port;
by &datename;
var port: ;
id _name_;
run;


proc sort data=ewretdat2; by port &datename; run;

proc model data=ewretdat2;
   by port;
   instruments /intonly;
   &thischar=b0;
   fit &thischar/ gmm kernel=(bart,&nw,0) vardef=n;
   ods output ParameterEstimates=estimates  ResidSummary=fitout;
run; 

data estimates&countin;
set estimates;
ls=length(port);
keep parameter port estimate tvalue ls;
run;
proc sort data=estimates&countin; by ls port; run;

proc transpose data=estimates&countin(drop=ls) out=estimates&countin(drop=_label_ parameter);  
   by parameter;
   id port;
   var estimate tvalue;
run;


data estimates&countin;
merge estimates&countin(where=(_name_="Estimate")) 
estimates&countin(where=(tname="tValue") keep=port&ngroup._1 _name_ rename=(port&ngroup._1=tstat _name_=tname));
paraname="&thischar";
drop tname;
run;


%end;

data charestimates;
length paraname $18;
set estimates1-estimates&countin;
run;



ods exclude none;
ods results;
%mend;
