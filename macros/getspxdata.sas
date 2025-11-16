* Extract SPX option prices from OptionMetrics;

%macro getspx(beginyear, endyear);

%do year=&beginyear %to &endyear;

	data spxprc1;
	set optionm.opprcd&year;
	where secid=108105 and ss_flag="0"  and am_settlement=1 and best_bid>0 and impl_volatility^=.;
	drop root suffix symbol 
	symbol_flag optionid ss_flag 
	cfadj strike_price exdate cusip;
	strike=strike_price/1000;
	expdate=exdate;
	run;

	proc sort data=spxprc1; by cp_flag date expdate strike; run;

	data spxprc1;
	merge 
	spxprc1(where=(cp_flag="C") rename=(best_bid=call_bid best_offer=call_ask 
	volume=call_volume impl_volatility=call_iv delta=call_delta gamma=call_gamma theta=call_theta
	vega=call_vega open_interest=call_open last_date=last_call_date))
	spxprc1(where=(cp_flag="P") rename=(best_bid=put_bid best_offer=put_ask 
	volume=put_volume impl_volatility=put_iv delta=put_delta gamma=put_gamma theta=put_theta
	vega=put_vega open_interest=put_open last_date=last_put_date)) ;
	by date expdate strike;
	run;

	%if &year=&beginyear %then %do;
		data spxprc;
		set spxprc1;
		run;
	%end;
	%else %do;
		data spxprc;
		set spxprc
		spxprc1;
		run;
	%end;

%end;

proc sql;
create table storage.spxprc
as select a.*, b.spindx as spindex
from spxprc a left join crspa.dsp500(where=(caldt>='1jan1996'd)) b
on a.date=b.caldt;
quit;

PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;

%mend;


