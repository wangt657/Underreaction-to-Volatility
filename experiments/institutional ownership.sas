options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;

%crspmerge(s=m,start=1jan1992,end=31Dec2020,sfvars=permno date ret shrout vol prc,
sevars=exchcd shrcd);

data ffmommonthly;
set ff.factors_monthly;
keep  mktrf smb umd hml rf monthend;
where date>'1jan1993'd;
monthend=intnx('month',dateff,-1,'E');
run;

proc sql;
create table vixsub
as select a.*, b.ret
from storage.vixbetato(where=(filterprc>1 and exchcd^=3)) a left join crsp_m b
on a.permno=b.permno
and intck('month',a.rankdate,b.date)=1;
quit;

proc sql;
create table vixsub
as select a.*, abs(b.prc*b.shrout) as me
from vixsub a left join crsp_m b
on a.permno=b.permno
and intck('month',a.rankdate,b.date)=0;
quit;


%portfolio_indepsorts(vixsub, ret, 100, 5, rankdate, storage.vixdoublestoret,
iorres, vixbeta, 3, '1jan1986'd, '31dec2019'd, 1, raw,  
factordata=ffmommonthly, factordate=monthend , layout=h,
factorlist=mktrf smb umd hml, nf=4);


%portrettable(vixbeta, vixbetato, vixout, ng=5, keepportret=1, portretname=vixbetalowio,
begindate='1Jan1986'd,enddate='31Dec2019'd, datafilter=filterprc>1 and exchcd^=3, dsvar=iorres,
betalist=vixbeta,longterm=6, indepsort=1, indeprange=0, nds=3);

%portrettable(vixbeta, vixbetato, vixout, ng=5, keepportret=1, portretname=vixbetamedio,
begindate='1Jan1986'd,enddate='31Dec2019'd, datafilter=filterprc>1 and exchcd^=3, dsvar=iorres,
betalist=vixbeta,longterm=6, indepsort=1, indeprange=1, nds=3);

%portrettable(vixbeta, vixbetato, vixout, ng=5, keepportret=1, portretname=vixbetahiio,
begindate='1Jan1986'd,enddate='31Dec2019'd, datafilter=filterprc>1 and exchcd^=3, dsvar=iorres,
betalist=vixbeta,longterm=6, indepsort=1, indeprange=2, nds=3);


%tspredict(storage.vixbetalowio1);
data storage.model1lowio; set storage.model1; run;
%tspredict(storage.vixbetamedio1);
data storage.model1medio; set storage.model1; run;
%tspredict(storage.vixbetahiio1);
data storage.model1hiio; set storage.model1; run;

%include "&workpath/macros/portfolio_indep_multihzn.sas";

%portfolio_indepsorts_mh(vixsub, 100, 5, rankdate, storage.vixdoublestoret,
iorres, vixbeta, 3, '1jan1986'd, '31dec2019'd, 1, raw,  
factordata=ffmommonthly, factordate=monthend , layout=h,
factorlist=mktrf smb umd hml, nf=4, nm=12, nmin=10);