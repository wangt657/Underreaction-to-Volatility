libname storage '/scratch/ou/wangtong';
%global workpath;
%let workpath=/home/ou/wangt657/Underreaction to volatility;
%let beginyear=1986;
%let endyear=2020;

%include "&workpath/macros/vixbeta.sas";
%include "&workpath/macros/drvbeta.sas";
%include "&workpath/macros/vixbetadncrsp.sas";
%include "&workpath/macros/stockreturns.sas";
%include "&workpath/macros/vixfactor.sas";
%include "&workpath/macros/dimsonbeta.sas";
%include "&workpath/macros/vixbeta_dailyall.sas";
%include "&workpath/macros/vixbeta_monthlyall.sas";
%include "&workpath/macros/skewness.sas";
%include "&workpath/macros/predictskewness.sas";
%include "&workpath/macros/readdata.sas";
%include "&workpath/macros/getspxdata.sas";
%include "&workpath/macros/expfridays.sas";
%include "&workpath/macros/spxstraddlereturn.sas";
%include "&workpath/macros/dvixmonthly.sas";
%include "&workpath/macros/tobeta.sas";
%include "&workpath/macros/crs control variables.sas";
%include "&workpath/macros/get_cols.sas";
/*
%stockreturns(0, 1, &beginyear, &endyear);
%vixfactor(&beginyear, &endyear);
%vixbeta(&beginyear, &endyear);
%vixbetadncrsp(beginyear=1993,endyear=&endyear);
%drvbeta(&beginyear, &endyear);
%dimsonbeta;
%skewness(1976, 2020);
%predictskewness;
%vixbeta_dailyall(1986, 2020,T=366, NMIN=17, nm=11);
%readdata;
%getspx(1996,2020);
%spxstraddlereturn;
%dvixmonthly;
%tobeta;
%crscontrols;
*/

%vixbeta_monthlyall(1986, 2020);
