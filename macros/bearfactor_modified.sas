%macro bearfactormod(outname=bearfactormod, nday=5,voltype=2);

*Calculate the strike prices for the A-D security using index level and VIX;

%do term = 1 %to 2;
        %if &voltype=1 %then %do;
        *use vix to determine the bear threshold;
	proc sql;
	create table vix
	as select distinct date, vix/100 as vix
	from cboe.cboe;
	
	create table  vix
	as select a.*, b.expdate, sqrt((b.expdate-a.date)/365)*vix as vix2
	from  vix(where=(date>='1jan1996'd)) a left join storage.expfridays(where=(expdate>'1jan1996'd)) b
	on intck('month',a.date,b.expdate)=&term;
	quit;
	
	%end;
	
	%if &voltype=2 %then %do;
	*use bv to determine the bear threshold;
	proc sql;
	create table  vix
	as select a.*, b.expdate, sqrt((b.expdate-a.date)/365*bv&term.mhat) as vix2
	from  storage.bvpred(where=(date>='1jan1996'd)) a left join storage.expfridays(where=(expdate>'1jan1996'd)) b
	on intck('month',a.date,b.expdate)=&term;
	quit;
	
	%end;
	
	%if &voltype=3 %then %do;
	*use constant 15% to determine the bear threshold;
	proc sql;
	create table vix
	as select distinct date, 0.15 as vix
	from cboe.cboe;
	
	create table  vix
	as select a.*, b.expdate, sqrt((b.expdate-a.date)/365)*vix as vix2
	from  vix(where=(date>='1jan1996'd)) a left join storage.expfridays(where=(expdate>'1jan1996'd)) b
	on intck('month',a.date,b.expdate)=&term;
	quit;
	
	%end;
	
	
	proc sql;
	create table sp500
	as select a.caldt as date, a.spindx, b.expdate
	from crspa.dsp500(where=(caldt>='1jan1996'd)) a left join storage.expfridays(where=(expdate>'1jan1996'd)) b
	on intck('month',a.caldt,b.expdate)=&term;
	
	create table sp500
	as select a.date,  a.spindx*exp((rate-divyld)*(a.expdate-a.date)/365) as spindx
	from sp500 a left join storage.rates b
	on a.date=b.date;
	quit;
	
	%if &voltype=2 %then %do;
	proc sql;
	create table strikes
	as select a.*, b.spindx, b.spindx*exp(-2.5*vix2) as k2, 
	b.spindx*exp(-3*vix2) as k2low, b.spindx*exp(-2*vix2) as k2high, b.spindx*exp(-1.5*vix2) as k1, 
	b.spindx*exp(-2*vix2) as k1low, b.spindx*exp(-1*vix2) as k1high
	from  vix a left join sp500 b
	on a.date=b.date;
	quit;
        %end;
        
        %else %do;
        proc sql;
	create table strikes
	as select a.*, b.spindx, b.spindx*exp(-1.5*vix2) as k2, 
	b.spindx*exp(-1.75*vix2) as k2low, b.spindx*exp(-1.25*vix2) as k2high, b.spindx*exp(-1*vix2) as k1, 
	b.spindx*exp(-1.25*vix2) as k1low, b.spindx*exp(-.75*vix2) as k1high
	from  vix a left join sp500 b
	on a.date=b.date;
	quit;        
        %end;
        
        
	proc sql;
	create table tmpspx
	as select a.*
	from (select *, intnx('week',expdate,0,'E') as expweekend from storage.spxprc where intck('month',date,expdate)=&term ) a 
	inner join storage.expfridays(where=(expdate>'1jan1996'd)) b
	on a.expweekend=b.expdate;
	quit;
	
	proc sql;
	create table strikes1
	as select b.*
	from strikes a left join tmpspx(where=(cp_flag="P")) b
	on a.date=b.date
	and a.k1low<= b.strike <=a.k1high;
	quit;
	
	proc sql;
	create table strikes2
	as select b.*
	from strikes a left join tmpspx(where=(cp_flag="P")) b
	on a.date=b.date
	and a.k2low<= b.strike <a.k2high;
	quit;
	
	proc sql;
	create table strikes1
	as select *, (put_ask+put_bid)/2 as putprc
	from strikes1
	where not missing(date);
	quit;
	
	proc sql;
	create table strikes2
	as select *, (put_ask+put_bid)/2 as putprc
	from strikes2
	where not missing(date);
	quit;
			
	proc sort data=strikes1; by date; run;
	proc sort data=strikes2; by date; run;
	
	data strikes1; set strikes1;  dollarvol=put_volume*putprc; run;
	data strikes2; set strikes2;  dollarvol=put_volume*putprc; run;
	
	proc means data=strikes1 noprint; var putprc; by date; weight dollarvol; 
	output out=bear1 mean=putprc1; run;
	proc means data=strikes2 noprint; var putprc; by date; weight dollarvol; 
	output out=bear2 mean=putprc2; run;
	
	data bears;
	merge bear1(keep=date putprc1) bear2(keep=date putprc2);
	by date;
	run;
	
	proc sql;
	create table bears&term.m
	as select a.date, (putprc1-putprc2)/(k1-k2) as bearprc
	from bears a left join strikes b
	on a.date=b.date
	order by a.date;
	quit;
	
	proc sql;
	create table bears&term.m
	as select a.*, b.expdate-b.date as days
	from bears&term.m a left join (select distinct date, expdate from strikes) b
	on a.date=b.date
	order by a.date;
	quit;

%end;


proc sql;
create table bears
as select a.date, 
((b.days-45)*a.bearprc+(45-a.days)*b.bearprc)/(b.days-a.days) as bearprc 
from bears1m(where=(bearprc>0)) a left join bears2m(where=(bearprc>0)) b 
on a.date=b.date;
quit;

data dates;
set ff.factors_daily;
where date>='1jan1996'd;
keep date ind;
ind=_n_;
run;

proc sql;
create table dates
as select distinct a.date, b.date as futdate
from dates a left join dates b
on a.ind+&nday=b.ind;
quit;

proc sql;
create table bearret
as select a.date, c.futdate, b.bearprc-a.bearprc as dbearp, b.bearprc/a.bearprc-1 as bearret
from bears a left join dates c 
on a.date=c.date
left join bears b 
on b.date=c.futdate;
quit;


proc sql;
create table mktwkret
as select distinct a.date, exp(sum(log(1+b.mktrf)))-1 as mktret, exp(sum(log(1+b.rf)))-1 as rfret
from dates a left join ff.factors_daily(where=("1jan1996"D<=date))  b
on a.date<b.date<=a.futdate
group by a.date;
quit; 

proc sql;
create table bearret
as select a.*, b.mktret, b.rfret
from bearret(where=(not missing(bearret))) a left join mktwkret b
on a.date=b.date;
quit;

proc means data=bearret noprint; var bearret dbearp mktret; output out=tmp std=bearstd dbearpstd mktstd; run;

data bearret(drop=bearstd dbearpstd mktstd);
if _n_=1 then set tmp(keep=bearstd dbearpstd mktstd);
set  bearret(rename=(bearret=bearretunsc dbearp=dbearpunsc));
bearret=bearretunsc*mktstd/bearstd;
dbearp=dbearpunsc*mktstd/dbearpstd;
run;

*by default, output 5-day factor returns; 

%if &nday=5 %then %do;
data storage.&outname; set bearret; run;
%end;
%else %do;
data storage.&outname.day&nday; set bearret; run;
%end;

/*
PROC DATASETS LIB=work NOlist MEMTYPE=view kill;RUN; QUIT;
PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;
*/
%mend;

