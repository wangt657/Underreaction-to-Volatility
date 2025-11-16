%macro disagreement_port(rettype=alpha, beginyear=1986, sortvar=vixbeta);

options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;

%let sfilter = (exchcd in (1 2 3) and shrcd in (10,11));
%crspmerge(s=m,start=1jan1985,end=31Dec2022,sfvars=permno date ret vol shrout prc,
sevars=exchcd shrcd, filters=&sfilter);

data ffmommonthly;
set ff.factors_monthly;
keep  mktrf smb umd hml rf monthend;
where date>'1jan1986'd;
monthend=intnx('month',dateff,-1,'E');
run;
proc sql;
create table ffmommonthly 
as select a.*, b.rmw, b.cma
from ffmommonthly a left join storage.ff5f b 
on a.monthend=b.monthend;
quit;

proc sql;
create table vixsub
as select a.*, b.ret
from storage.vixbeta(where=(not missing(&sortvar) and filterprc>5 and exchcd^=3)) a left join crsp_m b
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

proc sql;
create table vixsub
as select a.mktbeta as dimbeta, b.*
from storage.underfmdata a right join 
vixsub b 
on a.permno=b.permno
and intck('month',b.rankdate,a.monthend)=1;
quit;

%portfolio_indepsorts(vixsub, ret, 100, 5, rankdate, storage.vixbetayret,
dimbeta, &sortvar, 3, "1jan1986"d, '31dec2022'd, 1, &rettype,  
factordata=ffmommonthly, factordate=monthend , layout=h,
factorlist=mktrf smb umd hml, nf=4);

%portfolio_indepsorts(vixsub, ret, 100, 5, rankdate, storage.vixbetayretew,
dimbeta, &sortvar, 3, "1jan1986"d, '31dec2022'd, 0, &rettype,  
factordata=ffmommonthly, factordate=monthend , layout=h,
factorlist=mktrf smb umd hml, nf=4);

%portfolio_indepsorts(vixsub, ret, 100, 5, rankdate, storage.vixbetayret1,
dimbeta, &sortvar, 3, "1jan1986"d, '31dec2000'd, 1, &rettype,  
factordata=ffmommonthly, factordate=monthend , layout=h,
factorlist=mktrf smb umd hml, nf=4);

%portfolio_indepsorts(vixsub, ret, 100, 5, rankdate, storage.vixbetayretew1,
dimbeta, &sortvar, 3, "1jan1986"d, '31dec2000'd, 0, &rettype,  
factordata=ffmommonthly, factordate=monthend , layout=h,
factorlist=mktrf smb umd hml, nf=4);

%portfolio_indepsorts(vixsub, ret, 100, 5, rankdate, storage.vixbetayret2,
dimbeta, &sortvar, 3, "1jan2001"d, '31dec2022'd, 1, &rettype,  
factordata=ffmommonthly, factordate=monthend , layout=h,
factorlist=mktrf smb umd hml, nf=4);

%portfolio_indepsorts(vixsub, ret, 100, 5, rankdate, storage.vixbetayretew2,
dimbeta, &sortvar, 3, "1jan2001"d, '31dec2022'd, 0, &rettype,  
factordata=ffmommonthly, factordate=monthend , layout=h,
factorlist=mktrf smb umd hml, nf=4);


%portfolio_indepsorts(vixsub, ret, 100, 5, rankdate, storage.vixbetayret5f,
dimbeta, &sortvar, 3, "1jan1986"d, '31dec2022'd, 1, &rettype,  
factordata=ffmommonthly, factordate=monthend , layout=h,
factorlist=mktrf smb hml rmw cma, nf=5);

%portfolio_indepsorts(vixsub, ret, 100, 5, rankdate, storage.vixbetayretew5f,
dimbeta, &sortvar, 3, "1jan1986"d, '31dec2022'd, 0, &rettype,  
factordata=ffmommonthly, factordate=monthend , layout=h,
factorlist=mktrf smb hml rmw cma, nf=5);


data storage.cfbetadsyear;
set  storage.vixbetayret(obs=3) storage.vixbetayretew(obs=3);
run;

data storage.cfbetadsyearrobust;
set  storage.vixbetayret5f(obs=3) storage.vixbetayretew5f(obs=3) 
storage.vixbetayret1(obs=3) storage.vixbetayretew1(obs=3) 
storage.vixbetayret2(obs=3) storage.vixbetayretew2(obs=3);
run;

%mend;


%macro tohypothesis(sortvar=vixbeta);

	%portrettable(dimbeta, vixbeta, vixout1, ng=5, 
	begindate="1Jan1986"d,enddate='31Dec2022'd, datafilter=filterprc>5 and exchcd^=3 and not missing(dimbeta),
	betalist=dtomkt dtovix,longterm=6, indepsort=0, indeprange=0, nds=3, charnw=1);
	
	%portrettable(dimbeta, vixbeta, vixout2, ng=5, 
	begindate="1Jan1986"d,enddate='31Dec2022'd, datafilter=filterprc>5 and exchcd^=3 and not missing(dimbeta),
	betalist=dtomkt dtovix,longterm=6, indepsort=0, indeprange=0, nds=3, charvw=0, charnw=1);
		
	%portrettable(&sortvar, vixbeta, vixout3, ng=5, 
	begindate="1Jan1986"d,enddate='31Dec2022'd, datafilter=filterprc>5 and exchcd^=3 and not missing(&sortvar),
	betalist=dimbeta ,longterm=6, indepsort=0, indeprange=0, nds=3);
	
	%portrettable(&sortvar, vixbeta, vixout4, ng=5, 
	begindate="1Jan1986"d,enddate='31Dec2022'd, datafilter=filterprc>5 and exchcd^=3 and not missing(&sortvar),
	betalist=dimbeta ,longterm=6, indepsort=0, indeprange=0, nds=3, charvw=0);
	
	%portrettable(dimbeta, vixbeta, vixout1a, ng=5, 
	begindate="1Jan1986"d,enddate='31Dec2000'd, datafilter=filterprc>5 and exchcd^=3 and not missing(dimbeta),
	betalist=dtomkt dtovix,longterm=6, indepsort=0, indeprange=0, nds=3, charnw=1);
	
	%portrettable(dimbeta, vixbeta, vixout2a, ng=5, 
	begindate="1Jan1986"d,enddate='31Dec2000'd, datafilter=filterprc>5 and exchcd^=3 and not missing(dimbeta),
	betalist=dtomkt dtovix,longterm=6, indepsort=0, indeprange=0, nds=3, charvw=0, charnw=1);
		
	%portrettable(&sortvar, vixbeta, vixout3a, ng=5, 
	begindate="1Jan1986"d,enddate='31Dec2000'd, datafilter=filterprc>5 and exchcd^=3 and not missing(&sortvar),
	betalist=dimbeta ,longterm=6, indepsort=0, indeprange=0, nds=3);
	
	%portrettable(&sortvar, vixbeta, vixout4a, ng=5, 
	begindate="1Jan1986"d,enddate='31Dec2000'd, datafilter=filterprc>5 and exchcd^=3 and not missing(&sortvar),
	betalist=dimbeta ,longterm=6, indepsort=0, indeprange=0, nds=3, charvw=0);

	%portrettable(dimbeta, vixbeta, vixout1b, ng=5, 
	begindate="1Jan2001"d,enddate='31Dec2022'd, datafilter=filterprc>5 and exchcd^=3 and not missing(dimbeta),
	betalist=dtomkt dtovix,longterm=6, indepsort=0, indeprange=0, nds=3, charnw=1);
	
	%portrettable(dimbeta, vixbeta, vixout2b, ng=5, 
	begindate="1Jan2001"d,enddate='31Dec2022'd, datafilter=filterprc>5 and exchcd^=3 and not missing(dimbeta),
	betalist=dtomkt dtovix,longterm=6, indepsort=0, indeprange=0, nds=3, charvw=0, charnw=1);
		
	%portrettable(&sortvar, vixbeta, vixout3b, ng=5, 
	begindate="1Jan2001"d,enddate='31Dec2022'd, datafilter=filterprc>5 and exchcd^=3 and not missing(&sortvar),
	betalist=dimbeta ,longterm=6, indepsort=0, indeprange=0, nds=3);
	
	%portrettable(&sortvar, vixbeta, vixout4b, ng=5, 
	begindate="1Jan2001"d,enddate='31Dec2022'd, datafilter=filterprc>5 and exchcd^=3 and not missing(&sortvar),
	betalist=dimbeta ,longterm=6, indepsort=0, indeprange=0, nds=3, charvw=0);
		
data storage.tohyp;
set  vixout1beta vixout2beta;
run;

data storage.tohyprob;
set vixout1abeta vixout2abeta
 vixout1bbeta vixout2bbeta;
run;		
	
%mend;
