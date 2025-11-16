%let START=01JAN1986;  
%let END  =31DEC2020;
%let sfilter = (exchcd in (1 2 3) and shrcd in (10,11));
%let msfvars = permno date ret;
%let msevars = exchcd shrcd;

%crspmerge(s=m,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

data crsp_m; set crsp_m; lagmonthend=intnx('month',date,-1,'E');run;

data tmp; set vixbeta; where missing(itoyear2) and not missing(niyear2); run;

data vixbeta; 
set storage.vixbetacrs(where=(exchcd^=3 and 
filterprc>5 and not missing(meone)  and rankdate>'1jan1986'd and niyear>0));
me=meone;
netito= niyear-itoyear; *max(0, min(niyear, niyear-itoyear));
netito2=min(niyear2, sum(niyear2,-itoyear2));
*if dsir=. then dsir=0;
run;

data vixbeta0; 
set storage.vixbetacrs(where=(exchcd^=3 and 
filterprc>5 and not missing(meone)  and rankdate>'1jan1986'd and niyear<0));
me=meone;
netito=min(niyear, niyear-itoyear);
netito2=min(niyear2, sum(niyear2,-itoyear2));
mer=-1;
*if dsir=. then dsir=0;
run;

proc sort data=vixbeta nodupkey; by rankdate permno; run;
proc rank data=vixbeta groups=3 out=vixbeta; 
by rankdate;
var netito;
ranks mer;
run;
data vixbeta; set vixbeta vixbeta0; run;

proc sort data=vixbeta; by rankdate mer; run;

proc rank data=vixbeta groups=5 out=vixbeta; 
by rankdate mer;
var vixbeta;
ranks vixr;
run;


proc sort data=vixbeta; by rankdate mer vixr; run;
proc means data=vixbeta(where=(not missing(meone))) noprint; 
by rankdate mer vixr; var ret; weight meone;output out=vixport mean=ret; run;
	   * weight meone;
	
data vixport;
set vixport;
rankp=compress('port'||put(vixr+1,3.0));
run;

proc transpose data=vixport out=ewretdat;
   by rankdate mer;
   id rankp;
   var ret;
run;	

data ewretdat;set ewretdat; port5_1=port5-port1;run;

proc sort data=ewretdat; by mer; run;
	
proc model data=ewretdat;
   by mer;
   instruments /intonly;
   port5_1=b0;
   fit port5_1/ gmm kernel=qs vardef=n;
   ods output ParameterEstimates=estimates;
run; 	


data cboe; set cboe.cboe; monthend=intnx('month',date,0,'E'); keep date monthend vxo; run;
proc sort data=cboe nodupkey; by monthend descending date; run;
proc sort data=cboe nodupkey; by monthend; run;

proc sql;
create table ewretdat 
as select a.*, b.vxo, b.vxo**2 as vxo2
from ewretdat a left join cboe b 
on a.rankdate=b.monthend; 
quit;
proc sort data=ewretdat; by mer rankdate; run;
proc model data=ewretdat;
   by mer;
   instruments vxo ;
   port5_1=b0+b1*vxo;
   fit port5_1/ gmm kernel=qs vardef=n;
   ods output ParameterEstimates=estimates;
run; 	


