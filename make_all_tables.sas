       libname storage '/scratch/ou/wangtong';
       libname mydata '/home/ou/wangt657/data';

       %global workpath g_beginyear g_endyear;
       %let workpath=/home/ou/wangt657/Underreaction to volatility;
          
       %let g_beginyear=1986;
       %let g_endyear=2022;
         
       %include "&workpath/macros/readdata.sas";
       %include "&workpath/macros/vixfactor.sas";
       %include "&workpath/macros/vixbeta.sas";
       %include "&workpath/macros/garch_beta.sas";
       %include "&workpath/macros/vixbeta_daily1y.sas";
       %include "&workpath/macros/vixbeta_monthlyall.sas";
      
       %include "&workpath/macros/stockreturns.sas";
       
       %include "&workpath/macros/getspxdata.sas";
       %include "&workpath/macros/expfridays.sas";
       %include "&workpath/macros/spxstraddlereturn.sas";
       
       %include "&workpath/macros/dvixmonthly.sas";
       %include "&workpath/macros/forecastrv.sas";
       %include "&workpath/macros/winsor.sas";
       %include "&workpath/macros/fundamentals_annual.sas";
       %include "&workpath/macros/ivol.sas";
       %include "&workpath/macros/crs control variables.sas";
      
       %include "&workpath/macros/welchbeta.sas";
       %include "&workpath/macros/skewness.sas";
       %include "&workpath/macros/predictskewness.sas";
       %include "&workpath/macros/get_cols.sas";     
       
       %include "&workpath/macros/addvarstovixbeta.sas";
       %include "&workpath/macros/welchivol.sas";
       
       %include "&workpath/macros/generatepatents.sas";
       %include '/home/ou/wangt657/mymacros/suefinal.sas';
       %include "&workpath/macros/oibregressions.sas";
       %include "&workpath/macros/event_windows.sas";
       %include "&workpath/macros/crsreg.sas";
       *upload:  impact1 polygon_stats spxprc all 4 files in patent/upload folder;       
       
       %welchbeta(startyear=2022, endyear=2022);
       %readdata;
       %vixfactor(&g_beginyear, &g_endyear);   
       %vixbeta(&g_beginyear, &g_endyear);    
       %stockreturns(0, 1, &g_beginyear, &g_endyear);       
       %fundamentals_annual(1984);
       %spxstraddlereturn;
       %dvixmonthly;
       %forecastrv;
       %suefinal;       
       %vixbetanoevent;
       %taqoibbetas;     
       %generatepatents;       
       %welchivol(1985,&g_endyear);
       %ivol(1985);
       %skewness(1976, &g_endyear);
       %predictskewness(&g_endyear);
       %crscontrols(1985);
       
       
       
       
%include "&workpath/macros/portrettable.sas";
%include "&workpath/macros/portreturn.sas";
%include "&workpath/macros/portchar.sas";
%include "&workpath/macros/postform_portbeta_v2.sas";
%include "&workpath/macros/vixportsubperiod_v2.sas";

%include "&workpath/macros/asymvixbetas.sas";

%include "&workpath/macros/portfolio_indepsorts.sas";

%include "&workpath/macros/alternative_portfolios.sas";
%include "&workpath/macros/crs_regressions.sas";
%include "&workpath/macros/crsreg.sas";
%include "&workpath/macros/winsor.sas";

%include "&workpath/macros/fvix.sas";

%include "&workpath/macros/asymmetricvixbeta_ts.sas";

%include "/home/ou/wangt657/mymacros/regression.sas";
%include "&workpath/macros/realoption_sentiment_subsamples.sas";


  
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

proc export data=vixout outfile="&workpath/tables/update2024/Septemper/TABLE1_PANEL_A.xlsx" dbms=xlsx replace; run;

data vixoutbeta;
set storage.vixoutbeta
storage.coskout1beta
storage.coskout2beta;
drop _name_;
run;

proc export data=vixoutbeta outfile="&workpath/tables/update2024/Septemper/TABLE1_PANEL_B.xlsx" dbms=xlsx replace; run;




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

proc export data=vixout outfile="&workpath/tables/update2024/Septemper/TABLE1A_PANEL_A.xlsx" dbms=xlsx replace; run;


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

proc export data=vixout outfile="&workpath/tables/update2024/Septemper/TABLE1A_PANEL_B.xlsx" dbms=xlsx replace; run;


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

proc export data=vixout outfile="&workpath/tables/update2024/Septemper/TABLE1A_PANEL_C.xlsx" dbms=xlsx replace; run;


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

proc export data=holdbeta outfile="&workpath/tables/update2024/Septemper/TABLE2_PANEL_A.xlsx" dbms=xlsx replace; run;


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


proc export data=vixbyvixday outfile="&workpath/tables/update2024/Septemper/TABLE2_PANEL_B.xlsx" dbms=xlsx replace; run;
proc export data=vixbyvixm outfile="&workpath/tables/update2024/Septemper/TABLE2_PANEL_C.xlsx" dbms=xlsx replace; run;

proc export data=vixbyvixdaysub outfile="&workpath/tables/update2024/Septemper/TABLE2_PANEL_D1.xlsx" dbms=xlsx replace; run;
proc export data=vixbyvixmsub outfile="&workpath/tables/update2024/Septemper/TABLE2_PANEL_D2.xlsx" dbms=xlsx replace; run;


******************************* Post Ranking Performance (END)************************************;
**************************************************************************************************;


**************************************************************************************************;
***************************************** FVIX ***************************************************;

%fvix;

proc export data= storage.fvixrep outfile="&workpath/tables/update2024/Septemper/TABLE2_PANEL_E.xlsx" dbms=xlsx replace; run;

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

proc export data=storage.asymport outfile="&workpath/tables/update2024/Septemper/TABLE4_PANEL_A.xlsx" dbms=xlsx replace; run;

proc export data=storage.asymbyvix outfile="&workpath/tables/update2024/Septemper/TABLE4_PANEL_B.xlsx" dbms=xlsx replace; run;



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

proc export data=storage.pred1m outfile="&workpath/tables/update2024/Septemper/TABLE5_PANEL_A.xlsx" dbms=xlsx replace; run;

%asymmetricvixbeta_ts(dvix, ret, vixbetapos, vixbetaneg, suffix=pos, istart=1, dsind=1, filters=filterprc>5 and meone>me_p20);

proc export data=pred1mlongpos(drop=ind _name_ coef6) outfile="&workpath/tables/update2024/Septemper/TABLE5_PANEL_B.xlsx" 
dbms=xlsx replace; run;


%asymmetricvixbeta_ts(surprise, ret, vixbetapos, vixbetaneg, suffix=lm, istart=1, dsind=1, filters=filterprc>5 and meone>me_p20 );

%asymmetricvixbeta_ts(dervol, ret, vixbetapos, vixbetaneg, suffix=posderv, istart=6, dsind=1, filters=filterprc>5 and meone>me_p20, jointreg=1 );

%asymmetricvixbeta_ts(dervol, mktadjret, vixbetapos, vixbetaneg, suffix=posdervadj, istart=6, dsind=1, filters=filterprc>5 and meone>me_p20, jointreg=1 );

%asymmetricvixbeta_ts(surprise, mktadjret, vixbetapos, vixbetaneg, suffix=lmadj, istart=6, dsind=1, filters=filterprc>5 and meone>me_p20 );

%asymmetricvixbeta_ts(dvix, mktadjret, vixbetapos, vixbetaneg, testmarket=1, suffix=vixadj, istart=6, dsind=1, filters=filterprc>5 and meone>me_p20 );



proc export data=storage.mktpredsymlm outfile="&workpath/tables/update2024/Septemper/TABLE6_PANEL_A.xlsx" dbms=xlsx replace; run;

proc export data=storage.mktpredsym outfile="&workpath/tables/update2024/Septemper/TABLE6_PANEL_A1.xlsx" dbms=xlsx replace; run;

proc export data=storage.mktpredasym outfile="&workpath/tables/update2024/Septemper/TABLE6_PANEL_A2.xlsx" dbms=xlsx replace; run;



data pred1mlongall;
merge pred1mlonglm(drop=ind _name_) 
pred1mlongposderv(keep=coef rename=(coef=coefderv))
pred1mlonglmadj(keep=coef rename=(coef=coefadj)) 
pred1mlongposdervadj(keep=coef rename=(coef=coefdervadj))
pred1mlongvixadj(keep=coef rename=(coef=coefvixadj));
run; 


proc export data=pred1mlongall outfile="&workpath/tables/update2024/Septemper/TABLE6_PANEL_B.xlsx" dbms=xlsx replace; run;



data pred1mjointall;
merge pred1mjointposderv(drop=ind _name_) 
pred1mjointposdervadj(keep=coef rename=(coef=coefadj));
run; 


proc export data=pred1mjointall outfile="&workpath/tables/update2024/Septemper/TABLE6_PANEL_B2.xlsx" dbms=xlsx replace; run;



********************************** Asymmetric Time-Series Prediction (END)  ****************************;
********************************************************************************************************;

********************************************************************************************************;
*********************************** Exclude Events and Examine OIB *************************************;


%portrettable(vixbetapos, vixbetaasymnoevent, storage.vixposoutnoe, ng=5, keepportret=0, portretname=posvixportm,
begindate="1Jan1986"d,enddate="30Nov2022"d, datafilter=filterprc>5 and meone>me_p20,  
betalist=vixbeta,longterm=6, doublesort=1, dsvar=vixbetaneg, nds=5);


%portrettable(vixbetaneg, vixbetaasymnoevent, storage.vixnegoutnoe, ng=5, keepportret=0, portretname=posvixportm,
begindate="1Jan1986"d,enddate="30Nov2022"d, datafilter=filterprc>5 and meone>me_p20,  
betalist=vixbeta,longterm=6, doublesort=1, dsvar=vixbetapos, nds=5);


%portrettable(posoibbeta1, vixbetawithoib, storage.oibvixoutposnoe, ng=5, keepportret=0, portretname=vixportm, 
begindate='1Jan1993'd,enddate='31Dec2021'd, datafilter=filterprc>5 and meone>me_p20 and n=0,  
betalist=posoibbeta1  negoibbeta1 ,longterm=6, charnw=1, doublesort=1, dsvar=negoibbeta1, nds=5);


%portrettable(negoibbeta1, vixbetawithoib, storage.oibvixoutnegnoe, ng=5, keepportret=0, portretname=vixportm, 
begindate='1Jan1993'd,enddate='31Dec2021'd, datafilter=filterprc>5 and meone>me_p20 and n=0,  
betalist=posoibbeta1  negoibbeta1 ,longterm=6, charnw=1, doublesort=1, dsvar=posoibbeta1, nds=5);


%portrettable(posoibbetaall, vixbetawithoib, storage.oibvixoutpos, ng=5, keepportret=0, portretname=vixportm, 
begindate='1Jan1993'd,enddate='31Dec2021'd, datafilter=filterprc>5 and meone>me_p20 and n=0,  
betalist=posoibbetaall negoibbetaall,longterm=6, charnw=1, doublesort=1, dsvar=negoibbetaall, nds=5);


%portrettable(negoibbetaall, vixbetawithoib, storage.oibvixoutneg, ng=5, keepportret=0, portretname=vixportm, 
begindate='1Jan1993'd,enddate='31Dec2021'd, datafilter=filterprc>5 and meone>me_p20 and n=0,  
betalist=posoibbetaall negoibbetaall,longterm=6, charnw=1, doublesort=1, dsvar=posoibbetaall, nds=5);


data vixouttrade;
set storage.vixposoutnoe
storage.vixnegoutnoe
storage.oibvixoutpos
storage.oibvixoutneg
storage.oibvixoutposnoe
storage.oibvixoutnegnoe
;
run;


proc export data=vixouttrade outfile="&workpath/tables/update2024/Septemper/TABLE7_PANEL_A.xlsx" dbms=xlsx replace; run;

*********************************** Exclude Events and Examine OIB (END) *************************************;
**************************************************************************************************************;

**************************************************************************************************************;
*********************************** Patent and RD subsamples *************************************************;

%realoptionports;

proc export data=storage.patcitports outfile="&workpath/tables/update2024/Septemper/TABLE8_PANEL_A.xlsx" dbms=xlsx replace; run;
proc export data=storage.rdports outfile="&workpath/tables/update2024/Septemper/TABLE8_PANEL_B.xlsx" dbms=xlsx replace; run;

data prevar; set storage.patcitportsps storage.rdportsps; run;
proc export data=prevar outfile="&workpath/tables/update2024/Septemper/TABLE8_PANEL_C.xlsx" dbms=xlsx replace; run;

proc export data=storage.patcitportsnob outfile="&workpath/tables/update2024/Septemper/TABLE8_PANEL_D.xlsx" dbms=xlsx replace; run;
proc export data=storage.rdportsnob outfile="&workpath/tables/update2024/Septemper/TABLE8_PANEL_F.xlsx" dbms=xlsx replace; run;

*********************************** Patent and RD subsamples (END) *******************************************;
**************************************************************************************************************;

