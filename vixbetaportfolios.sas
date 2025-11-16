%include '/home/ou/wangt657/downsiderisk/macros/fundamentals_annual.sas';
%fundamentals_annual(1980);
%include '/home/ou/wangt657/downsiderisk/macros/ivol.sas';
%ivol(1986);

%let sfilter = (exchcd in (1 2 3) and shrcd in (10 11 12));
%let msfvars = permno date prc shrout ret vol;
%let msevars = exchcd shrcd;
%let START=1jan1986;
%let END=31Dec2020;

%crspmerge(s=m,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

proc sort data=crsp_m; by date; run;
  data crsp_m; set crsp_m; me=abs(prc)*shrout;run;
  proc univariate data=crsp_m(where=(exchcd=1)) noprint;
   by date;
   var me;
   output out=nysebp pctlpts=20  pctlpre=me_ 
   pctlname=P20;
 run;

proc sql;
create table crsp_m
as select a.*, b.me_p20 
from crsp_m a left join nysebp b 
on a.date=b.date;
quit;
  
data crsp_m; 
set crsp_m; 
monthend=intnx('month',date,0,'E');
lagmonthend=intnx('month',date,-1,'E');
me=abs(prc*shrout);
to=vol/shrout;
prc=abs(prc);
run;

proc sql;
create table vixbeta
as select a.rankdate, a.permno, a.vixbeta as dvxo, a.mktbeta, b.prc, b.me, b.exchcd, b.to, b.me_p20
from storage.vixbetaold(where=(_edf_>=14)) a left join crsp_m b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;
*(where=(_edf_>=11));
proc sql;
create table vixbeta
as select a.*, b.ret
from vixbeta a left join crsp_m b 
on a.permno=b.permno
and a.rankdate=b.lagmonthend;
quit;

data vixbeta;
set vixbeta;
if month(rankdate)>=6 then lagyear=year(rankdate)-1;
if month(rankdate)<6 then lagyear=year(rankdate)-2;
run;

proc sql;
create table vixbeta
as select a.*, b.beme
from vixbeta a left join storage.annualfundamentals b 
on a.permno=b.permno
and a.lagyear=year(b.datadate);
quit;
proc sql;
create table vixbeta
as select a.*, b.ivol
from vixbeta a left join storage.ivol b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;

data vixbeta; set vixbeta; if beme>0 then mb=-beme; else mb=.; run;

%let nport=5;

proc sort data=vixbeta; by rankdate; run;
proc rank data=vixbeta(where=(exchcd^=3 and prc>1 and me^=.)) group=3 out=port0;
            by rankdate; 
            var prc; 
            ranks rank0;
run;
proc rank data=port0 group=3 out=port0;
            by rankdate; 
            var prc; 
            ranks rank1;
run;
proc sort data=port0; by rankdate rank0; run;
proc rank data=port0 group=&nport out=port0;
            by rankdate; 
            var dvxo; 
            ranks rank;
run;
proc sort data=port0; by rankdate rank; run;
proc means data=port0(where=(me^=.)) noprint; weight me; 
by rankdate rank; var ret dvxo; output out=portret
mean=ret dvxo; run;

                data portret;
		set portret;
		where rank^=.;
		rankp=compress('port'||put(rank+1,3.0));
		run;
		
		proc transpose data=portret out=retdat;  
		   by rankdate;
		   id rankp;
		   var ret dvxo;
		run;

		data retdat;
		set retdat;
		port&nport._1=port&nport-port1;
		run;

		proc transpose data=retdat out=retdat(drop=_label_) name=port;
		by rankdate;
		var port: ;
		id _name_;
		run;

proc sql;
create table retdat 
as select a.*, b.mktrf, b.smb, b.umd, b.hml
from retdat a left join ff.factors_monthly  b
on intck('month',a.rankdate,b.date)=1;
quit;

proc sql;
create table retdat 
as select a.*, b.mktrf as lagmkt
from retdat a left join ff.factors_monthly  b
on intck('month',a.rankdate,b.date)=0;
quit;

            proc sort data=retdat; by port rankdate; run;
	     		
	     proc model data=retdat(where=('1jan1988'd<rankdate<'1jan2020'd));
			   by port;
			   instruments mktrf umd hml smb;
			    ret=b0+b1*mktrf+b2*umd+b3*hml+b4*smb;
			   fit ret/ gmm kernel=QS;
			   ods output ParameterEstimates=estimates1  ;
		run; quit;
			
		  proc model data=retdat(where=('1jan1988'd<rankdate<'1jan2020'd));
			   by port;
			   instruments dvxo;
			    ret=b0+b1*dvxo;
			   fit ret/ gmm kernel=QS;
			   ods output ParameterEstimates=estimates1  ;
		run; quit;
			
	        proc model data=retdat(where=('1jan1992'd<rankdate<'1jan1998'd or '1jan1999'd<rankdate<'1jan2000'd or '1jan2001'd<rankdate<'1jan2008'd or '1jan2010'd<rankdate<'1jan2020'd));
			   by port;
			   instruments /intonly;
			    ret=b0;
			   fit ret/ gmm kernel=QS;
			   ods output ParameterEstimates=estimates1  ;
		run; quit;
		
		
               proc model data=retdat;
			   by port;
			   instruments /intonly;
			    ret=b0;
			   fit ret/ gmm kernel=QS;
			   ods output ParameterEstimates=estimates1  ;
		run; quit;




/*
              proc model data=resret(where=('1jan1992'd<rankdate<'1jan1998'd or '1jan1999'd<rankdate<'1jan2000'd or '1jan2001'd<rankdate<'1jan2008'd or '1jan2010'd<rankdate<'1jan2020'd));
			   by port;
			   instruments /intonly;
			    res=b0;
			   fit res/ gmm kernel=QS;
			   ods output ParameterEstimates=estimates1  ;
		run; quit;
		
	       
	        data resret; set resret; if mktrf<-.03 then jump=1; else jump=0; run;
	        
		proc model data=resret;
			   by port;
			   instruments mktrf jump;
			    res=b0+b1*mktrf+b2*jump;
			   fit res/ gmm kernel=QS;
			   ods output ParameterEstimates=estimates1  ;
		run; quit;
*/


               proc reg data=retdat(where=('1jan1986'd<rankdate<'1jan2020'd));
			   by port;		   
			   model  ret=mktrf /noint;
			   output out=resret residual=res  ;
		run; quit;
		
		proc sql;
		create table resret 
		as select a.*, b.lagvxo, b.vxo, b.vxoexp, b.vxoexp2, dvxores, vxo-0.5*vxoexp2 as dvxo
		from resret a left join vxomonth b 
		on a.rankdate=b.monthend;
		quit;		
	
		proc sql;
		create table resret 
		as select a.*, sqrt(b.rvexp) as rvexp, sqrt(b.rvhat) as rvhat, sqrt(b.rvhat)-sqrt(b.rvexp) as unexprv,
		sqrt(b.vixexp) as vixexp, sqrt(b.vixhat) as vixhat
		from resret a left join storage.rvpred b 
		on a.rankdate=b.monthend;
		quit;	
		
		data resret;
		set resret;
		if lagmkt<0 then vxoneg=vxo; else vxoneg=0; 
		if lagmkt<0 then rvhatneg=rvhat; else rvhatneg=0; 
		run;
		
		proc sql;
		create table  resret 
		as select a.*, b.ret as retcompare
		from resret a left join storage.vixportm1 b 
		on a.rankdate=b.rankdate
		and a.port=b.port;
		quit;
		proc corr data=resret(where=(port="port5_1")); var retcompare ret; run;
		data tmp; set resret(where=(port="port5_1")); run;
			
		proc sort data=resret; by port rankdate; run;
		proc model data=resret(where=('1jan1988'd<rankdate<'1jan2020'd));
			   by port;
			   instruments dvxo;
			    res=b0+b1*dvxo;
			   fit res/ gmm kernel=QS;
			   ods output ParameterEstimates=estimates1  ;
		run; quit;
		
		proc model data=resret(where=('1jan1988'd<rankdate<'1jan2020'd));
			   by port;
			   instruments ;
			    ret=b0+b1*rvhat+b2*rvexp+b3*lagmkt;
			   fit ret/ gmm kernel=QS;
			   ods output ParameterEstimates=estimates1  ;
		run; quit;
		
		proc model data=resret(where=('1jan1988'd<rankdate<'1jan2020'd));
			   by port;
			   instruments ;
			    ret=b0+b1*vixhat+b2*vixexp+b3*lagmkt;
			   fit ret/ gmm kernel=QS;
			   ods output ParameterEstimates=estimates1  ;
		run; quit;
		
		
		proc sort data=resret; by port rankdate; run;
		
		data resret; 
		set resret; 
		dvxorescrs=dvxores*lagmkt; 
		if lagmkt<0 then dvxoneg=dvxores; else dvxoneg=0; run;
		run;
		
		proc model data=resret(where=('1jan1986'd<rankdate<'1jan2020'd));
			   by port;
			   instruments ;
			    ret=b0+b1*dvxo+b2*lagvxo+b3*lagmkt;
			   fit ret/ gmm kernel=QS;
			   ods output ParameterEstimates=estimates1  ;
		run; quit;
		
		
		proc sql;
		create table tmp
		as select a.*, b.vxo**2 as vxo, b.vxoexp**2 as vxoexp
		from storage.rvpred a left join vxomonth b 
		on a.monthend=b.monthend;
		quit;
		
		proc corr data=tmp(where=(monthend>'1jan1990'd)); var vxo vxoexp rvhat rvexp; run;
		
		
		
		





