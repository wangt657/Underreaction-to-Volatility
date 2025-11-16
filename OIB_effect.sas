libname storage '/scratch/ou/wangtong';
libname mydata '/home/ou/wangt657/data';

proc sql;
create table vix
as select a.date, a.mktrf, b.vxo, b.vxoo
from ff.factors_daily(where=(date>'1jan1993'd))  a left join (select distinct date, vxo ,vxoo from cboe.cboe) b 
on a.date=b.date;
quit;

proc sort data=vix; by date; run;
data vix; set vix; dvxo=vxo-0.98*lag(vxo); lagvxo=lag(vxo); dvxoday=vxo-vxoo; dvxonight=vxoo-lag(vxo); run;


data oib;
set storage.oibimpact;
monthend=intnx('month',date,0,'E');
run;

options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;
%crspmerge(s=d,start=1jan1992,end=31Dec2020,sfvars=permno date shrout vol ret,
sevars=exchcd shrcd);


proc sql;
create table oib
as select a.*, b.shrout, b.ret, b.vol/b.shrout as to
from oib a left join crsp_d b 
on a.date=b.date
and a.permno=b.permno;
quit;

data oib; set oib; 
buyto=sum_ibuysize/shrout;
sellto=sum_isellsize/shrout;
run;

proc sql;
create table oib
as select a.*, b.qdayret, b.qnightret
from oib a left join storage.dninputdataall(keep=permno date dayspread nightspread qdayret qnightret where=(dayspread<.1 and nightspread<.1)) b 
on a.permno=b.permno
and a.date=b.date;
quit;


proc sql;
create table oib 
as select a.*, b.mktrf, b.dvxo, b.dvxoday, b.dvxonight
from oib a left join vix b 
on a.date=b.date;
quit;

data oib; set oib; 
sto=sum(buyto,-sellto);
usto=sum(buyto,sellto);
oib=sto/usto;
run;


proc sort data=oib; by permno monthend period; run;

proc means data=oib noprint; by permno monthend period; output out=oibmonth sum(impact)=impact sum(buyto)=buyto sum(sellto)=sellto; run;
proc means data=oib(where=(dvxo>0)) noprint; by permno monthend period; output out=oibmonthhv mean(sto)=sto mean(impact)=impact mean(oib)=oib; run;
proc means data=oib(where=(dvxo<0)) noprint; by permno monthend period; output out=oibmonthlv mean(sto)=sto mean(impact)=impact mean(oib)=oib; run;


proc sql;
create table vixbeta
as select a.*, b.impact as impact3, b.buyto-b.sellto as sto3
from vixbeta a left join oibmonth(where=(period=3)) b 
on a.rankdate=b.monthend
and a.permno=b.permno;
quit;

proc sql;
create table vixbeta
as select a.*, b.impact as impact3, b.sto as sto3, b.oib as oib3
from vixbeta a left join oibmonthhv(where=(period=3)) b 
on a.rankdate=b.monthend
and a.permno=b.permno;
quit;

proc sql;
create table vixbeta
as select a.*, b.impact as impact1, b.buyto-b.sellto as sto1
from vixbeta a left join oibmonth(where=(period=1)) b 
on a.rankdate=b.monthend
and a.permno=b.permno;
quit;

proc sql;
create table vixbeta
as select a.*, b.impact as impact2, b.buyto-b.sellto as sto2
from vixbeta a left join oibmonth(where=(period=2)) b 
on a.rankdate=b.monthend
and a.permno=b.permno;
quit;

data vixbeta; set vixbeta;
impact=sum(impact1, impact2,-impact3);
sto=sum(sto1, sto2,-sto3);
run;

data vixsub;
set vixbeta;
where  exchcd=3 and impact3^=.;
run;

%let projectpath=/home/ou/wangt657/OptionFactors;

%include "&projectpath/macros/portfolio_indepsorts.sas";

data ffmommonthly;
set ff.factors_monthly;
keep  mktrf smb umd hml rf monthend;
where date>'1jan1993'd;
monthend=intnx('month',dateff,-1,'E');
run;

%portfolio_indepsorts(vixsub, ret, 100, 5, rankdate, vixdoubleret,
impact3, dvxo, 3, '1jan1993'd, '31dec2019'd, 1, raw,  
factordata=ffmommonthly, factordate=monthend , layout=h,
factorlist=mktrf smb umd hml, nf=4);


***************************************************;



proc sort data=oib; by permno date ;run;
data oibmorning;
merge 
oib(keep=period permno date  sto usto impact where=(period=1) rename=(sto=stom1 impact=impactm1 usto=ustom1)) 
oib(keep=period permno date  sto usto impact where=(period=2) rename=(sto=stom2 impact=impactm2 usto=ustom2)) 
oib(keep= ret qdayret qnightret mktrf dvxo dvxoday dvxonight monthend period permno date to sto usto impact where=(period=3) rename=(sto=stom3 impact=impactm3 usto=ustom3)) ;
by permno date; 
run;

data oibmorning;set oibmorning; 
sto=sum(stom1, stom2, stom3); impact=sum(impactm1, impactm2, impactm3);usto=sum(ustom1,ustom2,ustom3);
run;

data oibmorning; set oibmorning; 
where ret^=. and ret>-1 and sto^=. and dvxo^=. and mktrf^=.; 
if dvxo>0 then dvxorise=dvxo; else dvxorise=0; 
dvxoto=dvxo*to;
oib=sto/usto;
run;

proc sort data=oibmorning; by permno monthend; run;

proc means data=oibmorning(where=(dvxo>0)) noprint; by permno monthend; output out=oibhighvix mean(sto)=sto mean(impact)=impact mean(oib)=oib; run;
proc means data=oibmorning(where=(dvxo<0)) noprint; by permno monthend; output out=oiblowvix mean(sto)=sto  mean(impact)=impact mean(oib)=oib; run;
proc means data=oibmorning noprint; by permno monthend; output out=usto sum(usto)=usto; run;



proc reg data=oibmorning(where=(ret^=. and  dvxo^=. and mktrf^=.)) edf outest=oibvixbeta1 noprint;
by permno monthend;
model ret=mktrf dvxo;
run;

proc reg data=oibmorning(where=(ret^=. and  dvxo^=. and mktrf^=.)) edf outest=oibvixbeta2 noprint;
by permno monthend;
model ret=mktrf dvxo dvxorise;
run;

proc reg data=oibmorning(where=(ret^=. and  dvxo^=. and mktrf^=.)) edf outest=oibvixbeta3 noprint;
by permno monthend;
model ret=mktrf dvxo dvxoto;
run;

proc reg data=oibmorning(where=(impactm3^=. and oib^=. and dvxo^=. and mktrf^=.)) edf outest=oibvixbeta4 noprint;
by permno monthend;
model impactm3=mktrf dvxo;
run;

proc reg data=oibmorning(where=(qdayret^=. and  dvxo^=. and mktrf^=.)) edf outest=oibvixbeta5 noprint;
by permno monthend;
model qdayret=mktrf dvxo;
run;

proc reg data=oibmorning(where=(qnightret^=. and  dvxo^=. and mktrf^=.)) edf outest=oibvixbeta6 noprint;
by permno monthend;
model qnightret=mktrf dvxonight;
run;



%let sfilter = (exchcd in (1 2 3) and shrcd in (10 11 12));
%let msfvars = permno date prc shrout ret vol;
%let msevars = exchcd shrcd;
%let START=1jan1993;
%let END=31Dec2020;

%crspmerge(s=m,start=&START,end=&END,sfvars=&msfvars,sevars=&msevars,filters=&sfilter);

proc sort data=crsp_m; by date; run;
  data crsp_m; set crsp_m; me=abs(prc)*shrout;run;
  proc univariate data=crsp_m(where=(exchcd=1)) noprint;
   by date;
   var me;
   output out=nysebp pctlpts=20  pctlpre=me_ 
   pctlname=P20;
 run;

proc sql;
create table crsp_m
as select a.*, b.me_p20 
from crsp_m a left join nysebp b 
on a.date=b.date;
quit;
  
data crsp_m; 
set crsp_m; 
monthend=intnx('month',date,0,'E');
lagmonthend=intnx('month',date,-1,'E');
lagmonthendq=intnx('month',date,-2,'E');
me=abs(prc*shrout);
to=vol/shrout;
run;

proc sql;
create table vixbeta
as select a.monthend as rankdate, a.permno, a.dvxo, a.mktrf as mktbeta, b.me, b.exchcd, b.to, b.me_p20
from oibvixbeta1(where=(_edf_>=10)) a left join crsp_m b 
on a.permno=b.permno
and a.monthend=b.monthend;
quit;

proc sql;
create table vixbeta
as select a.*, b.dvxorise, b.dvxo as dvxodown
from vixbeta a left join oibvixbeta2 b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;

proc sql;
create table vixbeta
as select a.*, b.dvxoto, b.dvxo as dvxolowto
from vixbeta a left join oibvixbeta3 b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;

proc sql;
create table vixbeta
as select a.*, b.dvxo as dvxooib
from vixbeta(drop=dvxooib) a left join oibvixbeta4(where=(_edf_>=10)) b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;

proc sql;
create table vixbeta
as select a.*, b.dvxo as dvxoday
from vixbeta(drop=dvxoday) a left join oibvixbeta5(where=(_edf_>=10)) b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;

proc sql;
create table vixbeta
as select a.*, b.dvxonight as dvxonight
from vixbeta(drop=dvxonight) a left join oibvixbeta6(where=(_edf_>=10)) b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;

proc sql;
create table vixbeta
as select a.*, b.sto as stohighvix, b.impact as impacthighvix, b.oib as oibhighvix
from vixbeta(drop=stohighvix) a left join oibhighvix b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;

proc sql;
create table vixbeta
as select a.*, b.sto as stolowvix, b.impact as impactlowvix, b.oib as oiblowvix
from vixbeta(drop=stolowvix) a left join oiblowvix b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;

data vixbeta; set vixbeta;
hmlsto=stohighvix-stolowvix;
hmlimpact=impacthighvix-impactlowvix;
hmloib=oibhighvix-oiblowvix;
run;

proc sql;
create table vixbeta
as select a.*, b.usto
from vixbeta a left join usto b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;

proc sql;
create table vixbeta
as select a.*, b.ret
from vixbeta a left join crsp_m b 
on a.permno=b.permno
and a.rankdate=b.lagmonthend;
quit;

proc sql;
create table vixbeta
as select a.*, b.ret as retq
from vixbeta(drop=retq) a left join crsp_m b 
on a.permno=b.permno
and a.rankdate=b.lagmonthendq;
quit;

data vixbeta;
set vixbeta;
if month(rankdate)>=6 then lagyear=year(rankdate)-1;
if month(rankdate)<6 then lagyear=year(rankdate)-2;
run;

proc sql;
create table vixbeta
as select a.*, b.beme
from vixbeta a left join storage.annualfundamentals b 
on a.permno=b.permno
and a.lagyear=year(b.datadate);
quit;
proc sql;
create table vixbeta
as select a.*, b.ivol
from vixbeta a left join storage.ivol b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;

data vixbeta; set vixbeta; if beme>0 then mb=-beme; else mb=.; run;

data storage.vixbetaoib; set vixbeta; run;

data vixbeta; set storage.vixbetaoib; run;

%let nport=5;

proc sort data=vixbeta; by rankdate; run;
proc rank data=vixbeta(where=(exchcd=3)) group=5 out=port0;
            by rankdate; 
            var usto; 
            ranks rank0;
run;
proc sort data=port0; by rankdate rank0; run;
proc rank data=port0 group=&nport out=port0;
            by rankdate; 
            var dvxoday; 
            ranks rank;
run;
proc sort data=port0; by rankdate rank; run;
proc means data=port0(where=(me^=.)) noprint; weight me; 
by rankdate rank; var ret retq hmloib hmlimpact hmlsto; output out=portret
mean=ret retq hmloib hmlimpact hmlsto; run;

                data portret;
		set portret;
		where rank^=.;
		rankp=compress('port'||put(rank+1,3.0));
		run;
		
		proc transpose data=portret out=retdat;  
		   by rankdate;
		   id rankp;
		   var ret retq hmloib hmlimpact hmlsto;
		run;

		data retdat;
		set retdat;
		port&nport._1=port&nport-port1;
		run;

		proc transpose data=retdat out=retdat(drop=_label_) name=port;
		by rankdate;
		var port: ;
		id _name_;
		run;

proc sql;
create table retdat 
as select a.*, b.mktrf, b.smb, b.umd, b.hml
from retdat a left join ff.factors_monthly  b
on intck('month',a.rankdate,b.date)=1;
quit;

proc sql;
create table retdat 
as select a.*, b.mktrf as lagmkt
from retdat a left join ff.factors_monthly  b
on intck('month',a.rankdate,b.date)=0;
quit;

            proc sort data=retdat; by port rankdate; run;
	     		
	     proc model data=retdat(where=('1jan1993'd<rankdate<'1jan2020'd));
			   by port;
			   instruments mktrf umd hml smb;
			    ret=b0+b1*mktrf+b2*umd+b3*hml+b4*smb;
			   fit ret/ gmm kernel=QS;
			   ods output ParameterEstimates=estimates1  ;
		run; quit;
		
		
	  proc model data=retdat(where=('1jan1993'd<rankdate<'1jan2020'd));
			   by port;
			   instruments /intonly;
			    retq=b0;
			   fit retq/ gmm kernel=QS;
			   ods output ParameterEstimates=estimates1  ;
		run; quit;	
	
proc sql;
create table retdat 
as select a.*, b.vxo, b.vxoexp, b.vxoexp2
from retdat a left join vxomonth b 
on a.rankdate=b.monthend;
quit;

proc sql;
create table retdat 
as select a.*, b.vrp, b.evrp, b.vrp-b.evrp as eml
from retdat a left join mydata.vrp b 
on a.rankdate=b.monthenddate;
quit;


  proc sort data=retdat; by port rankdate; run;
     proc model data=retdat(where=('1jan1993'd<rankdate<'1jan2020'd));
			   by port;
			   instruments vxo;
			    ret=b0+b1*vxo;
			   fit ret/ gmm kernel=QS;
			   ods output ParameterEstimates=estimates1  ;
		run; quit;


