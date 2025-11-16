%portrettable(vixbeta, vixbeta, storage.vixoutnas, ng=5, keepportret=1, portretname=vixnasportm, 
begindate='1Jan1986'd,enddate='31Dec2019'd, datafilter=filterprc>1 and exchcd=3,  
betalist=vixbeta  mktbeta ,longterm=6);

%portrettable(vixbeta, vixbeta, storage.vixoutnas12, ng=5, keepportret=0, portretname=vixportm, 
begindate='1Jan1986'd,enddate='31Dec2019'd, datafilter=filterprc>1 and exchcd=3,  
betalist=vixbeta  mktbeta ,longterm=12);


data vixout;
set storage.vixoutnas
storage.vixoutnas12(obs=4 firstobs=3);
run;

proc export data=vixout outfile="&workpath/tables/TABLE8A.xlsx" dbms=xlsx replace; run;

%postform_portbeta(Day,holdbeta,keepport=1,portname=vixnasportd,filters= exchcd=3);

%vixportsubperiod(vixnasportm1, vixnasportd, nasvixportbyvix);

data vixbyvix;
merge 
storage.nasvixportbyvixd(keep=vixr rethdg  rename=(rethdg=rethdgd)) 
storage.nasvixportbyvixm(keep=vixr rethdg  rename=(rethdg=rethdgm));
run;

proc export data=vixbyvix outfile="&workpath/tables/TABLE8B.xlsx" dbms=xlsx replace; run;

%tspredict(storage.vixnasportm1);
data storage.modelall;
set storage.model1;
run;

proc export data=storage.Modelall outfile="&workpath/tables/TABLE8C.xlsx" dbms=xlsx replace; run;




