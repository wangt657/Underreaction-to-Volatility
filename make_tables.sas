libname storage '/scratch/ou/wangtong';
%global workpath;
%let workpath=/home/ou/wangt657/Underreaction to volatility;
%let beginyear=1986;
%let endyear=2019;

%include "&workpath/macros/vixbeta.sas";
%include "&workpath/macros/vixbetadn.sas";
%include "&workpath/macros/vixbetadncrsp.sas";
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
%include "&workpath/macros/vixfactor.sas";
%include "&workpath/macros/get_cols.sas";
%include "&workpath/macros/test_disagreement.sas";
%include "&workpath/macros/quotereturns.sas";


%vixfactor(&beginyear, &endyear);
%vixbeta(&beginyear, &endyear);
*%vixbetadn(beginyear=1993,endyear=2019);
%vixbetadncrsp(beginyear=1993,endyear=2019);
%stockreturns(1, 1, &beginyear, &endyear);
%getspx(1996,2020);
%spxstraddlereturn;
%quotereturns;

%portrettable(vixbeta, vixbeta, storage.vixout, ng=5, keepportret=1, portretname=vixportm, 
begindate='1Jan1986'd,enddate='31Dec2019'd, datafilter=filterprc>1 and exchcd^=3,  
betalist=vixbeta  mktbeta ,longterm=6);

%portrettable(vixbeta3f, vixbeta, storage.coskout1, ng=5, keepportret=1, portretname=vix3fportm, 
begindate='1Jan1986'd,enddate='31Dec2019'd, datafilter=filterprc>1 and exchcd^=3,  
betalist=vixbeta3f coskew mktbeta3f ,longterm=6);

%portrettable(coskew, vixbeta, storage.coskout2, ng=5, keepportret=1, portretname=cosk3fportm, 
begindate='1Jan1986'd,enddate='31Dec2019'd, datafilter=filterprc>1 and exchcd^=3,  
betalist=vixbeta3f coskew mktbeta3f ,longterm=6);

%portrettable(vixbeta3fsc, vixbeta, storage.coskout3, ng=5, keepportret=0, portretname=vixportm, 
begindate='1Jan1986'd,enddate='31Dec2019'd, datafilter=filterprc>1 and exchcd^=3,  
betalist=vixbeta3fsc coskewsc mktbeta3fsc ,longterm=6);

%portrettable(coskewsc, vixbeta, storage.coskout4, ng=5, keepportret=0, portretname=vixportm, 
begindate='1Jan1986'd,enddate='31Dec2019'd, datafilter=filterprc>1 and exchcd^=3,  
betalist=vixbeta3fsc coskewsc mktbeta3fsc ,longterm=6);

%portrettable(vixbeta, vixbeta, storage.vixout12, ng=5, keepportret=0, portretname=vixportm, 
begindate='1Jan1986'd,enddate='31Dec2019'd, datafilter=filterprc>1 and exchcd^=3,  
betalist=vixbeta  mktbeta ,longterm=12);

%portrettable(vixbeta3f, vixbeta, storage.coskout112, ng=5, keepportret=0, portretname=vix3fportm, 
begindate='1Jan1986'd,enddate='31Dec2019'd, datafilter=filterprc>1 and exchcd^=3,  
betalist=vixbeta3f coskew mktbeta3f ,longterm=12);

%portrettable(coskew, vixbeta, storage.coskout212, ng=5, keepportret=0, portretname=cosk3fportm, 
begindate='1Jan1986'd,enddate='31Dec2019'd, datafilter=filterprc>1 and exchcd^=3,  
betalist=vixbeta3f coskew mktbeta3f ,longterm=12);

%portrettable(vixbeta3fsc, vixbeta, storage.coskout312, ng=5, keepportret=0, portretname=vixportm, 
begindate='1Jan1986'd,enddate='31Dec2019'd, datafilter=filterprc>1 and exchcd^=3,  
betalist=vixbeta3fsc coskewsc mktbeta3fsc ,longterm=12);

%portrettable(coskewsc, vixbeta, storage.coskout412, ng=5, keepportret=0, portretname=vixportm, 
begindate='1Jan1986'd,enddate='31Dec2019'd, datafilter=filterprc>1 and exchcd^=3,  
betalist=vixbeta3fsc coskewsc mktbeta3fsc ,longterm=12);


data vixout;
set storage.vixout
storage.vixout12(obs=4 firstobs=3)
storage.coskout1
storage.coskout112(obs=4 firstobs=3)
storage.coskout2
storage.coskout212(obs=4 firstobs=3)
storage.coskout3
storage.coskout312(obs=4 firstobs=3)
storage.coskout4
storage.coskout412(obs=4 firstobs=3);
run;

proc export data=vixout outfile="&workpath/tables/TABLE1A.xlsx" dbms=xlsx replace; run;

data vixoutbeta;
set storage.vixoutbeta
storage.coskout1beta
storage.coskout2beta;
drop _name_;
run;

proc export data=vixoutbeta outfile="&workpath/tables/TABLE1B.xlsx" dbms=xlsx replace; run;

***************** Post Ranking Performance *************************************;
%postform_portbeta(Day,vixholdbeta,keepport=1,portname=vixportd);
%postform_portbeta(Day,vix3fholdbeta,betaname=vixbeta3f, betaname2=coskew, factornum=3,keepport=1, portname=vix3fportd);
%postform_portbeta(Day,cosk3fholdbeta,betaname=coskew, betaname2=vixbeta3f, factorname1=mktsqr, factorname2=dvix, factornum=3,keepport=1, portname=cosk3fportd);

data holdbeta(where=(paraname not in ("CAPM beta" "Up beta" "Down beta")));
set storage.vixholdbetaday
storage.vix3fholdbetaday
storage.cosk3fholdbetaday;
drop _name_;
run;

proc export data=holdbeta outfile="&workpath/tables/TABLE2A.xlsx" dbms=xlsx replace; run;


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

proc export data=vixbyvixday outfile="&workpath/tables/TABLE2B.xlsx" dbms=xlsx replace; run;
proc export data=vixbyvixm outfile="&workpath/tables/TABLE2C.xlsx" dbms=xlsx replace; run;

********************* Asymmetric VIX Beta**********************;

%asymvixbetas;

proc export data=storage.vixposout outfile="&workpath/tables/TABLE3A.xlsx" dbms=xlsx replace; run;
proc export data=storage.vixsignout outfile="&workpath/tables/TABLE3B.xlsx" dbms=xlsx replace; run;
proc export data=storage.vixnegout outfile="&workpath/tables/TABLE3C.xlsx" dbms=xlsx replace; run;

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

proc export data=vixbyvix outfile="&workpath/tables/TABLE3D.xlsx" dbms=xlsx replace; run;

%vixbetadnasymport;

proc export data=storage.vixoutdnasym outfile="&workpath/tables/TABLE3E.xlsx" dbms=xlsx replace; run;

*********************** Time Series **************************;

%forecastrv;

%tspredict(storage.vixportm1, optret=vsret);

proc export data=storage.mktreg outfile="&workpath/tables/TABLE4A.xlsx" dbms=xlsx replace; run;
proc export data=storage.vsreg outfile="&workpath/tables/TABLE4B.xlsx" dbms=xlsx replace; run;
proc export data=storage.mktregalt outfile="&workpath/tables/TABLE4C.xlsx" dbms=xlsx replace; run;
proc export data=storage.vsregalt outfile="&workpath/tables/TABLE4D.xlsx" dbms=xlsx replace; run;
proc export data=storage.Model1 outfile="&workpath/tables/TABLE4E.xlsx" dbms=xlsx replace; run;
proc export data=storage.Model3 outfile="&workpath/tables/TABLE4F.xlsx" dbms=xlsx replace; run;

proc export data=storage.Model4 outfile="&workpath/tables/TABLE4G.xlsx" dbms=xlsx replace; run;
proc export data=storage.Model5 outfile="&workpath/tables/TABLE4H.xlsx" dbms=xlsx replace; run;

/*
%tspredict(storage.vixportmds1);

proc export data=storage.Model1 outfile="&workpath/tables/TABLE4E.xlsx" dbms=xlsx replace; run;
proc export data=storage.Model2 outfile="&workpath/tables/TABLE4F.xlsx" dbms=xlsx replace; run;
*/

%tspredict(storage.vixportm1, optret=vsret, rvrange=1);
proc export data=storage.mktreg outfile="&workpath/tables/TABLE4I.xlsx" dbms=xlsx replace; run;
proc export data=storage.vsreg outfile="&workpath/tables/TABLE4J.xlsx" dbms=xlsx replace; run;
proc export data=storage.Model1 outfile="&workpath/tables/TABLE4K.xlsx" dbms=xlsx replace; run;
proc export data=storage.Model3 outfile="&workpath/tables/TABLE4L.xlsx" dbms=xlsx replace; run;

%tspredict(storage.vixportm1, optret=vsret, rvrange=0);
proc export data=storage.mktreg outfile="&workpath/tables/TABLE4M.xlsx" dbms=xlsx replace; run;
proc export data=storage.vsreg outfile="&workpath/tables/TABLE4N.xlsx" dbms=xlsx replace; run;
proc export data=storage.Model1 outfile="&workpath/tables/TABLE4O.xlsx" dbms=xlsx replace; run;
proc export data=storage.Model3 outfile="&workpath/tables/TABLE4P.xlsx" dbms=xlsx replace; run;

************************ Day Night **************************;

%portrettable(dvixday, vixbetadn, storage.vixday1out, ng=5, keepportret=1, portretname=dayvixport, 
doublesort=1, dsvar=mktbetasingle,
begindate='1Jan1993'd,enddate='31Dec2019'd, datafilter=filterprc>1 and exchcd^=3 and dvixday^=.,  
betalist=dvixday,longterm=6);

%portrettable(dvixday2, vixbetadn, storage.vixday2out, ng=5,
begindate='1Jan1993'd,enddate='31Dec2019'd, datafilter=filterprc>1 and exchcd^=3 and dvixday2^=.,  
betalist=dvixday2,longterm=6);

%portrettable(dvixnight, vixbetadn, storage.vixnight1out, ng=5, keepportret=1, portretname=nightvixport, 
doublesort=1, dsvar=mktbetasingle,
begindate='1Jan1993'd,enddate='31Dec2019'd, datafilter=filterprc>1 and exchcd^=3 and dvixnight^=.,  
betalist=dvixnight,longterm=6);

%portrettable(dvixnight2, vixbetadn, storage.vixnight2out, ng=5,
begindate='1Jan1993'd,enddate='31Dec2019'd, datafilter=filterprc>1 and exchcd^=3 and dvixnight2^=.,  
betalist=dvixnight2,longterm=6);

%portrettable(dvixday, vixbetadn, storage.vixday1out12, ng=5, keepportret=1, portretname=dayvixport, 
doublesort=0, dsvar=mktbetasingle,
begindate='1Jan1993'd,enddate='31Dec2019'd, datafilter=filterprc>1 and exchcd^=3 and dvixday^=.,  
betalist=dvixday,longterm=12);

%portrettable(dvixday2, vixbetadn, storage.vixday2out12, ng=5,
begindate='1Jan1993'd,enddate='31Dec2019'd, datafilter=filterprc>1 and exchcd^=3 and dvixday2^=.,  
betalist=dvixday2,longterm=12);

%portrettable(dvixnight, vixbetadn, storage.vixnight1out12, ng=5, keepportret=1, portretname=nightvixport, 
doublesort=0, dsvar=mktbetasingle,
begindate='1Jan1993'd,enddate='31Dec2019'd, datafilter=filterprc>1 and exchcd^=3 and dvixnight^=.,  
betalist=dvixnight,longterm=12);

%portrettable(dvixnight2, vixbetadn, storage.vixnight2out12, ng=5,
begindate='1Jan1993'd,enddate='31Dec2019'd, datafilter=filterprc>1 and exchcd^=3 and dvixnight2^=.,  
betalist=dvixnight2,longterm=12);

data vixout; set 
storage.vixday1out(obs=4)
storage.vixday1out12(obs=4 firstobs=3)
storage.vixday2out(obs=4)
storage.vixday2out12(obs=4 firstobs=3)
storage.vixnight1out(obs=4)
storage.vixnight1out12(obs=4 firstobs=3)
storage.vixnight2out(obs=4)
storage.vixnight2out12(obs=4 firstobs=3);
run;


proc export data=vixout outfile="&workpath/tables/TABLE5A.xlsx" dbms=xlsx replace; run;

%tspredict(storage.dayvixportds1);

proc export data=storage.Model1 outfile="&workpath/tables/TABLE5B.xlsx" dbms=xlsx replace; run;

%tspredict(storage.nightvixportds1);

proc export data=storage.Model1 outfile="&workpath/tables/TABLE5C.xlsx" dbms=xlsx replace; run;

%postform_portbeta(Day,holdbeta,betaname=dvixday, keepport=1, portname=dayvixportd, betadata=vixbetadn);
%postform_portbeta(Day,holdbeta,betaname=dvixnight, keepport=1, portname=nightvixportd, betadata=vixbetadn);

%vixportsubperiod(dayvixport1, dayvixportd, dayvixportbyvix, startyear=1995);
%vixportsubperiod(nightvixport1, nightvixportd, nightvixportbyvix, startyear=1995);

data vixbyvixday;
merge storage.dayvixportbyvixd(keep=vixr ret rethdg ) 
storage.nightvixportbyvixd(keep=vixr ret rethdg  rename=(ret=nret rethdg=nhdg)) ;
run;

data vixbyvixm;
merge storage.dayvixportbyvixm(keep=vixr ret rethdg ) 
storage.nightvixportbyvixm(keep=vixr ret rethdg  rename=(ret=nret rethdg=nhdg)) ;
run;

proc export data=vixbyvixday outfile="&workpath/tables/TABLE5D.xlsx" dbms=xlsx replace; run;
proc export data=vixbyvixm outfile="&workpath/tables/TABLE5E.xlsx" dbms=xlsx replace; run;


proc sql;
create table storage.vixbeta2
as select distinct  a.*, b.stovixbeta, b.tovixbeta, b.stomktbeta, b.tomktbeta
from storage.vixbeta a left join storage.oibreg b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;

%portrettable(vixbeta, vixbeta2, storage.tobetaout, ng=5,  
begindate='1Jan1993'd,enddate='31Dec2019'd, datafilter=filterprc>1 and exchcd^=3,  
betalist=tomktbeta tovixbeta stomktbeta stovixbeta,longterm=6);

proc export data=storage.tobetaoutbeta outfile="&workpath/tables/TABLE5F.xlsx" dbms=xlsx replace; run;

*********************** Disagreement *********************************;

%disagreement_port(beginyear=1986);
proc export data=storage.disgdsyear outfile="&workpath/tables/TABLE6A.xlsx" dbms=xlsx replace; run;
*proc export data=storage.disgdsbeta outfile="&workpath/tables/TABLE6B.xlsx" dbms=xlsx replace; run;

%disagreement_under(beginyear=1986);

proc export data=storage.undersub outfile="&workpath/tables/TABLE6B.xlsx" dbms=xlsx replace; run;

%tohypothesis;

proc export data=storage.tohyp outfile="&workpath/tables/TABLE6C.xlsx" dbms=xlsx replace; run;



********************** OIB during formation month ***********************;

%order_imbalance;
proc export data=storage.vixdoublestoret outfile="&workpath/tables/TABLE6A.xlsx" dbms=xlsx replace; run;
proc export data=storage.vixdoublestoh outfile="&workpath/tables/TABLE6B.xlsx" dbms=xlsx replace; run;
proc export data=storage.vixdoublestol outfile="&workpath/tables/TABLE6C.xlsx" dbms=xlsx replace; run;

proc export data=storage.vixoutoibh(obs=4) outfile="&workpath/tables/TABLE6D.xlsx" dbms=xlsx replace; run;
proc export data=storage.vixoutoibl(obs=4) outfile="&workpath/tables/TABLE6E.xlsx" dbms=xlsx replace; run;
proc export data=storage.vixoutdsoibh(obs=8 firstobs=5) outfile="&workpath/tables/TABLE6F.xlsx" dbms=xlsx replace; run;

proc export data=storage.vixdoubleior outfile="&workpath/tables/TABLE6G.xlsx" dbms=xlsx replace; run;




*********************** Control for IVOL ********************;

%portrettable(vixbeta, vixbeta, storage.vixout, ng=5, keepportret=1, portretname=vixportm, 
begindate='1Jan1986'd,enddate='31Dec2019'd, datafilter=filterprc>1 and exchcd^=3,  doublesort=1, dsvar=ivol, nds=5,
betalist=vixbeta mktbeta mktbetasingle,longterm=6);

%portrettable(vixbetapos, vixbeta, storage.vixout, ng=5, keepportret=1, portretname=vixportm, 
begindate='1Jan1986'd,enddate='31Dec2019'd, datafilter=filterprc>1 and exchcd^=3,  doublesort=1, dsvar=ivol, nds=5,
betalist=vixbeta mktbeta mktbetasingle,longterm=6);




*********************** asymmetric vix beta****************;

%portrettable(vixbetapos, vixbeta, storage.vixposout, ng=5,
begindate='1Jan1986'd,enddate='31Dec2019'd, datafilter=filterprc>1 and exchcd^=3,  
betalist=vixbeta mktbeta mktbetasingle,longterm=6);

%portrettable(vixbetaneg, vixbeta, storage.vixnegout, ng=5,
begindate='1Jan1986'd,enddate='31Dec2019'd, datafilter=filterprc>1 and exchcd^=3,  
betalist=vixbeta mktbeta mktbetasingle,longterm=6);

%portrettable(vixbetapos, vixbeta, storage.vixposnasout, ng=5,
begindate='1Jan1986'd,enddate='31Dec2019'd, datafilter=filterprc>1 and exchcd=3,  
betalist=vixbeta mktbeta mktbetasingle,longterm=6);

%portrettable(vixbetaneg, vixbeta, storage.vixnegnasout, ng=5,
begindate='1Jan1986'd,enddate='31Dec2019'd, datafilter=filterprc>1 and exchcd=3,  
betalist=vixbeta mktbeta mktbetasingle,longterm=6);

********************** day-night vix beta *********************;

%portrettable(dvixday, vixbetadn, storage.vixday1out, ng=5,
begindate='1Jan1993'd,enddate='31Dec2019'd, datafilter=filterprc>1 and exchcd^=3 and dvixday^=.,  
betalist=dvixday,longterm=6);

%portrettable(dvixday2, vixbetadn, storage.vixday2out, ng=5,
begindate='1Jan1993'd,enddate='31Dec2019'd, datafilter=filterprc>1 and exchcd^=3 and dvixday2^=.,  
betalist=dvixday2,longterm=6);

%portrettable(dvixnight, vixbetadn, storage.vixnight1out, ng=5,
begindate='1Jan1993'd,enddate='31Dec2019'd, datafilter=filterprc>1 and exchcd^=3 and dvixnight^=.,  
betalist=dvixnight,longterm=6);

%portrettable(dvixnight2, vixbetadn, storage.vixnight2out, ng=5,
begindate='1Jan1993'd,enddate='31Dec2019'd, datafilter=filterprc>1 and exchcd^=3 and dvixnight2^=.,  
betalist=dvixnight2,longterm=6);

********************** OIB during formation month ***********************;

%order_imbalance();

********************** Alternative beta definitions ***********************;

%include "&workpath/macros/vixbeta_dailyall.sas";

%vixbeta_dailyall(1990, 1991,T=365, NMIN=17, nm=11);

%include "&workpath/macros/vixbeta_weeklyall.sas";

%vixbeta_weeklyall(1990, 1991,T=365, NMIN=17, nm=11);





