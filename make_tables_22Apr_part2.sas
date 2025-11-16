libname storage '/scratch/ou/wangtong';
%global workpath;
%let workpath=/home/ou/wangt657/Underreaction to volatility;


%include "&workpath/macros/portrettable.sas";
%include "&workpath/macros/portreturn.sas";
%include "&workpath/macros/portchar.sas";
%include "&workpath/macros/postform_portbeta.sas";
%include "&workpath/macros/vixportsubperiod.sas";
%include "&workpath/macros/vixbetadnport.sas";
%include "&workpath/macros/asymvixbetas.sas";
%include "&workpath/macros/regression.sas";
%include "&workpath/macros/portfolio_indepsorts.sas";
%include "&workpath/macros/test_hypothesis_CRS.sas";
%include "&workpath/macros/alternative_portfolios.sas";
%include "&workpath/macros/crs_regressions.sas";
%include "&workpath/macros/crsreg.sas";
%include "&workpath/macros/winsor.sas";
%include "&workpath/macros/disagree_factor.sas";

%include "&workpath/macros/share issuance and option volume TABLES.sas";

*********************************************************************************************;
************************ Portfolio Returns and Pre-Ranking Betas ****************************;

*************===========================TABLE 1================================**************;
%portrettable(vixbeta, vixbeta, storage.vixout, ng=5, keepportret=1, portretname=vixportm, 
begindate='1Jan1986'd,enddate='31Dec2022'd, datafilter=filterprc>5 and exchcd^=3,  
betalist=vixbeta  mktbeta ,longterm=6, charnw=1);

%portrettable(vixbeta3f, vixbeta, storage.coskout1, ng=5, keepportret=1, portretname=vix3fportm, 
begindate='1Jan1986'd,enddate='31Dec2022'd, datafilter=filterprc>5 and exchcd^=3,  
betalist=vixbeta3f coskew mktbeta3f ,longterm=6, charnw=1);

%portrettable(coskew, vixbeta, storage.coskout2, ng=5, keepportret=1, portretname=cosk3fportm, 
begindate='1Jan1986'd,enddate='31Dec2022'd, datafilter=filterprc>5 and exchcd^=3,  
betalist=vixbeta3f coskew mktbeta3f ,longterm=6, charnw=1);


data vixout;
set storage.vixout
storage.coskout1
storage.coskout2;
run;

proc export data=vixout outfile="&workpath/tables/update2024/TABLE1_PANEL_A.xlsx" dbms=xlsx replace; run;

data vixoutbeta;
set storage.vixoutbeta
storage.coskout1beta
storage.coskout2beta;
drop _name_;
run;

proc export data=vixoutbeta outfile="&workpath/tables/update2024/TABLE1_PANEL_B.xlsx" dbms=xlsx replace; run;


%portrettable(vixbeta, vixbeta, storage.vixoutnasdaq, ng=5, keepportret=1, portretname=ndvixportm, 
begindate='1Jan1986'd,enddate='31Dec2022'd, datafilter=filterprc>5 and exchcd=3,  
betalist=vixbeta  mktbeta,longterm=6, charnw=1);



***********===========================APPENDIX TABLE 1A================================***************;

%portrettable(vixbeta3fsc, vixbeta, storage.coskout3, ng=5,  
begindate='1Jan1986'd,enddate='31Dec2022'd, datafilter=filterprc>5 and exchcd^=3,  
betalist=vixbeta3fsc coskewsc mktbeta3fsc ,longterm=6, charnw=1);

%portrettable(coskewsc, vixbeta, storage.coskout4, ng=5, 
begindate='1Jan1986'd,enddate='31Dec2022'd, datafilter=filterprc>5 and exchcd^=3,  
betalist=vixbeta3fsc coskewsc mktbeta3fsc ,longterm=6, charnw=1);

data vixout;
set 
storage.coskout3
storage.coskout4;
run;

proc export data=vixout outfile="&workpath/tables/update2024/TABLE1A_PANEL_A.xlsx" dbms=xlsx replace; run;


%portrettable(vixbeta, vixbeta, storage.vixouthalf1, ng=5, 
begindate='1Jan1986'd,enddate='31Dec2000'd, datafilter=filterprc>5 and exchcd^=3,  
betalist=vixbeta  mktbeta ,longterm=6, charnw=1);

%portrettable(vixbeta3f, vixbeta, storage.coskout1half1, ng=5,  
begindate='1Jan1986'd,enddate='31Dec2000'd, datafilter=filterprc>5 and exchcd^=3,  
betalist=vixbeta3f coskew mktbeta3f ,longterm=6, charnw=1);

%portrettable(coskew, vixbeta, storage.coskout2half1, ng=5,  
begindate='1Jan1986'd,enddate='31Dec2000'd, datafilter=filterprc>5 and exchcd^=3,  
betalist=vixbeta3f coskew mktbeta3f ,longterm=6, charnw=1);


%portrettable(vixbeta, vixbeta, storage.vixouthalf2, ng=5,  
begindate='1Jan2001'd,enddate='31Dec2022'd, datafilter=filterprc>5 and exchcd^=3,  
betalist=vixbeta  mktbeta ,longterm=6, charnw=1);

%portrettable(vixbeta3f, vixbeta, storage.coskout1half2, ng=5, 
begindate='1Jan2001'd,enddate='31Dec2022'd, datafilter=filterprc>5 and exchcd^=3,  
betalist=vixbeta3f coskew mktbeta3f ,longterm=6, charnw=1);

%portrettable(coskew, vixbeta, storage.coskout2half2, ng=5,  
begindate='1Jan2001'd,enddate='31Dec2022'd, datafilter=filterprc>5 and exchcd^=3,  
betalist=vixbeta3f coskew mktbeta3f ,longterm=6, charnw=1);

data vixout;
set storage.vixouthalf1
storage.vixouthalf2
storage.coskout1half1
storage.coskout1half2
storage.coskout2half1
storage.coskout2half2;
run;

proc export data=vixout outfile="&workpath/tables/update2024/TABLE1A_PANEL_B.xlsx" dbms=xlsx replace; run;


%portrettable(vixbeta, vixbeta, storage.vixout, ng=5,  
begindate='1Jan1986'd,enddate='31Dec2022'd, datafilter=filterprc>5 and exchcd^=3,  
betalist=vixbeta  mktbeta ,longterm=6, charnw=1,ff5f=1);

%portrettable(vixbeta3f, vixbeta, storage.coskout1, ng=5, 
begindate='1Jan1986'd,enddate='31Dec2022'd, datafilter=filterprc>5 and exchcd^=3,  
betalist=vixbeta3f coskew mktbeta3f ,longterm=6, charnw=1,ff5f=1);

%portrettable(coskew, vixbeta, storage.coskout2, ng=5, 
begindate='1Jan1986'd,enddate='31Dec2022'd, datafilter=filterprc>5 and exchcd^=3,  
betalist=vixbeta3f coskew mktbeta3f ,longterm=6, charnw=1,ff5f=1);

%portrettable(vixbeta3fsc, vixbeta, storage.coskout3, ng=5,  
begindate='1Jan1986'd,enddate='31Dec2022'd, datafilter=filterprc>5 and exchcd^=3,  
betalist=vixbeta3fsc coskewsc mktbeta3fsc ,longterm=6, charnw=1,ff5f=1);

%portrettable(coskewsc, vixbeta, storage.coskout4, ng=5, 
begindate='1Jan1986'd,enddate='31Dec2022'd, datafilter=filterprc>5 and exchcd^=3,  
betalist=vixbeta3fsc coskewsc mktbeta3fsc ,longterm=6, charnw=1,ff5f=1);

data vixout;
set storage.vixout
storage.coskout1
storage.coskout2
storage.coskout3
storage.coskout4;
run;

proc export data=vixout outfile="&workpath/tables/update2024/TABLE1A_PANEL_C.xlsx" dbms=xlsx replace; run;


************************ Portfolio Returns and Pre-Ranking Betas (END)****************************;
**************************************************************************************************;



**************************************************************************************************;
********************************* Post Ranking Performance ***************************************;

**************===========================TABLE 2================================******************;

%postform_portbeta(Day,vixholdbeta,keepport=1,portname=vixportd,START=1jan1986,END=31dec2022);
%postform_portbeta(Day,vix3fholdbeta,betaname=vixbeta3f, betaname2=coskew, factornum=3,keepport=1, portname=vix3fportd,START=1jan1986,END=31dec2022);
%postform_portbeta(Day,cosk3fholdbeta,betaname=coskew, betaname2=vixbeta3f, factorname1=mktsqr, factorname2=dvix, factornum=3,keepport=1, portname=cosk3fportd,START=1jan1986,END=31dec2022);


data holdbeta(where=(paraname not in ("Up beta" "Down beta")));
set storage.vixholdbetaday
storage.vix3fholdbetaday
storage.cosk3fholdbetaday;
drop _name_;
run;

proc export data=holdbeta outfile="&workpath/tables/update2024/TABLE2_PANEL_A.xlsx" dbms=xlsx replace; run;


%vixportsubperiod(vixportm1, vixportd, vixportbyvix);
%vixportsubperiod(vix3fportm1, vix3fportd, vix3fportbyvix);
%vixportsubperiod(cosk3fportm1, cosk3fportd, cosk3fportbyvix);

data vixbyvixday;
merge storage.vixportbyvixd(keep=vixr ret rethdg stradret) 
storage.vix3fportbyvixd(keep=vixr ret rethdg  rename=(ret=v3ret rethdg=v3hdg)) 
storage.cosk3fportbyvixd(keep=vixr ret rethdg rename=(ret=c3ret rethdg=c3hdg));
run;

data vixbyvixm;
merge storage.vixportbyvixm(keep=vixr ret rethdg stradret vsret) 
storage.vix3fportbyvixm(keep=vixr ret rethdg  rename=(ret=v3ret rethdg=v3hdg)) 
storage.cosk3fportbyvixm(keep=vixr ret rethdg rename=(ret=c3ret rethdg=c3hdg));
run;

proc export data=vixbyvixday outfile="&workpath/tables/update2024/TABLE2_PANEL_B.xlsx" dbms=xlsx replace; run;
proc export data=vixbyvixm outfile="&workpath/tables/update2024/TABLE2_PANEL_C.xlsx" dbms=xlsx replace; run;


%postform_portbeta(Day,vixholdbetandq,keepport=1,portname=ndqvixportd,START=1jan1986,END=31dec2022, filters=exchcd=3 and filterprc>5);
%vixportsubperiod(ndvixportm1, ndqvixportd, ndqvixportbyvix);

data vixbyvixdayndq;
merge storage.ndqvixportbyvixd(keep=vixr ret rethdg) 
storage.ndqvixportbyvixm(keep=vixr ret rethdg  rename=(ret=mret rethdg=mhedge));
run;

proc export data=vixbyvixdayndq outfile="&workpath/tables/update2024/TABLE2_Nasdaq.xlsx" dbms=xlsx replace; run;


******************************* Post Ranking Performance (END)************************************;
**************************************************************************************************;


**************************************************************************************************;
*********************************** Intraday/Overnight Betas *************************************;

**************===========================TABLE 3================================******************;

%vixbetadnport(1993,2022);

proc export data=storage.vixoutdn outfile="&workpath/tables/update2024/TABLE3_PANEL_A.xlsx" dbms=xlsx replace; run;

proc export data=storage.dnbyvix outfile="&workpath/tables/update2024/TABLE3_PANEL_B.xlsx" dbms=xlsx replace; run;


********************************* Intraday/Overnight Betas (END) *********************************;
**************************************************************************************************;


**************************************************************************************************;
************************************* Asymmetric VIX betas ***************************************;

**************===========================TABLE 4================================******************;
%asymvixbetas(1986, 2022);

proc export data=storage.asymport outfile="&workpath/tables/update2024/TABLE4_PANEL_A.xlsx" dbms=xlsx replace; run;

proc export data=storage.asymbyvix outfile="&workpath/tables/update2024/TABLE4_PANEL_B.xlsx" dbms=xlsx replace; run;


********************************** Asymmetric VIX betas (END) ************************************;
**************************************************************************************************;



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

%test_hypothesis_timeseries(storage.vixportm1, windown=12, nw=18, scalebyvar=1);
proc export data=storage.roll12 outfile="&workpath/tables/update2024/TABLE6_PANEL_B.xlsx" dbms=xlsx replace; run;
%test_hypothesis_timeseries(storage.vixportm1, windown=12, nw=18, scalebyvar=0);
proc export data=storage.roll12 outfile="&workpath/tables/update2024/TABLE6_PANEL_A.xlsx" dbms=xlsx replace; run;
proc export data=alphabysign outfile="&workpath/tables/update2024/TABLE6_PANEL_C.xlsx" dbms=xlsx replace; run;

**************=========================APPENDIX TABLE 3A=========================******************;
%test_hypothesis_timeseries(storage.vixportm1, windown=24, nw=36, scalebyvar=1);
proc export data=storage.roll24 outfile="&workpath/tables/update2024/TABLEA3_PANEL_A.xlsx" dbms=xlsx replace; run;
%test_hypothesis_timeseries(storage.vixportm1, windown=24, nw=36, scalebyvar=0);
proc export data=storage.roll24 outfile="&workpath/tables/update2024/TABLEA3_PANEL_A.xlsx" dbms=xlsx replace; run;
proc export data=storage.roll12no08 outfile="&workpath/tables/update2024/TABLEA3_PANEL_B.xlsx" dbms=xlsx replace; run;
proc export data=storage.roll24no08 outfile="&workpath/tables/update2024/TABLEA3_PANEL_B.xlsx" dbms=xlsx replace; run;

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

%irrationalitytables;

data doublesorts1;
set storage.dsvixportbeta
storage.dsvixportat
storage.dsvixportage
storage.dsvixportbm
storage.dsvixportrd
storage.dsvixportto
storage.dsvixportni;
run;

proc export data=doublesorts1 outfile="&workpath/tables/update2024/DoubleSorts_NoControl.xlsx" dbms=xlsx replace; run;

data doublesorts2;
set storage.dsvixportoptres
storage.dsvixportnires
storage.dsvixportnetitores
storage.dsvixporttores;
run;

proc export data=doublesorts2 outfile="&workpath/tables/update2024/DoubleSorts_Control.xlsx" dbms=xlsx replace; run;






****************************************************************************************************;
************************************* Irrationality Measures ***************************************;





*********************************** Irrationality Measures (END) ************************************;
****************************************************************************************************;




*******\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\ END OF FILE ////////////////////////////////////////******;