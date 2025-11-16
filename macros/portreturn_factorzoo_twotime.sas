%macro portreturnzoo_twotime(presortv, sortv, begindate, vw, retname, nw, nm, 
inname, enddate='1jan2018'd, doublesort=1, 
weightvar=me, ngroup=10, nds=5, shortversion=1,  keepportret=0,
portretname=portret, msfretname=msfret, datename=rankdate, indepsort=0, indeprange=na, factormodel=ff6,
nwkernel=(bart,&nw,0), begindatealf='1jan1900'd, enddatealf='1jan2050'd);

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
as select distinct a.*, b.rf*100 as rf, b.mktrf*100 as mktrf, b.umd*100 as umd, 
b.hml*100 as hml, b.smb*100 as smb
from ewretdat2 a left join 
(select *, intnx('month',dateff,0,'E') as monthenddate from ff.factors_monthly where dateff>&begindate ) b
on a.&datename=b.monthenddate;
quit;

proc sql;
create table ewretdat2
as select distinct a.*, b.rmw, b.cma,b.smb as smb5
from ewretdat2 a left join storage.ff5f b
on a.&datename=b.monthend;
quit;

proc sql;
create table ewretdat2
as select distinct a.*, b.r_me, r_ia, r_roe, r_eg,mgmt, perf,hml_devil,fin, pead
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
proc reg data=ewretdat2 outest=betas;
   by port;
   model exret= mktrf hml smb5 rmw cma umd;
run;

proc sql;
create table ewretdat3
as select a.*, a.exret-a.mktrf*b.mktrf-a.hml*b.hml-a.smb5*b.smb5-a.rmw*b.rmw-a.cma*b.cma-a.umd*b.umd as res
from ewretdat2 a left join betas b 
on a.port=b.port
order by a.port;
run;

proc model data=ewretdat3(where=(&enddatealf>=&datename>=&begindatealf));
   by port;
   instruments /intonly ;
   res=b0;
   fit res/ gmm kernel=&nwkernel vardef=n;
   ods output ParameterEstimates=estimates  ResidSummary=fitout;
run;
%end; 
%else %if &factormodel=q %then %do;
proc reg data=ewretdat2 outest=betas;
   by port;
   model exret= mktrf r_me r_ia r_roe ;
run;

proc sql;
create table ewretdat3
as select a.*, a.exret-a.mktrf*b.mktrf-a.r_me*b.r_me-a.r_ia*b.r_ia-a.r_roe*b.r_roe as res
from ewretdat2 a left join betas b 
on a.port=b.port
order by a.port;
run;

proc model data=ewretdat3(where=(&enddatealf>=&datename>=&begindatealf));
   by port;
   instruments /intonly ;
   res=b0;
   fit res/ gmm kernel=&nwkernel vardef=n;
   ods output ParameterEstimates=estimates  ResidSummary=fitout;
run;
%end;
%else %if &factormodel=bs6 %then %do;
proc reg data=ewretdat2 outest=betas;
   by port;
   exret= mktrf smb hml_devil r_ia r_roe umd;
run; 

proc sql;
create table ewretdat3
as select a.*, a.exret-a.mktrf*b.mktrf-a.smb*b.smb-a.hml_devil*b.hml_devil-a.r_ia*b.r_ia-a.r_roe*b.r_roe-a.umd*b.umd as res
from ewretdat2 a left join betas b 
on a.port=b.port
order by a.port;
run;

proc model data=ewretdat3(where=(&enddatealf>=&datename>=&begindatealf));
   by port;
   instruments /intonly ;
   res=b0;
   fit res/ gmm kernel=&nwkernel vardef=n;
   ods output ParameterEstimates=estimates  ResidSummary=fitout;
run;
%end;
%else %if &factormodel=m6 %then %do;
proc model data=ewretdat2 outest=betas;
   by port;
   exret= mktrf smb mgmt perf fin pead;
run; 

proc sql;
create table ewretdat3
as select a.*, a.exret-a.mktrf*b.mktrf-a.smb*b.smb-a.mgmt*b.mgmt-a.perf*b.perf-a.fin*b.fin-a.pead*b.pead as res
from ewretdat2 a left join betas b 
on a.port=b.port
order by a.port;
run;

proc model data=ewretdat3(where=(&enddatealf>=&datename>=&begindatealf));
   by port;
   instruments /intonly ;
   res=b0;
   fit res/ gmm kernel=&nwkernel vardef=n;
   ods output ParameterEstimates=estimates  ResidSummary=fitout;
run;
%end;
%else  %do;
proc model data=ewretdat2;
   by port;
   instruments /intonly;
   exret=b0;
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
