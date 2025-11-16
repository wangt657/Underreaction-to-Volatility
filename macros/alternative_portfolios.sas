%macro alterportret;

proc sql;
create table storage.vixbetadaily
as select a.*, b.skewpred
from storage.vixbeta1y a left join storage.skewpred b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;

proc sql;
create table storage.vixbetadaily
as select a.*, b.max1, b.max3
from storage.vixbetadaily a left join storage.max b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;

proc sql;
create table storage.vixbetadaily
as select a.*, b.rvbetaraw36, b.vixbetaraw36
from storage.vixbetadaily a left join storage.vixbetamonthly b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;

proc sql;
create table storage.vixbetadaily
as select a.*, b.garchbeta
from storage.vixbetadaily a left join storage.garchbeta b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;


%portrettable(dvix, vixbetadaily, storage.vix12out, ng=5, keepportret=1, portretname=vix12portm, 
begindate='1Jan1986'd,enddate='31Dec2022'd, datafilter=filterprc>5 and exchcd^=3 and not missing(dvix),  
betalist=dvix  ,longterm=6);

%portrettable(garchbeta, vixbetadaily, storage.garchout, ng=5, keepportret=1, portretname=garchportm, 
begindate='1Jan1986'd,enddate='31Dec2022'd, datafilter=filterprc>5 and exchcd^=3 and not missing(garchbeta),  
betalist=garchbeta ,longterm=6);

%portrettable(rvbetaraw36, vixbetadaily, storage.rv36out, ng=5, keepportret=1, portretname=rv36portm, 
begindate='1Jan1991'd,enddate='31Dec2022'd, datafilter=filterprc>5 and exchcd^=3 and not missing(rvbetaraw36),  
betalist=rvbetaraw36  ,longterm=6);

%portrettable(vixbetaraw36, vixbetadaily, storage.vix36out, ng=5, keepportret=1, portretname=vix36portm, 
begindate='1Jan1991'd,enddate='31Dec2022'd, datafilter=filterprc>5 and exchcd^=3 and not missing(vixbetaraw36),  
betalist=vixbetaraw36  ,longterm=6);

%portrettable(skewpred, vixbetadaily, storage.skewout, ng=5, keepportret=1, portretname=skewportm, 
begindate='1Jan1986'd,enddate='31Dec2022'd, datafilter=filterprc>5 and exchcd^=3 and not missing(skewpred),  
betalist=skewpred  ,longterm=6);

%portrettable(max1, vixbetadaily, storage.maxout, ng=5, keepportret=1, portretname=maxportm, 
begindate='1Jan1986'd,enddate='31Dec2022'd, datafilter=filterprc>5 and exchcd^=3 and not missing(max1),  
betalist=max1  ,longterm=6);


data vixout;
set storage.garchout
storage.vix12out
storage.vix36out
storage.rv36out
storage.skewout
storage.maxout;
run;

data vixout;
set vixout;
if mod(_n_,2)=0;
run;

%mend;


%macro alterportsub;

%postform_portbeta(Day,holdbeta,betadata=vixbetadaily, betaname=dvix, keepport=1,portname=vix12portd,END=31dec2022);
%postform_portbeta(Day,holdbeta,betadata=vixbetadaily, betaname=garchbeta, keepport=1,portname=garchportd,END=31dec2022);
%postform_portbeta(Day,holdbeta,betadata=vixbetadaily, betaname=rvbetaraw36, keepport=1,portname=rv36portd,END=31dec2022);
%postform_portbeta(Day,holdbeta,betadata=vixbetadaily, betaname=vixbetaraw36, keepport=1,portname=vix36portd,END=31dec2022);
%postform_portbeta(Day,holdbeta,betadata=vixbetadaily, betaname=skewpred, keepport=1,portname=skewportd,END=31dec2022);
%postform_portbeta(Day,holdbeta,betadata=vixbetadaily, betaname=max1, keepport=1,portname=maxportd,END=31dec2022);

%vixportsubperiod(garchportm1, garchportd, garchportbyvix);
%vixportsubperiod(vix12portm1, vix12portd, vix12portbyvix);
%vixportsubperiod(rv36portm1, rv36portd, rv36portbyvix, startyear=1993, startyear2=1993);
%vixportsubperiod(vix36portm1, vix36portd, vix36portbyvix, startyear=1993, startyear2=1993);
%vixportsubperiod(skewportm1, skewportd, skewportbyvix);
%vixportsubperiod(maxportm1, maxportd, maxportbyvix);


data storage.vixbyvixdayalt;
merge 
storage.garchportbyvixd(keep=vixr rethdg  rename=(rethdg=garchhdg)) 
storage.vix12portbyvixd(keep=vixr rethdg  rename=(rethdg=vix12hdg)) 
storage.vix36portbyvixd(keep=vixr rethdg rename=(rethdg=vix36hdg))
storage.rv36portbyvixd(keep=vixr rethdg rename=(rethdg=rv36hdg))
storage.skewportbyvixd(keep=vixr rethdg rename=(rethdg=skewhdg))
storage.maxportbyvixd(keep=vixr rethdg rename=(rethdg=maxhdg));
run;

data storage.vixbyvixmalt;
merge 
storage.garchportbyvixm(keep=vixr rethdg  rename=(rethdg=garchhdg)) 
storage.vix12portbyvixm(keep=vixr rethdg  rename=(rethdg=vix12hdg)) 
storage.vix36portbyvixm(keep=vixr rethdg rename=(rethdg=vix36hdg))
storage.rv36portbyvixm(keep=vixr rethdg rename=(rethdg=rv36hdg))
storage.skewportbyvixm(keep=vixr rethdg rename=(rethdg=skewhdg))
storage.maxportbyvixm(keep=vixr rethdg rename=(rethdg=maxhdg));
run;


%mend;

