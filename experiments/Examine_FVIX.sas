      %let repfilter=shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3); 
      %let repdsffilter=shrcd1 in (1 2 3) and shrcd2 in (0 1 2 3);      
      %let g_suffix=full;
  
        
      %postform_portbeta(Day,vixholdbeta,keepport=1, betadata=vixbetaallstk, portname=vixportd&g_suffix, START=1jan&g_beginyear,
      END=31dec&g_endyear, filters=&repfilter, dsffilters=&repdsffilter);     



data tmp; set storage.vixportd; where port^="port5_1"; keep date port run ret mktret dvix; 
format date yymmdd10.; run;

proc transpose data=tmp out=tmp2;
by date;
id port;
var ret;
run;

proc sql;
create table tmp
as select a.*, b.dvix, b.mktret
from tmp2 a left join tmp(where=(port="port3")) b 
on a.date=b.date;
quit;  

proc reg data=tmp; 
model dvix=mktret;
output out=tmp3 residual=dvixr;
run;

	proc export data=tmp3(drop=_name_) 
	outfile="&workpath/Data/port_daily_ret.csv" dbms=csv replace; run;






data tmp; set storage.vixportdfull; where date>='1jan2001'd and port^="port5_1"; 
keep date port run ret mktret dvix; 
format date yymmdd10.; run;

proc transpose data=tmp out=tmp2;
by date;
id port;
var ret;
run;

proc sql;
create table tmp
as select a.*, b.dvix, b.mktret
from tmp2 a left join tmp(where=(port="port3")) b 
on a.date=b.date;
quit;  

proc reg data=tmp; 
model dvix=mktret;
output out=tmp3 residual=dvixr;
run;

	proc export data=tmp3(drop=_name_) 
	outfile="&workpath/Data/port_daily_ret_full.csv" dbms=csv replace; run;
	
	
	
	
