%macro portreturnzoo_nyse(presortv, sortv, begindate, vw, retname, nw, nm, 
inname, enddate='1jan2018'd, doublesort=1, 
weightvar=me, ngroup=10, nds=5, shortversion=1,  keepportret=0,
portretname=portret, msfretname=msfret, datename=rankdate, indepsort=0, indeprange=na, factormodel=ff6,
nwkernel=(bart,&nw,0));

ods exclude all;
ods noresults;
%local ngroup1;
%let ngroup1=%eval(&ngroup-1);

proc sort data=&inname; by &datename; run;

proc rank data=&inname(where=(&enddate>=&datename>=&begindate)) group=&nds out=port0;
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

%else %if &indepsort=1 %then %do;
        
    proc rank data=port0 group=&ngroup out=port0;
	by &datename;
	var sortvar;
	ranks rank;
	run;
	
	data port0; set port0; where prerank in (&indeprange); run;

%end;

%else %do;
	proc rank data=port0 group=&ngroup out=port0;
	by &datename;
	var sortvar;
	ranks rank;
	run;
%end;

proc sql;
    create table port0
    as select distinct a.rank, a.&datename, a.permno, intnx('month',b.date,0,'E') as date, b.&retname as ret, b.me
    from port0 as a, 
    storage.&msfretname(keep=monthend date permno &retname me lead where=(&enddate+365>date>&begindate and lead<=&nm)) as b
    where a.permno=b.permno
    and a.&datename=b.monthend;
quit;

proc sort data=port0 nodupkey; by date &datename rank permno; run;

%if &vw=1 %then %do;
proc means data=port0 noprint; var ret; weight &weightvar; by date &datename rank; output out=portret1 mean=ret; run;
%end;
%else %do;
proc means data=port0 noprint; var ret;                    by date &datename rank; output out=portret1 mean=ret; run;
%end;

proc sort data=portret1; by date rank;run;
 
proc means data=portret1 noprint;
  by date rank;
    var ret;
    output out = portret mean= ret;
run;

data portret;
set portret(rename=(date=&datename));
ret=ret*100;
rankp=compress('port'||put(rank+1,3.0));
run;


proc transpose data=portret out=ewretdat;
   by &datename;
   id rankp;
   var ret;
run;


data ewretdat2;
set ewretdat;
port&ngroup._1=port&ngroup-port1;
run;

proc transpose data=ewretdat2 out=ewretdat2(drop=_label_) name=port;
by &datename;
var port: ;
id _name_;
run;

proc sql;
create table ewretdat2
as select distinct a.*, b.rf*100 as rf, b.mktrf*100 as mktrf
from ewretdat2 a left join 
(select *, intnx('month',dateff,0,'E') as monthenddate from ff.factors_monthly where dateff>&begindate ) b
on a.&datename=b.monthenddate;
quit;

proc sql;
create table ewretdat2
as select distinct a.*, b.op*100 as rmw, b.inv*100 as cma, b.whml*100 as hml, b.hmldevil*100 as hmldevil, b.smball*100 as smb
from ewretdat2 a left join storage.ff_factors_nyse b
on a.&datename=b.monthend;
quit;
proc sql;
create table ewretdat2
as select distinct a.*, b.eg*100 as r_eg, b.roe*100 as r_roe
from ewretdat2 a left join storage.hxz_nyse b
on a.&datename=b.monthend;
quit;
proc sql;
create table ewretdat2
as select distinct a.*, b.umd*100 as umd
from ewretdat2 a left join storage.umd_nyse b
on a.&datename=b.monthend;
quit;

proc sql;
create table ewretdat2
as select distinct a.*, mgmt, perf, fin, pead
from ewretdat2 a left join storage.factorzoo b
on a.&datename=b.monthend;
quit;


data ewretdat2;
set ewretdat2;
if port="port&ngroup._1" then exret=ret;
else exret=ret-rf;
run;

/*Keep the portfolio return data;*/

%if &keepportret=1 %then %do;
data storage.&portretname;
set ewretdat2;
retdate=&datename;
rankdate=intnx('month',&datename,-1,'E');
run;
%end;


proc sort data=ewretdat2; by port &datename; run;

proc model data=ewretdat2;
   by port;
   instruments /intonly;
   ret=b0;
   fit ret/ gmm kernel=&nwkernel vardef=n;
   ods output ParameterEstimates=estimates  ResidSummary=fitout;
run; 

data estimates1;
set estimates;
ls=length(port);
keep parameter port estimate tvalue ls;
run;
proc sort data=estimates1; by ls port; run;

proc transpose data=estimates1(drop=ls) out=estimates1(drop=_label_ parameter);  
   by parameter;
   id port;
   var estimate tvalue;
run;
%if &factormodel=ff6 %then %do;
proc model data=ewretdat2;
   by port;
   instruments mktrf hml smb rmw cma umd;
   exret=b0+b1*mktrf+b2*hml+b3*smb+b4*rmw+b5*cma+b6*umd;
   fit exret/ gmm kernel=&nwkernel vardef=n;
   ods output ParameterEstimates=estimates  ResidSummary=fitout;
run;
%end; 
%else %if &factormodel=q %then %do;
proc model data=ewretdat2;
   by port;
   instruments mktrf smb cma r_roe r_eg;
   exret=b0+b1*mktrf+b2*smb+b3*cma+b5*r_roe+b*r_eg;
   fit exret/ gmm kernel=&nwkernel vardef=n;
   ods output ParameterEstimates=estimates  ResidSummary=fitout;
run; 
%end;
%else %if &factormodel=bs6 %then %do;
proc model data=ewretdat2;
   by port;
   instruments mktrf smb hmldevil cma r_roe umd;
   exret=b0+b1*mktrf+b2*smb+b3*hmldevil+b4*cma+b5*r_roe+b6*umd;
   fit exret/ gmm kernel=&nwkernel vardef=n;
   ods output ParameterEstimates=estimates  ResidSummary=fitout;
run; 
%end;
%else %if &factormodel=m6 %then %do;
proc model data=ewretdat2;
   by port;
   instruments mktrf smb mgmt perf fin pead;
   exret=b0+b1*mktrf+b2*smb+b3*mgmt+b4*perf+b5*fin+b6*pead;
   fit exret/ gmm kernel=&nwkernel vardef=n;
   ods output ParameterEstimates=estimates  ResidSummary=fitout;
run; 
%end;
%else  %do;
proc model data=ewretdat2;
   by port;
   instruments mktrf smb fin pead;
   exret=b0+b1*mktrf+b2*smb+b3*fin+b4*pead;
   fit exret/ gmm kernel=&nwkernel vardef=n;
   ods output ParameterEstimates=estimates  ResidSummary=fitout;
run; 
%end;


data estimates2;
set estimates;
where parameter="b0";
ls=length(port);
keep parameter port estimate tvalue ls;
run;
proc sort data=estimates2; by ls port; run;

proc transpose data=estimates2(drop=ls) out=estimates2(drop=_label_ parameter);  
   by parameter;
   id port;
   var estimate tvalue;
run;

/* Choose different output data formats;*/

%if &shortversion=1 %then %do;

	data estimates1;
	merge estimates1(where=(_name_="Estimate")) 
	estimates1(where=(tname="tValue") keep=port&ngroup._1 _name_ rename=(port&ngroup._1=tstat _name_=tname));
	drop tname;
	run;
	data estimates2;
	merge estimates2(where=(_name_="Estimate")) 
	estimates2(where=(tname="tValue") keep=port&ngroup._1 _name_ rename=(port&ngroup._1=tstat _name_=tname));
	drop tname;
	run;
	
	data estimates;
	set  estimates2;
	run;

%end;

%else %if &shortversion=2 %then %do;

	data estimates1;
	merge estimates1(where=(_name_="Estimate") keep=_name_ port&ngroup._1) 
	estimates1(where=(tname="tValue") keep=port&ngroup._1 _name_ rename=(port&ngroup._1=tstat _name_=tname));
	drop _name_  tname;
	run;
	data estimates2;
	merge estimates2(where=(_name_="Estimate") keep=_name_ port&ngroup._1) 
	estimates2(where=(tname="tValue") keep=port&ngroup._1 _name_ rename=(port&ngroup._1=tstat _name_=tname));
	drop _name_  tname;
	run;
	
	data estimates;
	set  estimates2;
	run;
%end;

%else %do;
	data estimates;
	set  estimates2;
	run;
%end;

ods exclude none;
ods results;

%mend;
