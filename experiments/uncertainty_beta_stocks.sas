libname storage '/scratch/ou/wangtong';
%global workpath;
%let workpath=/home/ou/wangt657/Underreaction to volatility;

%let beginyear=1986;
%let endyear=2020;


%include "&workpath/macros/dimsonbeta.sas";

%dimsonbeta;	


options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;
%let sfilter = (shrcd in (10,11) and exchcd in (1 2 3));

%crspmerge(s=d,start=1jul1986,end=31Dec2020,sfvars=permno date ret vol,
sevars=exchcd shrcd , filters=&sfilter);

%crspmerge(s=m,start=1jul1986,end=31Dec2020,sfvars=permno date prc,
sevars=exchcd shrcd shrout, filters=&sfilter);

data crsp_d; 
set crsp_d;
lagmonthend=intnx('month',date,-1,'E');
run;

data crsp_m; set crsp_m; 
me=shrout*abs(prc);
monthend=intnx('month',date,0,'E');
run;

proc sql;
create table crsp_m
as select a.*, b.dimbeta
from crsp_m a left join storage.dimsonbeta b 
on a.permno=b.permno
and a.monthend=b.rankdate;
quit;

%let nportm=4;
%let nport=5;
ods exclude all;
ods noresults;

proc sort data=crsp_m; by monthend; run;
        
		proc sort data=crsp_m; by monthend; run;

		proc rank data=crsp_m(where=(me^=. and prc>5))
		group=5 out=port0;
		by monthend ;
		var dimbeta;
		ranks rank;
		run;
		
		proc sql;
                  create table port0
                  as select a.*, b.ret, b.date, b.vol
                  from port0(drop=date) a left join crsp_d b 
                  on a.permno=b.permno
                  and a.monthend=b.lagmonthend;
                quit;

		proc sort data=port0; by date rank; run;

		proc means data=port0 noprint; weight me;
		by date rank; var ret vol ; output out=portret
		mean=ret vol ; run;
		
		data portret;
		set portret;
		where  rank^=.;
		rankp=compress('port'||put(rank+1,3.0));
		run;
	
		proc transpose data=portret out=retdat;  
		   by date;
		   id rankp;
		   var ret  vol ;
		run;

		data retdat;
		set retdat;
		port&nport._1=port&nport-port1;
		run;

		proc transpose data=retdat out=retdat(drop=_label_) name=port;
		by date ;
		var port: ;
		id _name_;
		run;		
		
	data vix;
	set cboe.cboe;
	run;
	
	proc sort data=vix nodupkey; by date; run;
	
	data vix; set vix; dvix=vxo-lag(vxo); run;

        proc sql;
        create table vix 
        as select a.*, b.mktrf+b.rf as mkt
        from vix a left join ff.factors_daily b 
        on a.date=b.date;
        quit;
        
        proc reg data=vix(where=(date>'1jan1986'd));
        model dvix=mkt;
         output out=vix2
         r=residvix;
        run;
        
	proc rank data=vix2(where=(date>'1jan1986'd))
		group=10 out=vix0;
		var dvix;
		ranks rank;
        run;
        
        proc sql;
        create table retdat
        as select a.*, b.rank
        from retdat a left join vix0 b 
        on a.date=b.date;
        quit;
        
        proc sql;
        create table retdat
        as select a.*, b.mktrf
        from retdat a left join ff.factors_daily b 
        on a.date=b.date
        order by a.port;
        quit;
        
        proc reg data=retdat(where=(date>'1jan1986'd)) noprint;
        by port;
        model ret=mktrf;
        
        output out=retdat2
         r=retres;
        run;
        
        
  
       ods exclude none;
       ods results;
        
        proc sort data=retdat2; by port; run;
        proc means data=retdat2(where=(rank in (6 7 5))); by port; var retres ret vol; run;
        proc means data=vix0(where=(rank in (9))); var mkt; run;
        
        
        
        
        
        