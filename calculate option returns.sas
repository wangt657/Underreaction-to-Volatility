libname storage '/scratch/ou/wangtong';
%include '/home/ou/wangt657/OptionMetrics/combineoptdata.sas';
%include '/home/ou/wangt657/OptionMetrics/expfridays.sas';
%include '/home/ou/wangt657/OptionMetrics/addpermno.sas';

%expfridays();
*%combineoptdata(1996,2020,call,maxterm=2);
*%combineoptdata(1996,2020,put,maxterm=2);

proc sql;
create table storage.optdata
as select a.secid, a.date, a.strike, a.expdate, (a.best_bid+a.best_offer)/2 as callprc, 
(b.best_bid+b.best_offer)/2 as putprc, a.open_interest as callopen, b.open_interest as putopen,
a.best_offer-a.best_bid as csprd, b.best_offer-b.best_bid as psprd
from storage.calldata(where=(best_bid>.1 and open_interest>0 and best_offer-best_bid<5)) a 
inner join storage.putdata(where=(best_bid>.1 and open_interest>0 and best_offer-best_bid<5)) b 
on a.secid=b.secid
and a.date=b.date
and a.strike=b.strike
and a.expdate=b.expdate;
quit;

data stock;
set optionm.SECPRD1996-optionm.SECPRD2020;
keep date secid close;
run;

proc sql;
create table storage.optdata
as select a.*, b.close
from storage.optdata a left join stock b 
on a.date=b.date
and a.secid=b.secid;
quit;

proc sql;
create table storage.atmdata
as select *
from storage.optdata
where 0.9<strike/close<1.1 and csprd/callprc<.2 and psprd/putprc<.2
group by secid, date, expdate
having abs(strike-close)=min(abs(strike-close));
quit;

options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;

%let msfvars = permno date prc cfacpr;
%let msevars = exchcd shrcd;
%let START=1jan1996;
%let END=31Dec2020;

%crspmerge(s=d,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars);

data dates;
set crsp.dsi;
where date>'1jan1996'd;
monthend=intnx('month',date,0,'E');
run;

proc sql;
create table eomdate
as select date
from dates
group by monthend
having date=max(date);
quit;

proc sql;
create table eomatm
as select a.*
from storage.atmdata a, eomdate b 
where a.date=b.date;
quit;

proc sql;
create table eomatm
as select a.*, b.lasttd
from eomatm a left join expfridays b 
on a.expdate=b.expdate;
quit;

proc sort data=eomatm nodupkey; by secid date expdate; run;

%addpermno(eomatm, eomatm, datevar=date);

proc sql;
create table eomatm
as select a.*, b.exchcd, b.shrcd, b.cfacpr, abs(b.prc) as crspprc 
from eomatm a left join crsp_d b 
on a.date=b.date
and a.permno=b.permno;
quit;

proc sql;
create table eomatm
as select distinct a.*, b.cfacpr as expcfacpr, abs(b.prc) as expprc
from eomatm(where=(score<3)) a left join crsp_d b 
on a.lasttd=b.date
and a.permno=b.permno;
quit;

data eomatm;set eomatm;
payoff=abs(expprc/expcfacpr*cfacpr-strike);
stradret=payoff/(callprc+putprc)-1;
where abs(close/crspprc-1)<.0005 and exchcd in (1 2 3) and shrcd in (10 11);
run;

data data eomatm;set eomatm; monthend=intnx('month',date,0,'E'); run;


************************  portfolio  *******************************;
proc sql;
create table vixbetaopt
as select a.*, b.stradret as stradret1m
from vixbeta(where=(rankdate>'1jan1996'd)) a left join eomatm(where=(intck('month',date,expdate)=1)) b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;
proc sql;
create table vixbetaopt
as select distinct  a.*, b.stradret as stradret2m
from vixbetaopt a left join eomatm(where=(intck('month',date,expdate)=2)) b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;


%let nport=5;

proc sort data=vixbetaopt; by rankdate; run;
proc rank data=vixbetaopt(where=(exchcd^=3 and stradret1m^=.)) group=4 out=port0;
            by rankdate; 
            var mb; 
            ranks rank0;
run;
proc sort data=port0; by rankdate rank0; run;
proc rank data=port0 group=&nport out=port0;
            by rankdate; 
            var dvxo; 
            ranks rank;
run;
proc sort data=port0; by rankdate rank; run;
proc means data=port0(where=(me^=.)) noprint; weight me; 
by rankdate rank; var stradret1m; output out=portret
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
		as select a.*, b.lagvxo, b.dvxo, b.vxo, b.vxoexp
		from retdat a left join vxomonth b 
		on a.rankdate=b.monthend;
		quit;	
		
		proc sql;
		create table retdat
		as select a.*, b.rvhat, b.rvexp, b.vixhat, b.vixexp
		from retdat a left join storage.rvpred b 
		on a.rankdate=b.monthend;
		quit;		
	
		proc sort data=retdat; by port rankdate; run;
		proc model data=retdat;
			   by port;
			   instruments ;
			    ret=b0+b1*vixhat+b2*vixexp;
			   fit ret/ gmm kernel=QS;
			   ods output ParameterEstimates=estimates1  ;
		run; quit;
	
		proc model data=retdat;
			   by port;
			   instruments ;
			    ret=b0+b1*vxo+b2*vxoexp;
			   fit ret/ gmm kernel=QS;
			   ods output ParameterEstimates=estimates1  ;
		run; quit;






