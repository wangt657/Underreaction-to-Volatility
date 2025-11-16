%macro vixbetadnport(beginyear, endyear,ff5f=0, myfilter=exchcd^=3);

%portrettable(dvixday, vixbetadncrsp, vixdn1, ng=5,  keepportret=1, portretname=dayvixportm, 
begindate="1Jan&beginyear"d,enddate="31Dec&endyear"d, datafilter=filterprc>5 and &myfilter and dvixday^=., 
betalist=dvixday, longterm=6, ff5f=&ff5f);

%portrettable(dvixnight, vixbetadncrsp, vixdn2, ng=5, keepportret=1, portretname=nightvixportm,
begindate="1Jan&beginyear"d,enddate="31Dec&endyear"d, datafilter=filterprc>5 and &myfilter and dvixnight^=., 
betalist=dvixnight, longterm=6, ff5f=&ff5f);


%portrettable(dvixday2, vixbetadncrsp, vixdn7, ng=5,  
begindate="1Jan&beginyear"d,enddate="31Dec&endyear"d, datafilter=filterprc>5 and &myfilter and dvixday2^=. and dayedf2>=11, 
betalist=dvixday2, longterm=6, ff5f=&ff5f);

%portrettable(dvixnight2, vixbetadncrsp, vixdn8, ng=5,
begindate="1Jan&beginyear"d,enddate="31Dec&endyear"d, datafilter=filterprc>5 and &myfilter and dvixnight2^=. and nightedf2>=11, 
betalist=dvixnight2, longterm=6, ff5f=&ff5f);


data vixoutdn; 
set 
vixdn1(obs=4)
vixdn2(obs=4)
vixdn7(obs=4)
vixdn8(obs=4);
run;

data storage.vixoutdn;
merge vixoutdn(where=(sortname="dvixday") keep=port5_1 tstat sortname rename=(port5_1=vixday tstat=dayt)) 
vixoutdn(where=(sortname="dvixnight") keep=port5_1 tstat sortname rename=(port5_1=vixnight tstat=nightt))
vixoutdn(where=(sortname="dvixday2") keep=port5_1 tstat sortname rename=(port5_1=vixday2 tstat=day2t)) 
vixoutdn(where=(sortname="dvixnight2") keep=port5_1 tstat sortname rename=(port5_1=vixnight2 tstat=night2t));
run;


%postform_portbeta(Day,dayvixholdbeta, betaname=dvixday, keepport=1, portname=dayvixportd, betadata=vixbetadncrsp, filters=&myfilter and filterprc>5);
%postform_portbeta(Day,nightvixholdbeta, betaname=dvixnight, keepport=1, portname=nightvixportd, betadata=vixbetadncrsp, filters=&myfilter and filterprc>5);
%vixportsubperiod(dayvixportm1, dayvixportd, dayvixportbyvix, startyear=1995, startyear2=1995);
%vixportsubperiod(nightvixportm1, nightvixportd, nightvixportbyvix, startyear=1995, startyear2=1995);

data vixbyvixday;
merge storage.dayvixportbyvixd(keep=vixr rethdg rename=(rethdg=dayrethdg)) 
storage.nightvixportbyvixd(keep=vixr rethdg  rename=(rethdg=nightrethdg));
run;

data vixbyvixm;
merge storage.dayvixportbyvixm(keep=vixr rethdg rename=(rethdg=dayrethdgm)) 
storage.nightvixportbyvixm(keep=vixr rethdg  rename=(rethdg=nightrethdgm));
run;

data storage.dnbyvix;
merge vixbyvixday vixbyvixm;
run;


%mend;