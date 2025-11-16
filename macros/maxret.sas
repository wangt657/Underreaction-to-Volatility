options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;

%let beginyear=1986;
%let endyear=2019;

%let START=01JAN&beginyear;  
%let END  =31DEC&endyear;
%let sfilter = (exchcd in (1 2 3) and shrcd in (10,11));
%let msfvars = permno date ret prc shrout;
%let msevars = exchcd shrcd;

%crspmerge(s=d,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

%let msfvars = permno date ret;
%let msevars = exchcd shrcd;

%crspmerge(s=m,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

data crsp_m; set crsp_m ;lagmonthend=intnx('month',date,-1,'E'); run;

data crsp_d; set crsp_d; prc=abs(prc); me=shrout*prc; monthend=intnx('month',date,0,'E'); 
lagmonthend=intnx('month',date,-1,'E'); run;

proc sort data=crsp_d; by permno monthend; run;

proc means data=crsp_d noprint; by permno monthend; output out=max max(ret)=maxret min(prc)=minprc mean(me)=me; run;

proc sql;
create table crsp_d2
as select a.permno,a.monthend,a.maxret,a.minprc,a.me,b.date,b.ret
from max a left join crsp_d b 
on a.permno=b.permno
and a.monthend=b.lagmonthend;
quit;

proc sql;
create table crsp_d2
as select a.*, b.mktbetasingle 
from crsp_d2 a left join storage.vixbeta b 
on a.permno=b.permno
and a.monthend=b.rankdate;
quit;

proc sql;
create table crsp_m2
as select a.permno,a.monthend,a.maxret,a.minprc,a.me,b.ret, b.date
from max a left join crsp_m b 
on a.permno=b.permno
and a.monthend=b.lagmonthend;
quit;

proc sql;
create table crsp_m2
as select a.*, b.mktbetasingle 
from crsp_m2 a left join storage.vixbeta b 
on a.permno=b.permno
and a.monthend=b.rankdate;
quit;


%let nport=5;

proc sort data=crsp_d2; by date; run;
proc rank data=crsp_d2(where=(mktbetasingle^=. and minprc>=5)) out=port0 groups=&nport;
by date;
var mktbetasingle;
ranks rank0;
run;
proc sort data=port0; by date rank0; run;
proc rank data=port0 out=port0 groups=&nport;
by date rank0;
var maxret;
ranks rank;
run;

run;
proc sort data=port0; by date rank; run;
proc means data=port0(where=(me^=.)) noprint; weight me; 
by date rank; var ret; output out=portret
mean=ret; run;

                data portret;
		set portret;
		where rank^=.;
		rankp=compress('port'||put(rank+1,3.0));
		run;
		
		proc transpose data=portret out=retdat;  
		   by date;
		   id rankp;
		   var ret;
		run;

		data retdat;
		set retdat;
		port&nport._1=port&nport-port1;
		run;

		proc transpose data=retdat out=retdat(drop=_label_) name=port;
		by date;
		var port: ;
		id _name_;
		run;

proc sql;
create table retdat 
as select a.*, b.mktrf, b.smb, b.umd, b.hml
from retdat a left join ff.factors_daily  b
on a.date=b.date;
quit;


    proc sort data=retdat; by port date; run;
	     		
	     proc model data=retdat(where=('1jan1988'd<date<'1jan2020'd));
			   by port;
			   instruments mktrf umd hml smb;
			    ret=b0+b1*mktrf+b2*umd+b3*hml+b4*smb;
			   fit ret/ gmm kernel=QS;
			   ods output ParameterEstimates=estimates1  ;
		run; quit;

proc sql;
create table maxport
as select a.date, a.port, a.ret, b.dvix, a.ret-0.26*a.mktrf as exret
from retdat(where=(port="port5_1")) a inner join storage.vixfactorday1 b 
on a.date=b.futdate;
quit;

proc rank data=maxport out=maxport groups=10; var dvix; ranks vixr; run;
proc sort data=maxport; by vixr; run;
proc means data=maxport; by vixr; var ret exret; run;

********************************************************************************;

%let nport=5;

proc sort data=crsp_m2; by date; run;
proc rank data=crsp_m2(where=(mktbetasingle^=. and minprc>=5)) out=port0 groups=&nport;
by date;
var mktbetasingle;
ranks rank0;
run;
proc sort data=port0; by date rank0; run;
proc rank data=port0 out=port0 groups=&nport;
by date rank0;
var maxret;
ranks rank;
run;

run;
proc sort data=port0; by date rank; run;
proc means data=port0(where=(me^=.)) noprint; weight me; 
by date rank; var ret; output out=portret
mean=ret; run;

                data portret;
		set portret;
		where rank^=.;
		rankp=compress('port'||put(rank+1,3.0));
		run;
		
		proc transpose data=portret out=retdat;  
		   by date;
		   id rankp;
		   var ret;
		run;

		data retdat;
		set retdat;
		port&nport._1=port&nport-port1;
		run;

		proc transpose data=retdat out=retdat(drop=_label_) name=port;
		by date;
		var port: ;
		id _name_;
		run;

proc sql;
create table retdat 
as select a.*, b.mktrf, b.smb, b.umd, b.hml
from retdat a left join ff.factors_monthly  b
on intck('month',a.date,b.date)=0;
quit;


    proc sort data=retdat; by port date; run;
	     		
	     proc model data=retdat(where=('1jan1988'd<date<'1jan2020'd));
			   by port;
			   instruments mktrf umd hml smb;
			    ret=b0+b1*mktrf+b2*umd+b3*hml+b4*smb;
			   fit ret/ gmm kernel=QS;
			   ods output ParameterEstimates=estimates1  ;
		run; quit;

data vixmonth;
set cboe.cboe;
monthend=intnx('month',date,0,'E');
run;

proc sort data=vixmonth nodupkey; by monthend descending date; run;
proc sort data=vixmonth nodupkey; by monthend; run;
data vixmonth;
set vixmonth;
dvix=vxo-lag(vxo);
run;


proc sql;
create table maxport
as select a.date, a.port, a.ret, b.dvix, a.ret-0.26*a.mktrf as exret
from retdat(where=(port="port5_1")) a inner join vixmonth b 
on intck('month',a.date,b.monthend)=0;
quit;

proc rank data=maxport out=maxport groups=10; var dvix; ranks vixr; run;
proc sort data=maxport; by vixr; run;
proc means data=maxport; by vixr; var ret exret; run;

