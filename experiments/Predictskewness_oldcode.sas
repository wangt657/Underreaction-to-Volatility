/*
proc sql;
create table crsp_m2
as select a.*, b.ret
from storage.max a left join crsp_m(keep=permno date ret) b 
on a.permno=b.permno
and intck('month', a.monthend, b.date)=1;
quit;
proc sql;
create table crsp_m2
as select a.*, b.me
from crsp_m2 a left join crsp_m(keep=permno date me) b 
on a.permno=b.permno
and intck('month', a.monthend, b.date)=0;
quit;

%let nport=5;

proc sort data=crsp_m2; by monthend; run;
proc rank data=crsp_m2(where=(me^=.)) group=5 out=port0;
            by monthend; 
            var max1; 
            ranks rank;
run;

proc sort data=port0; by monthend rank; run;
proc means data=port0 noprint; weight me; 
by monthend rank; var ret ; output out=portret
mean=ret ; run;

                data portret;
		set portret;
		where rank^=.;
		rankp=compress('port'||put(rank+1,3.0));
		run;
		
		proc transpose data=portret out=retdat;  
		   by monthend;
		   id rankp;
		   var ret ;
		run;

		data retdat;
		set retdat;
		port&nport._1=port&nport-port1;
		run;

		proc transpose data=retdat out=retdat(drop=_label_) name=port;
		by monthend;
		var port: ;
		id _name_;
		run;

proc sql;
create table retdat 
as select a.*, b.mktrf, b.smb, b.umd, b.hml
from retdat a left join ff.factors_monthly  b
on intck('month',a.monthend,b.date)=1;
quit;


            proc sort data=retdat; by port monthend; run;
	     		
	     proc model data=retdat(where=(monthend<'1jan2019'd));
			   by port;
			   instruments mktrf hml smb umd;
			    ret=b0+b1*mktrf+b3*hml+b4*smb+b5*umd;
			   fit ret/ gmm kernel=QS;
			   ods output ParameterEstimates=estimates1  ;
		run; quit;
			
	*/

/*
proc sql;
create table gvkeys
as select distinct gvkey, datadate
from comp.funda
where datadate>="1jan1978"d;
quit;

proc sql;
  create table gvkeys as
  select a.*, b.lpermno as permno, b.linkprim
  from gvkeys as a, crsp.ccmxpf_linktable as b
  where a.gvkey=b.gvkey
  and substr(b.linktype,1,1)='L' and linkprim in ('P','C')
  and (intnx('month',intnx('year',a.datadate,0,'E'),6,'E') >= b.linkdt)
  and (b.linkenddt >= intnx('month',intnx('year',a.datadate,0,'E'),6,'E')
  or missing(b.linkenddt))
  order by a.datadate, permno, b.linkprim desc;
quit;

proc sort data=gvkeys out=gvkeysonly(keep=gvkey) nodupkey; by gvkey; run;

%INDCLASS(INSET=gvkeysonly, OUTSET=industry, FFIND=17, BEGDATE=01jan1978,ENDDATE=31dec2020,FREQ=YEAR);
data tmp; set industry; where gvkey="012994"; run;

data industry;
set industry;
where not missing(FFI17);
keep gvkey year_date ffi17;
run;

data industry;
set comp.co_industry;
run;

proc sql;
create table industry
as select distinct a.*, year(a.datadate) as year, b.permno, b.linkprim
from industry a left join gvkeys b
on a.gvkey=b.gvkey
group by a.datadate, a.gvkey
having a.datadate=b.datadate;
quit;

proc sort data=industry nodupkey; by permno year_date; run;
data tmp; set industry; where permno=10001; run;


data inddummies;
array dummies(17) ind_1 - ind_17 (17*0); 
set industry;
if ffi17 ne . then dummies(ffi17) = 1;
output;
if ffi17 ne . then dummies(ffi17) = 0;
run;

proc sql;
create table inddummies
as select distinct a.*, year(a.year_date) as year, b.permno, b.linkprim
from inddummies a left join gvkeys b
on a.gvkey=b.gvkey
group by a.year_date, a.gvkey
having abs(a.year_date-b.datadate)=min(abs(a.year_date-b.datadate));
quit;

proc sort data=inddummies nodupkey; by permno year_date; run;
*/