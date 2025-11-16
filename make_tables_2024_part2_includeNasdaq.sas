libname storage '/scratch/ou/wangtong';
libname mydata '/home/ou/wangt657/data';

%global workpath;
%let workpath=/home/ou/wangt657/Underreaction to volatility;


%include "&workpath/macros/portrettable.sas";
%include "&workpath/macros/portreturn.sas";
%include "&workpath/macros/portchar.sas";
%include "&workpath/macros/postform_portbeta_v2.sas";
%include "&workpath/macros/vixportsubperiod_v2.sas";
%include "&workpath/macros/vixbetadnport.sas";
%include "&workpath/macros/asymvixbetas.sas";

%include "&workpath/macros/portfolio_indepsorts.sas";
%include "&workpath/macros/test_hypothesis_CRS.sas";
%include "&workpath/macros/alternative_portfolios.sas";
%include "&workpath/macros/crs_regressions.sas";
%include "&workpath/macros/crsreg.sas";
%include "&workpath/macros/winsor.sas";
%include "&workpath/macros/disagree_factor.sas";
%include "&workpath/macros/share issuance and option volume TABLES.sas";
%include "&workpath/macros/fvix.sas";

%include "&workpath/macros/asymmetricvixbeta_ts.sas";

%include "&workpath/macros/vixbeta_noevent_corr.sas";

%include "/home/ou/wangt657/mymacros/regression.sas";



  
*********************************************************************************************;
************************ Portfolio Returns and Pre-Ranking Betas ****************************;

*************===========================TABLE 1================================**************;
*443 monthly returns in full sample;
%portrettable(vixbeta, vixbeta, storage.vixout, ng=5, keepportret=1, portretname=vixportm, 
begindate='1Jan1986'd,enddate='30Nov2022'd, datafilter=filterprc>5 and meone>me_p20,  
betalist=vixbeta  mktbeta ,longterm=6, charnw=1);

%portrettable(vixbeta3f, vixbeta, storage.coskout1, ng=5, keepportret=1, portretname=vix3fportm, 
begindate='1Jan1986'd,enddate='30Nov2022'd, datafilter=filterprc>5 and meone>me_p20,  
betalist=vixbeta3f coskew mktbeta3f ,longterm=6, charnw=1);

%portrettable(coskew, vixbeta, storage.coskout2, ng=5, keepportret=1, portretname=cosk3fportm, 
begindate='1Jan1986'd,enddate='30Nov2022'd, datafilter=filterprc>5 and meone>me_p20,  
betalist=vixbeta3f coskew mktbeta3f ,longterm=6, charnw=1);


data vixout;
set storage.vixout
storage.coskout1
storage.coskout2;
run;

proc export data=vixout outfile="&workpath/tables/update2024/All Exchanges/TABLE1_PANEL_A.xlsx" dbms=xlsx replace; run;

data vixoutbeta;
set storage.vixoutbeta
storage.coskout1beta
storage.coskout2beta;
drop _name_;
run;

proc export data=vixoutbeta outfile="&workpath/tables/update2024/All Exchanges/TABLE1_PANEL_B.xlsx" dbms=xlsx replace; run;




***********===========================APPENDIX TABLE 1A================================***************;

%portrettable(vixbeta3fsc, vixbeta, storage.coskout3, ng=5,  
begindate='1Jan1986'd,enddate='30Nov2022'd, datafilter=filterprc>5 and meone>me_p20,  
betalist=vixbeta3fsc coskewsc mktbeta3fsc ,longterm=6, charnw=1);

%portrettable(coskewsc, vixbeta, storage.coskout4, ng=5, 
begindate='1Jan1986'd,enddate='30Nov2022'd, datafilter=filterprc>5 and meone>me_p20,  
betalist=vixbeta3fsc coskewsc mktbeta3fsc ,longterm=6, charnw=1);

data vixout;
set 
storage.coskout3
storage.coskout4;
run;

proc export data=vixout outfile="&workpath/tables/update2024/All Exchanges/TABLE1A_PANEL_A.xlsx" dbms=xlsx replace; run;


%portrettable(vixbeta, vixbeta, storage.vixouthalf1, ng=5, 
begindate='1Jan1986'd,enddate='31Dec2000'd, datafilter=filterprc>5 and meone>me_p20,  
betalist=vixbeta  mktbeta ,longterm=6, charnw=1);

%portrettable(vixbeta3f, vixbeta, storage.coskout1half1, ng=5,  
begindate='1Jan1986'd,enddate='31Dec2000'd, datafilter=filterprc>5 and meone>me_p20,  
betalist=vixbeta3f coskew mktbeta3f ,longterm=6, charnw=1);

%portrettable(coskew, vixbeta, storage.coskout2half1, ng=5,  
begindate='1Jan1986'd,enddate='31Dec2000'd, datafilter=filterprc>5 and meone>me_p20,  
betalist=vixbeta3f coskew mktbeta3f ,longterm=6, charnw=1);


%portrettable(vixbeta, vixbeta, storage.vixouthalf2, ng=5,  
begindate='1Jan2001'd,enddate='30Nov2022'd, datafilter=filterprc>5 and meone>me_p20,  
betalist=vixbeta  mktbeta ,longterm=6, charnw=1);

%portrettable(vixbeta3f, vixbeta, storage.coskout1half2, ng=5, 
begindate='1Jan2001'd,enddate='30Nov2022'd, datafilter=filterprc>5 and meone>me_p20,  
betalist=vixbeta3f coskew mktbeta3f ,longterm=6, charnw=1);

%portrettable(coskew, vixbeta, storage.coskout2half2, ng=5,  
begindate='1Jan2001'd,enddate='30Nov2022'd, datafilter=filterprc>5 and meone>me_p20,  
betalist=vixbeta3f coskew mktbeta3f ,longterm=6, charnw=1);

data vixout;
set storage.vixouthalf1
storage.vixouthalf2
storage.coskout1half1
storage.coskout1half2
storage.coskout2half1
storage.coskout2half2;
run;

proc export data=vixout outfile="&workpath/tables/update2024/All Exchanges/TABLE1A_PANEL_B.xlsx" dbms=xlsx replace; run;


%portrettable(vixbeta, vixbeta, storage.vixout, ng=5,  
begindate='1Jan1986'd,enddate='30Nov2022'd, datafilter=filterprc>5 and meone>me_p20,  
betalist=vixbeta  mktbeta ,longterm=6, charnw=1,ff5f=1);

%portrettable(vixbeta3f, vixbeta, storage.coskout1, ng=5, 
begindate='1Jan1986'd,enddate='30Nov2022'd, datafilter=filterprc>5 and meone>me_p20,  
betalist=vixbeta3f coskew mktbeta3f ,longterm=6, charnw=1,ff5f=1);

%portrettable(coskew, vixbeta, storage.coskout2, ng=5, 
begindate='1Jan1986'd,enddate='30Nov2022'd, datafilter=filterprc>5 and meone>me_p20,  
betalist=vixbeta3f coskew mktbeta3f ,longterm=6, charnw=1,ff5f=1);

%portrettable(vixbeta3fsc, vixbeta, storage.coskout3, ng=5,  
begindate='1Jan1986'd,enddate='30Nov2022'd, datafilter=filterprc>5 and meone>me_p20,  
betalist=vixbeta3fsc coskewsc mktbeta3fsc ,longterm=6, charnw=1,ff5f=1);

%portrettable(coskewsc, vixbeta, storage.coskout4, ng=5, 
begindate='1Jan1986'd,enddate='30Nov2022'd, datafilter=filterprc>5 and meone>me_p20,  
betalist=vixbeta3fsc coskewsc mktbeta3fsc ,longterm=6, charnw=1,ff5f=1);

data vixout;
set storage.vixout
storage.coskout1
storage.coskout2
storage.coskout3
storage.coskout4;
run;

proc export data=vixout outfile="&workpath/tables/update2024/All Exchanges/TABLE1A_PANEL_C.xlsx" dbms=xlsx replace; run;


************************ Portfolio Returns and Pre-Ranking Betas (END)****************************;
**************************************************************************************************;


**************************************************************************************************;
********************************* Post Ranking Performance ***************************************;

**************===========================TABLE 2================================******************;

%portrettable(vixbeta, vixbeta, storage.vixout, ng=5, keepportret=1, portretname=vixportmadjm, 
begindate='1Jan1986'd,enddate='30Nov2022'd, datafilter=filterprc>5 and meone>me_p20,  
betalist=vixbeta  mktbeta ,longterm=6, charnw=1, retname=mktadjret);

%portrettable(vixbeta3f, vixbeta, storage.coskout1, ng=5, keepportret=1, portretname=vix3fportmadjm, 
begindate='1Jan1986'd,enddate='30Nov2022'd, datafilter=filterprc>5 and meone>me_p20,  
betalist=vixbeta3f coskew mktbeta3f ,longterm=6, charnw=1, retname=mktadjret);

%portrettable(coskew, vixbeta, storage.coskout2, ng=5, keepportret=1, portretname=cosk3fportmadjm, 
begindate='1Jan1986'd,enddate='30Nov2022'd, datafilter=filterprc>5 and meone>me_p20,  
betalist=vixbeta3f coskew mktbeta3f ,longterm=6, charnw=1, retname=mktadjret);

*9304 daily observations in full sample;
%postform_portbeta(Day,vixholdbeta,keepport=1,portname=vixportd,START=1jan1986,END=31dec2022, filters=meone>me_p20 and filterprc>5);
%postform_portbeta(Day,vix3fholdbeta,betaname=vixbeta3f, betaname2=coskew, factornum=3,keepport=1, portname=vix3fportd,START=1jan1986,END=31dec2022, filters=meone>me_p20 and filterprc>5);
%postform_portbeta(Day,cosk3fholdbeta,betaname=coskew, betaname2=vixbeta3f, factorname1=mktsqr, factorname2=dvix, factornum=3,keepport=1, portname=cosk3fportd,START=1jan1986,END=31dec2022, filters=meone>me_p20 and filterprc>5);


data holdbeta(where=(paraname not in ("Up beta" "Down beta")));
set storage.vixholdbetaday
storage.vix3fholdbetaday
storage.cosk3fholdbetaday;
drop _name_;
run;

proc export data=holdbeta outfile="&workpath/tables/update2024/All Exchanges/TABLE2_PANEL_A.xlsx" dbms=xlsx replace; run;


%vixportsubperiod(vixportm1, vixportmadjm1, vixportd, vixportbyvix);
%vixportsubperiod(vix3fportm1, vix3fportmadjm1, vix3fportd, vix3fportbyvix);
%vixportsubperiod(cosk3fportm1, cosk3fportmadjm1, cosk3fportd, cosk3fportbyvix);

data vixbyvixday;
merge storage.vixportbyvixd(keep=vixr ret rethdg stradret) 
storage.vix3fportbyvixd(keep=vixr ret rethdg  rename=(ret=v3ret rethdg=v3hdg)) 
storage.cosk3fportbyvixd(keep=vixr ret rethdg rename=(ret=c3ret rethdg=c3hdg));
by vixr;
run;

data vixbyvixm;
merge storage.vixportbyvixm(keep=vixr ret rethdg stradret vsret) 
storage.vix3fportbyvixm(keep=vixr ret rethdg  rename=(ret=v3ret rethdg=v3hdg)) 
storage.cosk3fportbyvixm(keep=vixr ret rethdg rename=(ret=c3ret rethdg=c3hdg));
by vixr;
run;

data vixbyvixdaysub;
merge 
storage.vixportbyvixdsubp(keep=vixr rethdg rethdg2)  
storage.vix3fportbyvixdsubp(keep=vixr rethdg  rethdg2 rename=(rethdg=v3hdg rethdg2=v3hdg2)) 
storage.cosk3fportbyvixdsubp(keep=vixr rethdg  rethdg2 rename=(rethdg=c3hdg rethdg2=c3hdg2));
by vixr;
run;

data vixbyvixmsub;
merge 
storage.vixportbyvixmsubp(keep=vixr rethdg rethdg2)  
storage.vix3fportbyvixmsubp(keep=vixr rethdg  rethdg2 rename=(rethdg=v3hdg rethdg2=v3hdg2))
storage.cosk3fportbyvixmsubp(keep=vixr rethdg  rethdg2 rename=(rethdg=c3hdg rethdg2=c3hdg2));
by vixr;
run;


proc export data=vixbyvixday outfile="&workpath/tables/update2024/All Exchanges/TABLE2_PANEL_B.xlsx" dbms=xlsx replace; run;
proc export data=vixbyvixm outfile="&workpath/tables/update2024/All Exchanges/TABLE2_PANEL_C.xlsx" dbms=xlsx replace; run;

proc export data=vixbyvixdaysub outfile="&workpath/tables/update2024/All Exchanges/TABLE2_PANEL_D1.xlsx" dbms=xlsx replace; run;
proc export data=vixbyvixmsub outfile="&workpath/tables/update2024/All Exchanges/TABLE2_PANEL_D2.xlsx" dbms=xlsx replace; run;


******************************* Post Ranking Performance (END)************************************;
**************************************************************************************************;


**************************************************************************************************;
***************************************** FVIX ***************************************************;

%fvix;

proc export data= storage.fvixrep outfile="&workpath/tables/update2024/All Exchanges/TABLE2_PANEL_E.xlsx" dbms=xlsx replace; run;

**************************************************************************************************;
*********************************** Intraday/Overnight Betas *************************************;

**************===========================TABLE 3================================******************;
/*
%vixbetadnport(1993,2022, myfilter=meone>me_p20);

proc export data=storage.vixoutdn outfile="&workpath/tables/update2024/All Exchanges/TABLE3_PANEL_A.xlsx" dbms=xlsx replace; run;

proc export data=storage.dnbyvix outfile="&workpath/tables/update2024/All Exchanges/TABLE3_PANEL_B.xlsx" dbms=xlsx replace; run;
*/

********************************* Intraday/Overnight Betas (END) *********************************;
**************************************************************************************************;


**************************************************************************************************;
************************************* Asymmetric VIX betas ***************************************;

**************===========================TABLE 4================================******************;

%asymvixbetas(1986, 2022, myfilter=meone>me_p20, postrank=1);

proc export data=storage.asymport outfile="&workpath/tables/update2024/All Exchanges/TABLE4_PANEL_A.xlsx" dbms=xlsx replace; run;

proc export data=storage.asymbyvix outfile="&workpath/tables/update2024/All Exchanges/TABLE4_PANEL_B.xlsx" dbms=xlsx replace; run;

proc export data=storage.vixasymaltout outfile="&workpath/tables/update2024/All Exchanges/TABLE4_PANEL_A2.xlsx" dbms=xlsx replace; run;



********************************** Asymmetric VIX betas (END) ************************************;
**************************************************************************************************;

**************************************************************************************************;
********************************** Asymmetric Time-Series Prediction  ****************************;


%asymmetricvixbeta_ts(dvix, ret, vixbeta, vixbetaneg, suffix=sym, istart=6, dsind=0, filters=filterprc>5 and meone>me_p20, portdata=vixportm1);

%asymmetricvixbeta_ts(dvix, ret, vixbetapos, vixbetaneg, suffix=pos, istart=6, dsind=1, filters=filterprc>5 and meone>me_p20);

%asymmetricvixbeta_ts(dvix, ret, vixbetaneg, vixbetapos, suffix=neg, istart=6, dsind=1, filters=filterprc>5 and meone>me_p20);

data pred1mlong;
merge pred1mlongsym pred1mlongpos(keep=coef rename=(coef=coefpos)) pred1mlongneg(keep=coef rename=(coef=coefneg));
run;
data pred1mshort;
merge pred1mshortsym(rename=(coef=coefsym2)) 
pred1mshortpos(keep=coef rename=(coef=coefpos2)) 
pred1mshortneg(keep=coef rename=(coef=coefneg2));
run;
proc sql;
create table storage.pred1m
as select a.*, b.coefsym2, b.coefpos2, b.coefneg2
from pred1mlong a left join pred1mshort b 
on a.paraname=b.paraname
and a._name_=b._name_;
quit;
proc sort data=storage.pred1m; by ind _name_; run;
data storage.pred1m(drop=ind _name_); retain paraname coefsym2 coef coefpos2 coefpos coefneg2 coefneg; set storage.pred1m;  run;

proc export data=storage.pred1m outfile="&workpath/tables/update2024/All Exchanges/TABLE5_PANEL_A.xlsx" dbms=xlsx replace; run;

%asymmetricvixbeta_ts(dvix, ret, vixbetapos, vixbetaneg, suffix=pos, istart=1, dsind=1, filters=filterprc>5 and meone>me_p20 and pnum>=5 and nnum>=5);

proc export data=pred1mlongpos(drop=ind _name_ coef6) outfile="&workpath/tables/update2024/All Exchanges/TABLE5_PANEL_B.xlsx" 
dbms=xlsx replace; run;


%asymmetricvixbeta_ts(derv, ret, vixbetapos, vixbetaneg, suffix=posderv, istart=6, dsind=1, filters=filterprc>5 and meone>me_p20, jointreg=1 );

%asymmetricvixbeta_ts(surprise, ret, vixbetapos, vixbetaneg, suffix=lm, istart=1, dsind=1, filters=filterprc>5 and meone>me_p20 );

%asymmetricvixbeta_ts(surprise, mktadjret, vixbetapos, vixbetaneg, suffix=lmadj, istart=6, dsind=1, filters=filterprc>5 and meone>me_p20 );

%asymmetricvixbeta_ts(dvix, mktadjret, vixbetapos, vixbetaneg, testmarket=1, suffix=vixadj, istart=6, dsind=1, filters=filterprc>5 and meone>me_p20 );


data mktpred;
merge mktlmestimates(keep=parameter estimate tvalue) 
mktvixestimates(keep=parameter estimate tvalue rename=(estimate=estimatevix tvalue=tvaluevix))
vixfutestimates(keep=parameter estimate tvalue rename=(estimate=estimatesfut tvalue=tvaluefut))
stradestimates(keep=parameter estimate tvalue rename=(estimate=estimatestrad tvalue=tvaluestrad))
swapestimates(keep=parameter estimate tvalue rename=(estimate=estimateswap tvalue=tvalueswap))
swaptjestimates(keep=parameter estimate tvalue rename=(estimate=estimateswaptj tvalue=tvalueswaptj));
run;


proc export data=mktpred outfile="&workpath/tables/update2024/All Exchanges/TABLE6_PANEL_A.xlsx" dbms=xlsx replace; run;


data pred1mlonglm;
merge pred1mlonglm(drop=ind _name_) 
pred1mlonglmadj(keep=coef rename=(coef=coefadj)) 
pred1mlongvixadj(keep=coef rename=(coef=coefvixadj));
run; 


proc export data=pred1mlonglm outfile="&workpath/tables/update2024/All Exchanges/TABLE6_PANEL_B.xlsx" dbms=xlsx replace; run;


data mktpred2;
merge mktlmestimates2(keep=parameter estimate tvalue) 
vixfutestimates2(keep=parameter estimate tvalue rename=(estimate=estimatesfut tvalue=tvaluefut))
stradestimates2(keep=parameter estimate tvalue rename=(estimate=estimatestrad tvalue=tvaluestrad))
swapestimates2(keep=parameter estimate tvalue rename=(estimate=estimateswap tvalue=tvalueswap))
swaptjestimates2(keep=parameter estimate tvalue rename=(estimate=estimateswaptj tvalue=tvalueswaptj));
run;



********************************** Asymmetric Time-Series Prediction (END)  ****************************;
********************************************************************************************************;

********************************************************************************************************;
*********************************** Exclude Events and Examine OIB *************************************;


%portrettable(vixbetapos, vixbetaasymnoevent, vixposoutnoe, ng=5, keepportret=0, portretname=posvixportm,
begindate="1Jan1986"d,enddate="30Nov2022"d, datafilter=filterprc>5 and meone>me_p20,  
betalist=vixbeta,longterm=6, doublesort=1, dsvar=vixbetaneg, nds=5);


%portrettable(vixbeta, vixbetaasymnoevent, vixoutnoe, ng=5, keepportret=0, portretname=posvixportm,
begindate="1Jan1986"d,enddate="30Nov2022"d, datafilter=filterprc>5 and meone>me_p20,  
betalist=vixbeta,longterm=6, doublesort=0, dsvar=vixbetaneg, nds=5);


%portrettable(posoibbeta1, vixbetawithoib, storage.vixout, ng=5, keepportret=0, portretname=vixportm, 
begindate='1Jan1993'd,enddate='31Dec2021'd, datafilter=filterprc>5 and meone>me_p20 and n=0,  
betalist=posoibbeta1  negoibbeta1 ,longterm=6, charnw=1, doublesort=1, dsvar=negoibbeta1, nds=5);


%portrettable(negoibbeta1, vixbetawithoib, storage.vixout, ng=5, keepportret=0, portretname=vixportm, 
begindate='1Jan1993'd,enddate='31Dec2021'd, datafilter=filterprc>5 and meone>me_p20 and n=0,  
betalist=posoibbeta1  negoibbeta1 ,longterm=6, charnw=1, doublesort=1, dsvar=posoibbeta1, nds=5);


%portrettable(posoibbetaall, vixbetawithoib, storage.vixout, ng=5, keepportret=0, portretname=vixportm, 
begindate='1Jan1993'd,enddate='31Dec2021'd, datafilter=filterprc>5 and meone>me_p20 and n=0,  
betalist=posoibbetaall negoibbetaall,longterm=6, charnw=1, doublesort=1, dsvar=negoibbetaall, nds=5);


%portrettable(negoibbetaall, vixbetawithoib, storage.vixout, ng=5, keepportret=0, portretname=vixportm, 
begindate='1Jan1993'd,enddate='31Dec2021'd, datafilter=filterprc>5 and meone>me_p20 and n=0,  
betalist=posoibbetaall negoibbetaall,longterm=6, charnw=1, doublesort=1, dsvar=posoibbetaall, nds=5);




**************************************************************************************************;
*********************************** Fama-MacBeth Regressions *************************************;
**************===========================TABLE 9================================******************;

%crs_regressions;
proc export data=storage.fullcrstable(drop=parameter ind _name_) outfile="&workpath/tables/update2024/TABLE9.xlsx" dbms=xlsx replace; run;

******************************** Fama-MacBeth Regressions (END) **********************************;
**************************************************************************************************;



**************************************************************************************************;
******************************** Test Model 1 Cash-Flow Betas ************************************;
**************===========================TABLE 5================================******************;
%disagreement_port(sortvar=vixbeta);
proc export data=storage.cfbetadsyear outfile="&workpath/tables/update2024/TABLE5.xlsx" dbms=xlsx replace; run;

**************===========================APPENDIX TABLE A2================================******************;
proc export data=storage.cfbetadsyearrobust outfile="&workpath/tables/update2024/TABLEA2.xlsx" dbms=xlsx replace; run;

****************************** Test Model 1 Cash-Flow Betas (END) ********************************;
**************************************************************************************************;


**************************************************************************************************;
************************************* Time Series Relation ***************************************;

**************===========================TABLE 6================================******************;
%include "&workpath/macros/test_hypothesis_timeseries.sas";

%test_hypothesis_timeseries(storage.vixportm1, windown=12, nw=18, scalebyvar=1, myfilter=meone>me_p20);
proc export data=storage.roll12 outfile="&workpath/tables/update2024/All Exchanges/TABLE6_PANEL_B.xlsx" dbms=xlsx replace; run;
%test_hypothesis_timeseries(storage.vixportm1, windown=12, nw=18, scalebyvar=0, myfilter=meone>me_p20);
proc export data=storage.roll12 outfile="&workpath/tables/update2024/All Exchanges/TABLE6_PANEL_A.xlsx" dbms=xlsx replace; run;
proc export data=alphabysign outfile="&workpath/tables/update2024/All Exchanges/TABLE6_PANEL_C.xlsx" dbms=xlsx replace; run;

**************=========================APPENDIX TABLE 3A=========================******************;
%test_hypothesis_timeseries(storage.vixportm1, windown=24, nw=36, scalebyvar=1, myfilter=meone>me_p20);
proc export data=storage.roll24 outfile="&workpath/tables/update2024/All Exchanges/TABLEA3_PANEL_A.xlsx" dbms=xlsx replace; run;
%test_hypothesis_timeseries(storage.vixportm1, windown=24, nw=36, scalebyvar=0, myfilter=meone>me_p20);
proc export data=storage.roll24 outfile="&workpath/tables/update2024/All Exchanges/TABLEA3_PANEL_A.xlsx" dbms=xlsx replace; run;
proc export data=storage.roll12no08 outfile="&workpath/tables/update2024/All Exchanges/TABLEA3_PANEL_B.xlsx" dbms=xlsx replace; run;
proc export data=storage.roll24no08 outfile="&workpath/tables/update2024/All Exchanges/TABLEA3_PANEL_B.xlsx" dbms=xlsx replace; run;

*********************************** Time Series Relation (END)************************************;
**************************************************************************************************;


**************************************************************************************************;
************************************ Test Disagreement Model *************************************;

%disagree_factor;
proc export data=storage.disagreg outfile="&workpath/tables/update2024/TABLE7_PANEL_A.xlsx" dbms=xlsx replace; run;


%tohypothesis(sortvar=vixbeta);
proc export data=storage.tohyp outfile="&workpath/tables/update2024/TABLE7_PANEL_B.xlsx" dbms=xlsx replace; run;


********************************** Test Disagreement Model (END)***********************************;
***************************************************************************************************;



***************************************************************************************************;
************************************** Alternative Portfolios *************************************;

%alterportret;
%alterportsub;
proc export data=vixout outfile="&workpath/tables/update2024/TABLE8_PANEL_A.xlsx" dbms=xlsx replace; run;
proc export data=storage.vixbyvixdayalt outfile="&workpath/tables/update2024/TABLE8_PANEL_B_d.xlsx" dbms=xlsx replace; run;
proc export data=storage.vixbyvixmalt outfile="&workpath/tables/update2024/TABLE8_PANEL_B_m.xlsx" dbms=xlsx replace; run;


************************************* Alternative Portfolios (END) *********************************;
****************************************************************************************************;

%irrationalitytables(meone>=me_p20 and npatentnorm<=.001);

data doublesorts1;
set 
storage.dsvixportnetito
storage.dsvixportto
storage.dsvixportni
storage.dsvixportopt1
storage.dsvixportopt2;
*storage.dsvixportrd;
run;

/*
storage.dsvixportbeta
storage.dsvixportat
storage.dsvixportage
*/
proc export data=doublesorts1 outfile="&workpath/tables/update2024/DoubleSorts_NoControl.xlsx" dbms=xlsx replace; run;

data doublesorts2;
set storage.dsvixportoptres
storage.dsvixportnires
storage.dsvixportnetitores
storage.dsvixporttores
storage.dsvixportnetitores;
run;

proc export data=doublesorts2 outfile="&workpath/tables/update2024/DoubleSorts_Control.xlsx" dbms=xlsx replace; run;




%portrettable(vixbeta, vixbeta2, storage.vixout, ng=5, keepportret=1, portretname=vixportm, 
begindate='1Jan1986'd,enddate='31Dec2022'd, datafilter=filterprc>5 and meone>me_p20 and
 (missing(rd) or (not missing(rd) and rd=0)),  
betalist=vixbeta  mktbeta ,longterm=6, charnw=1);




data vixbeta2; 
set storage.vixbeta2(where=(meone>me_p20 and 
filterprc>5 and not missing(meone) and not missing(beta)));
ret=holdret;
me=meone;
if niyear>0 then netito=max(min(niyear, niyear-itoyear),0);
else netito=min(max(niyear, niyear-itoyear),0);
netito2=niyear-itoyear;
if itoyear=. then itoyear2=0; else itoyear2=itoyear;
if missing(rd) then rd2=0; else rd2=rd;
format rankdate yymmdd10.;
run;


data tmp; set vixbeta2; where missing(rd); run;

data tmp; set vixbeta2; where not missing(rd); run;

data tmp; set vixbeta2; where not missing(rd) and rd=0; run;

****************************************************************************************************;
************************************* Irrationality Measures ***************************************;

data storage.vixdatard2;
set storage.vixdatard;
if missing(rd) then rd=0;
if missing(npatentnorm) then npatentnorm=0;
run;


%portrettable(vixbeta, vixbeta, storage.vixout, ng=5, keepportret=1, portretname=vixportm, 
begindate='1Jan1986'd,enddate='31Dec2022'd, datafilter=filterprc>5 and meone>me_p20 ,  
betalist=vixbeta  mktbeta ,longterm=6, charnw=1);


proc sql;
create table tmp
as select a.*, b.sent_orth
from storage.vixportm12 a left join storage.bwsentiment b 
on a.rankdate=b.monthenddate;
quit;

proc sql;
create table tmp
as select a.*, b.dp, b.tms, b.dfy
from tmp a left join STORAGE.GWPREDICTORSMONTHLY b 
on a.rankdate=b.monthenddate;quit;

proc sql;
create table tmp
as select a.*, b.cay
from tmp a left join storage.gwpredictorsqtr b 
on intck('month',b.qenddate,a.rankdate) in (0 1 2);
quit;

proc sql;
create table tmp
as select a.*, b.ret as ret1
from tmp a left join storage.vixportm1 b 
on a.port=b.port
and a.rankdate=b.rankdate;
quit;

proc sort data=tmp; by port rankdate; run;
data tmp; set tmp; format rankdate yymmdd10.; run;
proc export data=tmp(keep=rankdate port ret1 ret sent_orth dp tms dfy cay) 
outfile="&workpath/tables/update2024/sentimentout.csv" dbms=csv replace; run;


/*
proc sql;
create table tmp
as select a.*, b.full_sample, b.real_time, b.real_time_random_walk_
from tmp a left join storage.martin_sentiment b 
on intck('month',a.rankdate,b.date)=0;
quit;
*/


proc sql;
create table tmp 
as select a.*, b.ret as lagret, b.ret1 as lagret1
from tmp a left join tmp b 
on a.port=b.port
and intck('month', b.rankdate, a.rankdate)=1;
quit;

proc sort data=tmp; by port rankdate; run;

proc model data=tmp;
   by port;
   instruments sent_orth lagret dp tms dfy cay;
   ret=b0+b1*sent_orth+b11*lagret+b2*dp+b3*tms+b4*dfy+b5*cay;
   fit ret/ gmm kernel=qs vardef=n;
   ods output ParameterEstimates=estimates;
run; 



%portrettable(vixbetapos, vixbeta, vixposout, ng=5, keepportret=1, portretname=posvixportm,
begindate="1Jan1986"d,enddate="31Dec2022"d, datafilter=filterprc>5 and meone>me_p20 and pnum>=5 and nnum>=5,  
betalist=vixbeta,longterm=6);


data bwsent;
set mydata.bwsent;
dsent_orth=sent_orth-lag(sent_orth);
run;

proc sql;
create table tmp
as select a.*, b.sent_orth , b.dsent_orth
from storage.posvixportm1 a left join bwsent b 
on a.rankdate=b.monthenddate;
quit;

proc sort data=tmp; by port rankdate; run;

proc model data=tmp;
   by port;
   instruments sent_orth;
   ret=b0+b1*sent_orth;
   fit ret/ gmm kernel=qs vardef=n;
   ods output ParameterEstimates=estimates;
run; 


%portrettable(vixbetaneg, vixbeta, vixposout, ng=5, keepportret=1, portretname=negvixportm,
begindate="1Jan1986"d,enddate="31Dec2022"d, datafilter=filterprc>5 and meone>me_p20 and pnum>=5 and nnum>=5,  
betalist=vixbeta,longterm=6);



data bwsent;
set mydata.bwsent;
dsent_orth=sent_orth-lag(sent_orth);
run;

proc sql;
create table tmp
as select a.*, b.sent_orth , b.dsent_orth
from storage.negvixportm1 a left join bwsent b 
on a.rankdate=b.monthenddate;
quit;

proc sort data=tmp; by port rankdate; run;

proc model data=tmp;
   by port;
   instruments sent_orth;
   ret=b0+b1*sent_orth;
   fit ret/ gmm kernel=qs vardef=n;
   ods output ParameterEstimates=estimates;
run; 


*********************************** Irrationality Measures (END) ************************************;
****************************************************************************************************;
proc sql;
create table vixportm1
as select a.*, b.ret as rethdg
from storage.vixportm1(where=(port="port5_1")) a left join storage.vixportmadjm1(where=(port="port5_1")) b 
on a.port=b.port
and a.retdate=b.retdate;
quit;

proc sql;
create table vixcboe
as select distinct vix, date, intnx('month',date,0,'E') as monthend 
from cboe.cboe 
where not missing(vix);
quit;

proc sort data=vixcboe; by monthend descending date; run;
proc sort data=vixcboe(keep=vix monthend date) nodupkey; by monthend; run;

data vixcboe;
set 
storage.earlyvix(where=('1jan1986'd<monthend<'1jan1990'd) keep=monthend vix)
vixcboe(drop=date);
run;


proc sort data=vixcboe; by monthend; run;

data vixcboe;
set vixcboe;
dvixraw=vix-lag(vix);
run;

proc sort data=vixportm1; by rankdate; run;

proc means data=vixportm1(where=(not missing(rethdg) and not missing(vixr))) noprint;  var ret rethdg vsret vsr stradret; 
output out=tmp mean=ret rethdg vsret vsr stradret; run;

data tmp; 
set vixportm1;
where missing(rethdg);
run;

data tmp;
set storage.welchbetaadd;
run;

proc means data=storage.vixportd(where=(not missing(ret))) noprint; 
var ret rethdg stradret; 
output out=tmp
mean=ret rethdg stradret; run;

data tmp; set storage.vixportd(where=(port="port5_1" and not missing(mktadjret) and not missing(dvix))); run;

data tmp; set storage.vixfactorday1(where=('1jan1986'd<=date<'1jan2023'd)); run;

proc sql;
create table tmp 
as select distinct date, vix, vxo
from cboe.cboe(where=('1feb1986'd<=date<'1jan2023'd));
quit;
proc sql;
create table tmp(where=(missing(vxo) )) 
as select a.*, b.date as datecrsp
from tmp a right join crsp.dsi(where=('1feb1986'd<=date<'1jan2023'd)) b 
on a.date=b.date;
quit;

data tmp; set crsp.dsi(where=('1feb1986'd<=date<'1jan2023'd)) ; run;

data vixportd; 
set storage.vixportd(where=(not missing(dvix) and date>"1jan1986"d and port="port5_1"));
rethdg=mktadjret;
run;

/*
proc sql;
create table vixportd
as select a.*, b.stradret
from vixportd a left join storage.dailystraddle b 
on a.futdate=b.date;
quit;*/

proc sql;
create table vixportd
as select a.*, b.stradret*100 as stradret
from vixportd a left join storage.dailystraddle b 
on a.futdate=b.date;
quit;
proc sort data=vixportd; by date; run;
data vixportd; set vixportd; format date yymmdd10.;run;
proc rank data=vixportd(where=(not missing(dvix) and date>="1jan&startyear2"d)) groups=10 out=vixportd;
var dvix; ranks vixr; run;



%portrettable(vixbetapos, vixbeta, vixposout, ng=5, keepportret=1, portretname=posvixportm,
begindate="1Jan1986"d,enddate="30Nov2022"d, datafilter=filterprc>5 and meone>me_p20,  
betalist=vixbeta,longterm=6);

%portrettable(vixbetapos, vixbeta, vixposoutds, ng=5, keepportret=1, portretname=posvixportm,
begindate="1Jan1986"d,enddate="30Nov2022"d, datafilter=filterprc>5 and meone>me_p20,  
betalist=vixbeta,longterm=6, doublesort=1, dsvar=vixbetaneg, nds=5);

data tmp; set storage.posvixportm1; 
where not missing(exret) and not missing(mktrf) and not missing(smb) and not missing(hml) and not missing(umd);
run;


%postform_portbeta(Day,posvixholdbeta, betaname=vixbetapos, keepport=1, portname=posvixportd, 
betadata=vixbeta, filters=filterprc>5 and &myfilter, ds=1, dsname=vixbetaneg);
*******\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\ END OF FILE ////////////////////////////////////////******;