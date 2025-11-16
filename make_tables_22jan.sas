libname storage '/scratch/ou/wangtong';
%global workpath;
%let workpath=/home/ou/wangt657/Underreaction to volatility;
%let beginyear=1986;
%let endyear=2020;

*%include "&workpath/macros/vixbeta.sas";
*%include "&workpath/macros/vixbetadn.sas";
*%include "&workpath/macros/vixbetadncrsp.sas";
%include "&workpath/macros/stockreturns.sas";
%include "&workpath/macros/portrettable.sas";
%include "&workpath/macros/portreturn.sas";
%include "&workpath/macros/portchar.sas";
%include "&workpath/macros/postform_portbeta.sas";
%include "&workpath/macros/vixportsubperiod.sas";
%include "&workpath/macros/forecastrv.sas";
%include "&workpath/macros/getspxdata.sas";
%include "&workpath/macros/expfridays.sas";
%include "&workpath/macros/spxstraddlereturn.sas";
%include "&workpath/macros/asymvixbetas.sas";
%include "&workpath/macros/regression.sas";
%include "&workpath/macros/tspredict.sas";
%include "&workpath/macros/order_imbalance.sas";
%include "&workpath/macros/portfolio_indepsorts.sas";
*%include "&workpath/macros/vixfactor.sas";
*%include "&workpath/macros/get_cols.sas";
%include "&workpath/macros/test_disagreement.sas";
%include "&workpath/macros/quotereturns.sas";
%include "&workpath/macros/vixbetadnasymport.sas";
%include "&workpath/macros/vixbetadnasymport_simplify.sas";
%include "&workpath/macros/tobeta.sas";
%include "&workpath/macros/rollingwindow_ts.sas";
%include "&workpath/macros/dvixmonthly.sas";
%include "&workpath/macros/alternative_portfolios.sas";
*%include "&workpath/macros/dimsonbeta.sas";
%include "&workpath/macros/crs_regressions.sas";
%include "&workpath/macros/crsreg.sas";
%include "&workpath/macros/winsor.sas";
%include "&workpath/macros/crs control variables.sas";

%include "&workpath/macros/readdata.sas";
%readdata;

*%stockreturns(0, 1, &beginyear, &endyear);
%getspx(1996,2020);
%spxstraddlereturn;
*%tobeta;
%dvixmonthly;
*%dimsonbeta;
%crscontrols;

%portrettable(vixbeta, vixbeta, storage.vixout, ng=5, keepportret=1, portretname=vixportm, 
begindate='1Jan1986'd,enddate='31Dec2020'd, datafilter=filterprc>5 and exchcd^=3,  
betalist=vixbeta  mktbeta ,longterm=6, charnw=1);

%portrettable(vixbeta3f, vixbeta, storage.coskout1, ng=5, keepportret=1, portretname=vix3fportm, 
begindate='1Jan1986'd,enddate='31Dec2020'd, datafilter=filterprc>5 and exchcd^=3,  
betalist=vixbeta3f coskew mktbeta3f ,longterm=6, charnw=1);

%portrettable(coskew, vixbeta, storage.coskout2, ng=5, keepportret=1, portretname=cosk3fportm, 
begindate='1Jan1986'd,enddate='31Dec2020'd, datafilter=filterprc>5 and exchcd^=3,  
betalist=vixbeta3f coskew mktbeta3f ,longterm=6, charnw=1);

%portrettable(vixbeta3fsc, vixbeta, storage.coskout3, ng=5, keepportret=0, portretname=vixportm, 
begindate='1Jan1986'd,enddate='31Dec2020'd, datafilter=filterprc>5 and exchcd^=3,  
betalist=vixbeta3fsc coskewsc mktbeta3fsc ,longterm=6, charnw=1);

%portrettable(coskewsc, vixbeta, storage.coskout4, ng=5, keepportret=0, portretname=vixportm, 
begindate='1Jan1986'd,enddate='31Dec2020'd, datafilter=filterprc>5 and exchcd^=3,  
betalist=vixbeta3fsc coskewsc mktbeta3fsc ,longterm=6, charnw=1);

data vixout;
set storage.vixout
storage.coskout1
storage.coskout2
storage.coskout3
storage.coskout4;
run;


proc export data=vixout outfile="&workpath/tables/TABLE1A_new.xlsx" dbms=xlsx replace; run;

data vixoutbeta;
set storage.vixoutbeta
storage.coskout1beta
storage.coskout2beta;
drop _name_;
run;

proc export data=vixoutbeta outfile="&workpath/tables/TABLE1B_new.xlsx" dbms=xlsx replace; run;


%portrettable(vixbeta, vixbeta, storage.vixouthalf1, ng=5, keepportret=0, portretname=vixportm, 
begindate='1Jan1986'd,enddate='31Dec2000'd, datafilter=filterprc>5 and exchcd^=3,  
betalist=vixbeta  mktbeta ,longterm=6, charnw=1);

%portrettable(vixbeta3f, vixbeta, storage.coskout1half1, ng=5, keepportret=0, portretname=vix3fportm, 
begindate='1Jan1986'd,enddate='31Dec2000'd, datafilter=filterprc>5 and exchcd^=3,  
betalist=vixbeta3f coskew mktbeta3f ,longterm=6, charnw=1);

%portrettable(coskew, vixbeta, storage.coskout2half1, ng=5, keepportret=0, portretname=cosk3fportm, 
begindate='1Jan1986'd,enddate='31Dec2000'd, datafilter=filterprc>5 and exchcd^=3,  
betalist=vixbeta3f coskew mktbeta3f ,longterm=6, charnw=1);


%portrettable(vixbeta, vixbeta, storage.vixouthalf2, ng=5, keepportret=0, portretname=vixportm, 
begindate='1Jan2001'd,enddate='31Dec2020'd, datafilter=filterprc>5 and exchcd^=3,  
betalist=vixbeta  mktbeta ,longterm=6, charnw=1);

%portrettable(vixbeta3f, vixbeta, storage.coskout1half2, ng=5, keepportret=0, portretname=vix3fportm, 
begindate='1Jan2001'd,enddate='31Dec2020'd, datafilter=filterprc>5 and exchcd^=3,  
betalist=vixbeta3f coskew mktbeta3f ,longterm=6, charnw=1);

%portrettable(coskew, vixbeta, storage.coskout2half2, ng=5, keepportret=0, portretname=cosk3fportm, 
begindate='1Jan2001'd,enddate='31Dec2020'd, datafilter=filterprc>5 and exchcd^=3,  
betalist=vixbeta3f coskew mktbeta3f ,longterm=6, charnw=1);

data vixout;
set storage.vixouthalf1
storage.vixouthalf2
storage.coskout1half1
storage.coskout1half2
storage.coskout2half1
storage.coskout2half2;
run;

proc export data=vixout outfile="&workpath/tables/TABLEO1A_new.xlsx" dbms=xlsx replace; run;


%portrettable(vixbeta, vixbeta, storage.vixout, ng=5,  
begindate='1Jan1986'd,enddate='31Dec2020'd, datafilter=filterprc>5 and exchcd^=3,  
betalist=vixbeta  mktbeta ,longterm=6, charnw=1,ff5f=1);

%portrettable(vixbeta3f, vixbeta, storage.coskout1, ng=5, 
begindate='1Jan1986'd,enddate='31Dec2020'd, datafilter=filterprc>5 and exchcd^=3,  
betalist=vixbeta3f coskew mktbeta3f ,longterm=6, charnw=1,ff5f=1);

%portrettable(coskew, vixbeta, storage.coskout2, ng=5, 
begindate='1Jan1986'd,enddate='31Dec2020'd, datafilter=filterprc>5 and exchcd^=3,  
betalist=vixbeta3f coskew mktbeta3f ,longterm=6, charnw=1,ff5f=1);

%portrettable(vixbeta3fsc, vixbeta, storage.coskout3, ng=5,  
begindate='1Jan1986'd,enddate='31Dec2020'd, datafilter=filterprc>5 and exchcd^=3,  
betalist=vixbeta3fsc coskewsc mktbeta3fsc ,longterm=6, charnw=1,ff5f=1);

%portrettable(coskewsc, vixbeta, storage.coskout4, ng=5, 
begindate='1Jan1986'd,enddate='31Dec2020'd, datafilter=filterprc>5 and exchcd^=3,  
betalist=vixbeta3fsc coskewsc mktbeta3fsc ,longterm=6, charnw=1,ff5f=1);

data vixout;
set storage.vixout
storage.coskout1
storage.coskout2
storage.coskout3
storage.coskout4;
run;


proc export data=vixout outfile="&workpath/tables/TABLEO1B_new.xlsx" dbms=xlsx replace; run;



***************** Post Ranking Performance *************************************;

%postform_portbeta(Day,vixholdbeta,keepport=1,portname=vixportd,START=1jan1986,END=31dec2020);
%postform_portbeta(Day,vix3fholdbeta,betaname=vixbeta3f, betaname2=coskew, factornum=3,keepport=1, portname=vix3fportd,START=1jan1986,END=31dec2020);
%postform_portbeta(Day,cosk3fholdbeta,betaname=coskew, betaname2=vixbeta3f, factorname1=mktsqr, factorname2=dvix, factornum=3,keepport=1, portname=cosk3fportd,START=1jan1986,END=31dec2020);


data holdbeta(where=(paraname not in ("Up beta" "Down beta")));
set storage.vixholdbetaday
storage.vix3fholdbetaday
storage.cosk3fholdbetaday;
drop _name_;
run;

proc export data=holdbeta outfile="&workpath/tables/TABLE2A_new.xlsx" dbms=xlsx replace; run;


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

proc export data=vixbyvixday outfile="&workpath/tables/TABLE2B_new.xlsx" dbms=xlsx replace; run;
proc export data=vixbyvixm outfile="&workpath/tables/TABLE2C_new.xlsx" dbms=xlsx replace; run;


********************* Asymmetric VIX Beta**********************;

%asymvixbetas(1986,2020,version=2);

data asymvixout;
merge storage.vixposout(keep=port5_1 tstat rename=(port5_1=posvix tstat=post)) 
storage.vixsignout(keep=port5_1 tstat rename=(port5_1=signvix tstat=signt)) 
storage.vixnegout(keep=port5_1 tstat rename=(port5_1=negvix tstat=negt));
run;

proc export data=asymvixout outfile="&workpath/tables/TABLE3A_new.xlsx" dbms=xlsx replace; run;

data vixbyvixday;
merge storage.posvixportbyvixd(keep=vixr ret rethdg ) 
storage.signvixportbyvixd(keep=vixr ret rethdg  rename=(ret=sret rethdg=shdg))
storage.negvixportbyvixd(keep=vixr ret rethdg  rename=(ret=nret rethdg=nhdg));
run;

data vixbyvixm;
merge storage.posvixportbyvixm(keep=vixr ret rethdg rename=(ret=retm rethdg=rethdgm)) 
storage.signvixportbyvixm(keep=vixr ret rethdg rename=(ret=sretm rethdg=srethdgm)) 
storage.negvixportbyvixm(keep=vixr ret rethdg  rename=(ret=nretm rethdg=nrethdgm));
run;

data vixbyvix;
merge vixbyvixday vixbyvixm;
run;

proc export data=vixbyvix outfile="&workpath/tables/TABLE3B_new.xlsx" dbms=xlsx replace; run;

%vixbetadnasymport_v2(1993,2020);

data daynight;
merge storage.vixoutdnasym(where=(sortname="dvixday") keep=port5_1 tstat sortname rename=(port5_1=vixday tstat=dayt)) 
storage.vixoutdnasym(where=(sortname="dvixnight") keep=port5_1 tstat sortname rename=(port5_1=vixnight tstat=nightt))
storage.vixoutdnasym(where=(sortname="dvixday2") keep=port5_1 tstat sortname rename=(port5_1=vixday2 tstat=day2t)) 
storage.vixoutdnasym(where=(sortname="dvixnight2") keep=port5_1 tstat sortname rename=(port5_1=vixnight2 tstat=night2t));
run;
/*
data asymnight;
merge storage.vixoutdnasym(where=(sortname="dvixposnight") keep=port5_1 tstat sortname rename=(port5_1=posvix tstat=post)) 
storage.vixoutdnasym(where=(sortname="dvixsignnight") keep=port5_1 tstat sortname rename=(port5_1=signvix tstat=signt))
storage.vixoutdnasym(where=(sortname="dvixnegnight") keep=port5_1 tstat sortname rename=(port5_1=negvix tstat=negt))
storage.vixoutdnasym(where=(sortname="dvixnightp") keep=port5_1 tstat sortname rename=(port5_1=posvix2 tstat=post2))
storage.vixoutdnasym(where=(sortname="dvixnights") keep=port5_1 tstat sortname rename=(port5_1=signvix2 tstat=signt2))
storage.vixoutdnasym(where=(sortname="dvixnightn") keep=port5_1 tstat sortname rename=(port5_1=negvix2 tstat=negt2));
run;

data asymall;
set asymday asymnight;
run;
*/
proc export data=daynight outfile="&workpath/tables/TABLE3C_new.xlsx" dbms=xlsx replace; run;


%portrettable(dvixnegday, vixbetadncrsp, vixdn1, ng=5, doublesort=1, dsvar=dvixposday,
begindate="1Jan1993"d,enddate="31Dec2020"d, datafilter=filterprc>5 and exchcd^=3 and dvixnegday^=. and ndn>=5,  
betalist=dvixnegday,longterm=6);

%portrettable(dvixnegday, vixbetadncrsp, vixdn2, ng=5, doublesort=1, dsvar=dvixsignday,
begindate="1Jan1993"d,enddate="31Dec2020"d, datafilter=filterprc>5 and exchcd^=3 and dvixnegday^=. and ndn>=5,  
betalist=dvixnegday,longterm=6);

data vixdn;
set vixdn1(firstobs=5) vixdn2(firstobs=5);
run;

proc export data=vixdn outfile="&workpath/tables/TABLE3D_new.xlsx" dbms=xlsx replace; run;


%crs_regressions_v2;

proc export data=storage.asymcrstable_a outfile="&workpath/tables/TABLE3E_new.xlsx" dbms=xlsx replace; run;
proc export data=storage.asymcrstable_b outfile="&workpath/tables/TABLE3F_new.xlsx" dbms=xlsx replace; run;


%vixbetadnasymport(1993,2000);

data asymday;
merge storage.vixoutdnasym(where=(sortname="dvixposday") keep=port5_1 tstat sortname rename=(port5_1=posvix tstat=post)) 
storage.vixoutdnasym(where=(sortname="dvixsignday") keep=port5_1 tstat sortname rename=(port5_1=signvix tstat=signt))
storage.vixoutdnasym(where=(sortname="dvixnegday") keep=port5_1 tstat sortname rename=(port5_1=negvix tstat=negt));
run;

data asymnight;
merge storage.vixoutdnasym(where=(sortname="dvixposnight") keep=port5_1 tstat sortname rename=(port5_1=posvix tstat=post)) 
storage.vixoutdnasym(where=(sortname="dvixsignnight") keep=port5_1 tstat sortname rename=(port5_1=signvix tstat=signt))
storage.vixoutdnasym(where=(sortname="dvixnegnight") keep=port5_1 tstat sortname rename=(port5_1=negvix tstat=negt));
run;

data asymallearly;
set asymday asymnight;
run;


%vixbetadnasymport(2001,2020);

data asymday;
merge storage.vixoutdnasym(where=(sortname="dvixposday") keep=port5_1 tstat sortname rename=(port5_1=posvix tstat=post)) 
storage.vixoutdnasym(where=(sortname="dvixsignday") keep=port5_1 tstat sortname rename=(port5_1=signvix tstat=signt))
storage.vixoutdnasym(where=(sortname="dvixnegday") keep=port5_1 tstat sortname rename=(port5_1=negvix tstat=negt));
run;

data asymnight;
merge storage.vixoutdnasym(where=(sortname="dvixposnight") keep=port5_1 tstat sortname rename=(port5_1=posvix tstat=post)) 
storage.vixoutdnasym(where=(sortname="dvixsignnight") keep=port5_1 tstat sortname rename=(port5_1=signvix tstat=signt))
storage.vixoutdnasym(where=(sortname="dvixnegnight") keep=port5_1 tstat sortname rename=(port5_1=negvix tstat=negt));
run;

data asymalllate;
set asymday asymnight;
run;

data asymrob; set asymallearly asymalllate; run;
proc export data=asymrob outfile="&workpath/tables/TABLEO3A_new.xlsx" dbms=xlsx replace; run;


%vixbetadnasymport(1993,2020,ff5f=1);

data asymday;
merge storage.vixoutdnasym(where=(sortname="dvixposday") keep=port5_1 tstat sortname rename=(port5_1=posvix tstat=post)) 
storage.vixoutdnasym(where=(sortname="dvixsignday") keep=port5_1 tstat sortname rename=(port5_1=signvix tstat=signt))
storage.vixoutdnasym(where=(sortname="dvixnegday") keep=port5_1 tstat sortname rename=(port5_1=negvix tstat=negt));
run;

data asymnight;
merge storage.vixoutdnasym(where=(sortname="dvixposnight") keep=port5_1 tstat sortname rename=(port5_1=posvix tstat=post)) 
storage.vixoutdnasym(where=(sortname="dvixsignnight") keep=port5_1 tstat sortname rename=(port5_1=signvix tstat=signt))
storage.vixoutdnasym(where=(sortname="dvixnegnight") keep=port5_1 tstat sortname rename=(port5_1=negvix tstat=negt));
run;

data asymall;
set asymday asymnight;
run;

proc export data=asymall outfile="&workpath/tables/TABLEO3B_new.xlsx" dbms=xlsx replace; run;

%portrettable(dvixday2, vixbetadncrsp, vixdn1, ng=5, keepportret=0, portretname=dayvixport, 
begindate="1Jan1993"d,enddate="31Dec2020"d, datafilter=filterprc>5 and exchcd^=3 and dvixday2^=.,  
betalist=dvixday2,longterm=6);
%portrettable(dvixnight2, vixbetadncrsp, vixdn2, ng=5, keepportret=0, portretname=dayvixport, 
begindate="1Jan1993"d,enddate="31Dec2020"d, datafilter=filterprc>5 and exchcd^=3 and dvixnight2^=.,  
betalist=dvixnight2,longterm=6);
%portrettable(dvixnight3, vixbetadncrsp, vixdn3, ng=5, keepportret=0, portretname=dayvixport, 
begindate="1Jan1993"d,enddate="31Dec2020"d, datafilter=filterprc>5 and exchcd^=3 and dvixnight3^=.,  
betalist=dvixnight2,longterm=6);

data vixdn; set vixdn1 vixdn2; run;

proc export data=vixdn outfile="&workpath/tables/TABLEO3C_new.xlsx" dbms=xlsx replace; run;


*********************** Disagreement *********************************;

%portrettable(dvix3f, drvbeta, drvout1, ng=5, 
begindate='1Jan1986'd,enddate='31Dec2020'd, datafilter=filterprc>5 and exchcd^=3 and dvix3f^=.,  
betalist=dvix3f,longterm=6, charnw=1);

%portrettable(drvhat3f, drvbeta, drvout2, ng=5, 
begindate='1Jan1986'd,enddate='31Dec2020'd, datafilter=filterprc>5 and exchcd^=3 and drvhat3f^=.,  
betalist=drvhat3f,longterm=6, charnw=1);

data drvout;
set drvout1 drvout2; run;

proc export data=drvout outfile="&workpath/tables/TABLE4alpha_new.xlsx" dbms=xlsx replace; run;


%disagreement_data;

%disagreement_port(sortvar=dvix3f);
proc export data=storage.disgdsyear outfile="&workpath/tables/TABLE4A_new.xlsx" dbms=xlsx replace; run;
proc export data=storage.disgdsyearrob outfile="&workpath/tables/TABLEO4A_new.xlsx" dbms=xlsx replace; run;


%tohypothesis(sortvar=dvix3f);
proc export data=storage.tohyp outfile="&workpath/tables/TABLE4B_new.xlsx" dbms=xlsx replace; run;
proc export data=storage.tohyprob outfile="&workpath/tables/TABLEO4B_new.xlsx" dbms=xlsx replace; run;


************************ Time Series*********************************;

%forecastrv;

%rollingwindow_ts(storage.vixportm1, windown=24, nw=36);
proc export data=storage.roll24 outfile="&workpath/tables/TABLE5A_new.xlsx" dbms=xlsx replace; run;
proc export data=allcorr outfile="&workpath/tables/TABLE5B_new.xlsx" dbms=xlsx replace; run;
proc export data=roll_corr outfile="&workpath/tables/TABLE5C_new.xlsx" dbms=xlsx replace; run;
proc export data=storage.roll24no08 outfile="&workpath/tables/TABLE5D_new.xlsx" dbms=xlsx replace; run;


%rollingwindow_ts(storage.vixportm1, windown=36, nw=54);
proc export data=storage.roll36 outfile="&workpath/tables/TABLEO5A_new.xlsx" dbms=xlsx replace; run;
proc export data=roll_corr outfile="&workpath/tables/TABLEO5B_new.xlsx" dbms=xlsx replace; run;

%rollingwindow_ts(storage.vixportm1, windown=12, nw=18);

proc export data=storage.roll12 outfile="&workpath/tables/TABLEO5C_new.xlsx" dbms=xlsx replace; run;
proc export data=roll_corr outfile="&workpath/tables/TABLEO5D_new.xlsx" dbms=xlsx replace; run;




************************ Alternative Vol-Hedging Portfolios ****************************;

%dataforalterport;

%alterportret;

data vixout; set 
storage.vix12out
storage.vix36out
storage.rv1out
storage.rv12out
storage.rv36out
storage.skewout
storage.maxout;
run;

proc export data=vixout outfile="&workpath/tables/TABLE6A_new.xlsx" dbms=xlsx replace; run;

%alterportsub;

proc export data=vixbyvixday outfile="&workpath/tables/TABLE6B_new.xlsx" dbms=xlsx replace; run;
proc export data=vixbyvixm outfile="&workpath/tables/TABLE6C_new.xlsx" dbms=xlsx replace; run;




