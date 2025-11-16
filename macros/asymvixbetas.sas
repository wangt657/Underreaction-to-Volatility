%macro asymvixbetas(beginyear, endyear, postrank=1, myfilter=meone>me_p20);

%portrettable(vixbetapos, vixbeta, vixposout, ng=5, keepportret=1, portretname=posvixportm,
begindate="1Jan&beginyear"d,enddate="30Nov&endyear"d, datafilter=filterprc>5 and &myfilter ,  
betalist=vixbeta,longterm=6);

%portrettable(vixbetapos, vixbeta, vixposoutds, ng=5, keepportret=1, portretname=posvixportm,
begindate="1Jan&beginyear"d,enddate="30Nov&endyear"d, datafilter=filterprc>5 and &myfilter ,  
betalist=vixbeta,longterm=6, doublesort=1, dsvar=vixbetaneg, nds=5);

%portrettable(vixbetaneg, vixbeta, vixnegout, ng=5, keepportret=1, portretname=negvixportm,
begindate="1Jan&beginyear"d,enddate="30Nov&endyear"d, datafilter=filterprc>5 and &myfilter ,  
betalist=vixbeta,longterm=6);

%portrettable(vixbetaneg, vixbeta, vixnegoutds, ng=5, keepportret=1, portretname=negvixportm,
begindate="1Jan&beginyear"d,enddate="30Nov&endyear"d, datafilter=filterprc>5 and &myfilter ,  
betalist=vixbeta,longterm=6, doublesort=1, dsvar=vixbetapos, nds=5);

data storage.asymport;
merge
vixposoutds(keep=port5_1 tstat)
vixnegoutds(keep=port5_1 tstat rename=(port5_1=port5_1n tstat=tstatn));
run;
/*
%portrettable(vixbetaposalt, vixbetaasymalt, vixposaltoutds, ng=5, keepportret=1, portretname=posaltvixportm,
begindate="1Jan&beginyear"d,enddate="30Nov&endyear"d, datafilter=filterprc>5 and meone>me_p20,  
betalist=vixbeta, longterm=6, doublesort=1, dsvar=vixbetanegalt, nds=5);

%portrettable(vixbetanegalt, vixbetaasymalt, vixnegaltoutds, ng=5, keepportret=1, portretname=negaltvixportm,
begindate="1Jan&beginyear"d,enddate="30Nov&endyear"d, datafilter=filterprc>5 and meone>me_p20,  
betalist=vixbeta, longterm=6, doublesort=1, dsvar=vixbetaposalt, nds=5);


data storage.vixasymaltout;
set vixposaltoutds
vixnegaltoutds;
run;
*/

%if &postrank=1 %then %do;

%postform_portbeta(Day,posvixholdbeta, betaname=vixbetapos, keepport=1, portname=posvixportd, 
betadata=vixbeta, filters=filterprc>5 and &myfilter, ds=1, dsname=vixbetaneg);
%postform_portbeta(Day,negvixholdbeta, betaname=vixbetaneg, keepport=1, portname=negvixportd, 
betadata=vixbeta, filters=filterprc>5 and &myfilter, ds=1, dsname=vixbetapos);


%portrettable(vixbetapos, vixbeta, vixposoutds, ng=5, keepportret=1, portretname=posvixportadjm,
begindate="1Jan&beginyear"d,enddate="30Nov&endyear"d, datafilter=filterprc>5 and &myfilter,  
betalist=vixbeta,longterm=6, doublesort=1, dsvar=vixbetaneg, nds=5, retname=mktadjret);


%portrettable(vixbetaneg, vixbeta, vixnegoutds, ng=5, keepportret=1, portretname=negvixportadjm,
begindate="1Jan&beginyear"d,enddate="30Nov&endyear"d, datafilter=filterprc>5 and &myfilter,  
betalist=vixbeta,longterm=6, doublesort=1, dsvar=vixbetapos, nds=5, retname=mktadjret);


%vixportsubperiod(posvixportmds1, posvixportadjmds1, posvixportd, posvixportbyvix);
%vixportsubperiod(negvixportmds1, negvixportadjmds1, negvixportd, negvixportbyvix);

%end;



data vixbyvixday;
merge storage.posvixportbyvixd(keep=vixr rethdg rename=(rethdg=posrethdg)) 
storage.negvixportbyvixd(keep=vixr rethdg  rename=(rethdg=negrethdg));
by vixr;
run;

data vixbyvixm;
merge storage.posvixportbyvixm(keep=vixr rethdg rename=(rethdg=posrethdgm)) 
storage.negvixportbyvixm(keep=vixr rethdg  rename=(rethdg=negrethdgm));
by vixr;
run;

data storage.asymbyvix;
merge vixbyvixday vixbyvixm;
by vixr;
run;

PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;

PROC DATASETS LIB=work NOlist MEMTYPE=view kill;RUN; QUIT;

%mend;


