%portrettable(drv, vixbetagarch, storage.garchrvout, ng=5, keepportret=1, portretname=grvportm, 
begindate='1Jan1986'd,enddate='31Dec2019'd, datafilter=filterprc>1 and exchcd^=3,  
betalist=drv,longterm=6);


%let sfilter = (exchcd in (1 2 3) and shrcd in (10 11 12));
%let msfvars = permno date prc shrout ret vol;
%let msevars = exchcd shrcd;
%let START=1jan1970;
%let END=31Dec2019;

%crspmerge(s=m,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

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
as select a.rankdate, a.permno, a.drv as dvxo, a.mktrf as mktbeta, b.prc, b.me, b.exchcd, b.to
from storage.vixbetagarch a left join crsp_m b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;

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

data vixbeta; set vixbeta; format rankdate yymmdd10.; run;

%let nport=5;

proc sort data=vixbeta; by rankdate; run;
proc rank data=vixbeta(where=(exchcd^=3)) group=5 out=port0;
            by rankdate; 
            var mktbeta; 
            ranks rank0;
run;

proc sort data=port0; by rankdate rank0; run;
proc rank data=port0 group=&nport out=port0;
            by rankdate rank0; 
            var dvxo; 
            ranks rank;
run;
proc sort data=port0; by rankdate rank rank0 ; run;
proc means data=port0(where=(me^=.)) noprint; weight me; 
by rankdate rank rank0 ; var ret; output out=portret
mean=ret; run;

proc means data=portret noprint;  
by rankdate rank; var ret; output out=portret
mean=ret; run;


                data portret;
		set portret;
		where rank^=.;
		rankp=compress('port'||put(rank+1,3.0));
		run;
		
		proc transpose data=portret out=retdat;  
		   by rankdate;
		   id rankp;
		   var ret;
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
	     	proc model data=retdat(where=('1jan1970'd<rankdate<'1jan2015'd));
			   by port;
			   instruments mktrf umd hml smb;
			    ret=b0+b1*mktrf+b2*umd+b3*hml+b4*smb;
			   fit ret/ gmm kernel=QS;
			   ods output ParameterEstimates=estimates1  ;
		run; quit;
		
data tmp; set retdat; where port="port5_1"; run;
	