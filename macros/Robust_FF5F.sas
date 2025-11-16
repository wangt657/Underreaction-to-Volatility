
%portrettable(vixbeta, vixbeta, storage.vixoutf5, ng=5, keepportret=1, portretname=vixportm, 
begindate='1Jan1986'd,enddate='31Dec2019'd, datafilter=filterprc>1 and exchcd^=3,  
betalist=vixbeta  mktbeta ,longterm=6,ff5f=1);

%portrettable(vixbeta3f, vixbeta, storage.coskout1f5, ng=5, keepportret=1, portretname=vix3fportm, 
begindate='1Jan1986'd,enddate='31Dec2019'd, datafilter=filterprc>1 and exchcd^=3,  
betalist=vixbeta3f coskew mktbeta3f ,longterm=6,ff5f=1);

%portrettable(coskew, vixbeta, storage.coskout2f5, ng=5, keepportret=1, portretname=cosk3fportm, 
begindate='1Jan1986'd,enddate='31Dec2019'd, datafilter=filterprc>1 and exchcd^=3,  
betalist=vixbeta3f coskew mktbeta3f ,longterm=6,ff5f=1);

%portrettable(vixbeta3fsc, vixbeta, storage.coskout3f5, ng=5, keepportret=0, portretname=vixportm, 
begindate='1Jan1986'd,enddate='31Dec2019'd, datafilter=filterprc>1 and exchcd^=3,  
betalist=vixbeta3fsc coskewsc mktbeta3fsc ,longterm=6,ff5f=1);

%portrettable(coskewsc, vixbeta, storage.coskout4f5, ng=5, keepportret=0, portretname=vixportm, 
begindate='1Jan1986'd,enddate='31Dec2019'd, datafilter=filterprc>1 and exchcd^=3,  
betalist=vixbeta3fsc coskewsc mktbeta3fsc ,longterm=6,ff5f=1);

data vixout;
set storage.vixoutf5
storage.coskout1f5
storage.coskout2f5
storage.coskout3f5
storage.coskout4f5;
run;

proc export data=vixout outfile="&workpath/tables/TABLEO1A.xlsx" dbms=xlsx replace; run;

%portrettable(vixbetapos, vixbeta, vixposout, ng=5, keepportret=1, portretname=posvixportm,
begindate='1Jan1986'd,enddate='31Dec2019'd, datafilter=filterprc>1 and exchcd^=3,  
betalist=vixbetapos vixbetaneg vixbeta vixsignbeta,longterm=6,ff5f=1);


%portrettable(vixsignbeta, vixbeta, vixsignout, ng=5, keepportret=1, portretname=signvixportm,
begindate='1Jan1986'd,enddate='31Dec2019'd, datafilter=filterprc>1 and exchcd^=3,  
betalist=vixbetapos vixbetaneg vixbeta vixsignbeta,longterm=6,ff5f=1);


%portrettable(vixbetaneg, vixbeta, vixnegout, ng=5, keepportret=1, portretname=negvixportm,
begindate='1Jan1986'd,enddate='31Dec2019'd, datafilter=filterprc>1 and exchcd^=3,  
betalist=vixbetapos vixbetaneg vixbeta vixsignbeta,longterm=6,ff5f=1);

data vixout;
set vixposout
vixsignout
vixnegout;
run;

proc export data=vixout outfile="&workpath/tables/TABLEO1B.xlsx" dbms=xlsx replace; run;


%portrettable(dvixday, vixbetadn, vixday1out, ng=5, keepportret=1, portretname=dayvixport, 
doublesort=0, dsvar=mktbetasingle,
begindate='1Jan1993'd,enddate='31Dec2019'd, datafilter=filterprc>1 and exchcd^=3 and dvixday^=.,  
betalist=dvixday,longterm=6,ff5f=1);

%portrettable(dvixnight, vixbetadn, vixnight1out, ng=5, keepportret=1, portretname=nightvixport, 
doublesort=0, dsvar=mktbetasingle,
begindate='1Jan1993'd,enddate='31Dec2019'd, datafilter=filterprc>1 and exchcd^=3 and dvixnight^=.,  
betalist=dvixnight,longterm=6,ff5f=1);

data vixout;
set vixday1out
vixnight1out;
run;

proc export data=vixout outfile="&workpath/tables/TABLEO1C.xlsx" dbms=xlsx replace; run;






