proc sql;
create table indret
as select a.*, b.dvix, b.mktrf, intnx('month',a.date,0,'E') as rankdate
from storage.ff49ind a inner join storage.vixfactorday1 b 
on a.date=b.futdate;
quit;


proc sort data=indret; by industry rankdate; run;


proc reg data=indret(where=(not missing (ret) and not missing(dvix))) noprint edf outest=industry_vixbeta;
      model ret=mktrf dvix;
	  by industry rankdate;
run;

proc sql;
create table industry_vixbeta
as select distinct a.*, exp(sum(log(1+b.ret/100)))-1 as ret
from industry_vixbeta(keep=industry rankdate dvix) a left join
 storage.ff49ind(where=(date>'1jan1986'd) keep=date ret industry) b 
on a.industry=b.industry
and intck('month',a.rankdate,b.date)=1
group by a.industry, a.rankdate;
quit;


proc sort data=industry_vixbeta; by rankdate; run;
proc rank data=industry_vixbeta groups=5 out=vixbeta; 
by rankdate;
var dvix;
ranks vixr;
run;

proc sort data=vixbeta; by rankdate vixr; run;

proc sort data=vixbeta; by rankdate vixr; run;
proc means data=vixbeta noprint; by rankdate vixr; var ret ;
  output out=vixport mean=ret ; run;
	   
	
data vixport;
set vixport;
rankp=compress('port'||put(vixr+1,3.0));
run;

proc transpose data=vixport out=ewretdat;
   by rankdate;
   id rankp;
   var ret  ;
run;	

data ewretdat;set ewretdat; port5_1=port5-port1;run;

	
proc model data=ewretdat;
   instruments /intonly;
   port5_1=b0;
   fit port5_1/ gmm kernel=qs vardef=n;
   ods output ParameterEstimates=estimates;
run; 	

