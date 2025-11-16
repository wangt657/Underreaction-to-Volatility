libname storage '/scratch/ou/wangtong';
libname mydata '/home/ou/wangt657/data';

%global workpath;
%let workpath=/home/ou/wangt657/Underreaction to volatility;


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


%portrettable(vixbeta, vixbeta, storage.vixoutahxz, ng=5, keepportret=1, portretname=vixportm, 
begindate='1Jan1986'd,enddate='30Nov2000'd, datafilter=filterprc>0 ,  
betalist=vixbeta  mktbeta ,longterm=6, charnw=1);

%portrettable(vixbeta, vixbeta, storage.vixoutpost, ng=5, keepportret=1, portretname=vixportm, 
begindate='1Jan2001'd,enddate='30Nov2022'd, datafilter=filterprc>0 ,  
betalist=vixbeta  mktbeta ,longterm=6, charnw=1);

%portrettable(vixbeta, vixbeta, storage.vixoutpostny, ng=5, keepportret=1, portretname=vixportm, 
begindate='1Jan2001'd,enddate='30Nov2022'd, datafilter=filterprc>0 and exchcd^=3,  
betalist=vixbeta  mktbeta ,longterm=6, charnw=1);





