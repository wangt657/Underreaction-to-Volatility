libname storage '/scratch/ou/wangtong';
 
options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;


data storage.us_factor; 
set contrib.global_factor;
where not missing(permno) and excntry="USA" and crsp_exchcd in (1 2 3);
run;

%mispricing_factors(out=mp_factors, data=storage.us_factor, min_stks=10, min_fcts=3);
		
%ap_factors(out=storage.ap_factors_monthly, freq=m, sf=storage.us_factor, 
mchars=storage.us_factor, min_stocks_bp=10, min_stocks_pf=3);	

proc sql;
create table tmp 
as select a.*, b.hml as hml0, b.smb as smb0
from storage.ff a left join ff.factors_monthly b 
on intck('month',a.eom, b.date)=0;
quit;
proc corr data=tmp; var hml hml0 smb_ff smb0; run;
proc sql;
create table tmp 
as select a.*, b.r_ia, b.r_roe
from storage.hxz a left join storage.q5 b 
on intck('month',a.eom, b.monthend)=0;
quit;
proc corr data=tmp; var r_ia inv roe r_roe; run;


%macro winsorize_own(inset=, outset=, sortvar=, vars=, perc_low=1, perc_high=99, trim=0);
	/* List of all variables */
	%let vars = %sysfunc(compbl(&vars));
	%let nvars = %nwords(&vars);
	
	/* Display Output */
	%put ### START.;
	
	/* Trimming / Winsorization Options */
	%if &trim=0 %then %put ### Winsorization; %else %put ### Trimming;
	%put ### Number of Variables:  &nvars;
	%put ### List   of Variables:  &vars;
	options nonotes;
	
	/* Ranking within &sortvar levels */
	%put ### Sorting... ;
	proc sort data=&inset; by &sortvar; run; 
	
	/* 2-tail winsorization/trimming */
	%let var2 = %sysfunc(tranwrd(&vars,%str( ),%str(__ )))__;
	%let var_p1 = %sysfunc(tranwrd(&vars,%str( ),%str(__&perc_low )))__&perc_low ;
	%let var_p2 = %sysfunc(tranwrd(&vars,%str( ),%str(__&perc_high )))__&perc_high ;
	
	/* Theis: Handle naming if winsorization < 1%. In this case, digits cause problems */
	%let var_p1 = %sysfunc(prxchange(s/\./_/, -1, &var_p1.));  /* Replace . with _ */
	%let var_p2 = %sysfunc(prxchange(s/\./_/, -1, &var_p2.));  /* Replace . with _ */
	
	/* Calculate upper and lower percentiles */
	proc univariate data=&inset noprint;
	  by &sortvar;
	  var &vars;
	  output out=_perc pctlpts=&perc_low &perc_high pctlpre=&var2;
	run;
	
	%if &trim=1 %then 
	  %let condition = %str(if myvars(i)>=perct2(i) or myvars(i)<=perct1(i) then myvars(i)=. );
	  %else %let condition = %str(myvars(i)=min(perct2(i),max(perct1(i),myvars(i))) );
	
	%if &trim=0 %then %put ### Winsorizing at &perc_low.% and &perc_high.%... ;
	%else %put ### Trimming at &perc_low.% and &perc_high.%... ;
	
	/* Save output with trimmed/winsorized variables */
	data &outset;
	merge &inset (in=a) _perc;
	by &sortvar;
	  if a;
	  array myvars {&nvars} &vars;
	  array perct1 {&nvars} &var_p1;
	  array perct2 {&nvars} &var_p2;
	  do i = 1 to &nvars;
	    if not missing(myvars(i)) then
	    do;
	      &condition;
	    end;
	  end;
	drop i &var_p1 &var_p2;
	run;
	
	/* House Cleaning */
	proc sql; drop table _perc; quit;
	options notes;
	
	%put ### DONE . ; %put ;

%mend winsorize_own;

%macro ap_factors(out=, freq=, sf=, mchars=,  min_stocks_bp=, min_stocks_pf=);
	%if &freq.=d %then %do;
		/* Daily return data */
		proc sql;
			create table world_sf1 as 
			select excntry, id, date, eom, ret_exc
			from &sf.
			where ret_lag_dif <= 5 and not missing(ret_exc); * Impose a maximum lag of 5 days between return calculation;
		quit;
		%winsorize_own(inset=world_sf1, outset=world_sf2, sortvar=eom, vars=ret_exc, perc_low=0.1, perc_high=99.9); /* Winsorize Returns at 0.1% (Note I winsorize by month) */
		%let __date_col = date;
	%end;
	%if &freq.=m %then %do;
		/* Monthly return data */
		proc sql;
			create table world_sf1 as 
			select excntry, id, eom, ret_exc
			from &sf.
			where ret_lag_dif = 1 and not missing(ret_exc); 
		quit;
		%winsorize_own(inset=world_sf1, outset=world_sf2, sortvar=eom, vars=ret_exc, perc_low=0.1, perc_high=99.9); /* Winsorize Returns at 0.1% */
		%let __date_col = eom;
	%end;
	
	/* Sorting Variables */
	proc sql;
		create table base1 as 
		select id, eom, size_grp, excntry, me, market_equity, be_me, at_gr1, niq_be,
			source_crsp, exch_main, obs_main, common, comp_exchg, crsp_exchcd, primary_sec, ret_lag_dif
		from &mchars.;
	quit;
	
	proc sort data=base1 out=base2; by id eom; run;
	
	%macro temp();
	/* Lag variables used at portfolio rebalacing */
	%let cols_lag = comp_exchg crsp_exchcd exch_main obs_main common primary_sec excntry size_grp me be_me at_gr1 niq_be;
	data base3; 
		set base2;
		by id eom;
		%do i=1 %to %nwords(&cols_lag.); 
			%let col = %scan(&cols_lag., &i, %str(' '));
			&col._l = lag(&col.);
			if id ^= lag(id) or source_crsp ^= lag(source_crsp) or intck("month", lag(eom), eom)^=1 then
				&col._l = .;
			drop &col.;
		%end;
	run;
	%mend;
	%temp();
	
	/* Screens */
	proc sql;
		create table base4 as
		select *,  case 
					when missing(size_grp_l) then ''
					when size_grp_l in ('large', 'mega') then 'big'
					else 'small'
				end as size_pf
		from base3
		where obs_main_l = 1 and exch_main_l = 1 and common_l = 1 and primary_sec_l = 1 and ret_lag_dif = 1 and not missing(me_l)
		order by excntry_l, size_grp_l, eom;
	quit;
	
	/* Factors: Three-by-two sort on var and size Fama-French Style*/
	%macro sort_ff_style(out=, char=, freq=, min_stocks_bp=, min_stocks_pf=);
		* Breakpoints (based on NYSE stocks in the US and non-microcap stocks outside of the US);
		proc sql;
			create table bp_stocks as
			select *
			from base4
			where ((size_grp_l in ('small', 'large', 'mega') and excntry_l ^= 'USA') or ((crsp_exchcd_l=1 or comp_exchg_l=11) and excntry_l = 'USA')) and not missing(&char._l)
			order by eom, excntry_l;
		quit;
		
		proc means data=bp_stocks noprint;
			by eom excntry_l;
			var &char._l;
			output out=bps(drop=_type_ _freq_) N=n P30 = bp_p30 P70=bp_p70;
		run;
		
		* Create weights by end of month;
		proc sql;
			create table weights1 as 
			select a.excntry_l, a.id, a.eom, a.size_pf, a.me_l,
				case 
					when a.&char._l >= b.bp_p70 then 'high'
					when a.&char._l >= b.bp_p30 then 'mid'
					else 'low'
				end as char_pf
			from base4 as a left join bps as b
			on a.excntry_l = b.excntry_l and a.eom = b.eom
			where b.n >= &min_stocks_bp. and not missing(a.&char._l) and size_pf^='';
			
			create table weights2 as 
			select *, me_l / sum(me_l) as w
			from weights1
			group by excntry_l, size_pf, char_pf, eom
			having count(*) >= &min_stocks_pf.;
		quit;
		
	
		* Match with return data;
		proc sql;
			create table returns as 
			select a.*, b.w, b.size_pf, b.char_pf
			from world_sf2 as a inner join weights2 as b
			on a.id = b.id and a.eom=b.eom and a.excntry=b.excntry_l;
		quit;
		
		* Create portfolio returns;
		proc sql;
			create table pfs1 as 
			select "&char." as characteristic, excntry, size_pf, char_pf, &__date_col., sum(ret_exc*w) as ret_exc
			from returns
			group by excntry, size_pf, char_pf, &__date_col.;
		quit;
		
		proc sort data=pfs1 out = pfs2; by characteristic excntry &__date_col.; run;
		proc transpose data=pfs2 delimiter=_ out=pfs3(drop=_name_);
			by characteristic excntry &__date_col.;
			var ret_exc;
			id size_pf char_pf;
		run;
		
		data &out.;
			set pfs3;
			lms = (small_high + big_high) / 2 - (small_low + big_low) / 2;
			smb = (small_high + small_mid + small_low) / 3 - (big_high + big_mid + big_low) / 3;
			keep characteristic excntry &__date_col. lms smb;
		run;
	%mend;
	
	/* Create Individual Factors */
	%sort_ff_style(out=book_to_market, char=be_me, min_stocks_bp = &min_stocks_bp., min_stocks_pf = &min_stocks_pf.);
	%sort_ff_style(out=asset_growth, char=at_gr1, min_stocks_bp = &min_stocks_bp., min_stocks_pf = &min_stocks_pf.);
	%sort_ff_style(out=roeq, char=niq_be, min_stocks_bp = &min_stocks_bp., min_stocks_pf = &min_stocks_pf.);
	
	/* Fama and French (1993) */
	data storage.ff;
		set book_to_market;
		rename lms = hml;
		rename smb = smb_ff;
	run;
	
	/* Hou, Xue and Zhang (2015) */
	data hxz1;
		set asset_growth roeq;
	run;
	
	proc transpose data=hxz1 out=hxz2;
		by characteristic excntry &__date_col.;
		var lms smb;
	run;
	
	proc sort data=hxz2 out = hxz3; by excntry &__date_col.; run;
	proc transpose data=hxz3 delimiter=_ out=hxz4(drop=_name_);
		by excntry &__date_col.;
		var col1;
		id characteristic _name_;
	run;
	
	data storage.hxz;
		set hxz4;
		rename niq_be_lms = roe;
		smb_hxz = (at_gr1_smb + niq_be_smb) / 2;
		inv = -at_gr1_lms;
	run;
	
	/* Factor Dataset */
/*	proc sql;
		create table &out. as 
		select a.excntry, a.&__date_col., a.mkt_vw_exc as mktrf, b.hml, b.smb_ff, c.roe, c.inv, c.smb_hxz
		from &mkt. as a 
		left join ff as b on a.excntry = b.excntry and a.&__date_col. = b.&__date_col.
		left join hxz as c on a.excntry = c.excntry and a.&__date_col. = c.&__date_col.;
	quit;
	*/
%mend;



%macro mispricing_factors(out=, data=, min_stks=, min_fcts=3);
	proc sql;
		create table chars1 as 
		select id, eom, excntry, chcsho_12m, eqnpo_12m, oaccruals_at, noa_at, at_gr1, ppeinv_gr1a, 
			o_score, ret_12_1, gp_at, niq_at
		from &data.
		where common=1 and primary_sec=1 and obs_main=1 and exch_main = 1 and not missing(ret_exc) and not missing(me)
		order by excntry, eom;
	quit;
	%let __vars = chcsho_12m eqnpo_12m oaccruals_at noa_at at_gr1 ppeinv_gr1a o_score ret_12_1 gp_at niq_at;
	%let __direction = -1 1 -1 -1 -1 -1 -1 1 1 1;
	%do i=1 %to 10;
		%let __v = %scan(&__vars., &i, %str(' '));
		%let __d = %scan(&__direction., &i, %str(' '));
		%if &__d. = 1 %then %do;
			%let __sort=;
		%end;
		%else %do;
			%let __sort=descending;
		%end;
		proc sql;
			create table __subset as 
			select *
			from chars1
			group by excntry, eom
			having count(&__v.) >= &min_stks.;
		quit;
		proc rank data=__subset out = __ranks(keep=excntry id eom rank_&__v.) &__sort. ties=mean f;
			by excntry eom;
			var &__v.;
			ranks rank_&__v.;
		run;
		proc sql;
			create table chars%eval(&i.+1) as
			select a.*, b.rank_&__v.
			from chars&i. as a left join __ranks as b
			on a.id=b.id and a.eom=b.eom;
		quit;
	%end;
	data &out.;
		set chars11;
		mispricing_perf = mean(rank_o_score, rank_ret_12_1, rank_gp_at, rank_niq_at);
		if missing(rank_o_score) + missing(rank_ret_12_1) + missing(rank_gp_at) + missing(rank_niq_at) > &min_fcts. then
			mispricing_perf = .;
		mispricing_mgmt = mean(rank_chcsho_12m, rank_eqnpo_12m, rank_oaccruals_at, rank_noa_at, rank_at_gr1, rank_ppeinv_gr1a);
		if missing(rank_chcsho_12m) + missing(rank_eqnpo_12m) + missing(rank_oaccruals_at) + missing(rank_noa_at) + missing(rank_at_gr1) + missing(rank_ppeinv_gr1a) > &min_fcts. then
			mispricing_mgmt = .;	
		keep id eom mispricing_perf mispricing_mgmt;
	run;
%mend;