%macro addtospxprc;
	data spxprc1;
	set storage.spx_oex_2324;
	where secid=108105 and ss_flag="0"  and am_settlement=1 and best_bid>0 and impl_volatility^=.;
	drop root suffix symbol 
	symbol_flag optionid ss_flag 
	cfadj strike_price exdate ;
	strike=strike_price/1000;
	expdate=exdate;
	run;

	proc sort data=spxprc1; by cp_flag date expdate strike; run;

	data storage.spxprc2324;
	merge 
	spxprc1(where=(cp_flag="C") rename=(best_bid=call_bid best_offer=call_ask 
	volume=call_volume impl_volatility=call_iv delta=call_delta gamma=call_gamma theta=call_theta
	vega=call_vega open_interest=call_open last_date=last_call_date))
	spxprc1(where=(cp_flag="P") rename=(best_bid=put_bid best_offer=put_ask 
	volume=put_volume impl_volatility=put_iv delta=put_delta gamma=put_gamma theta=put_theta
	vega=put_vega open_interest=put_open last_date=last_put_date)) ;
	by date expdate strike;
	run;

%mend;



