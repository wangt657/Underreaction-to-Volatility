%macro sentiment_ts;


%portrettable(vixbeta, vixbeta, storage.vixout, ng=5, keepportret=1, portretname=vixportm, 
begindate='1jan1986'd,enddate='30nov2022'd, datafilter=filterprc>5 and meone>me_p20 ,  
betalist=vixbeta  mktbeta ,longterm=6, charnw=1);

proc sql;
create table tmp
as select a.*, b.sent_orth
from storage.vixportm1 a left join storage.bwsentiment b 
on a.rankdate=b.monthenddate;
quit;

proc sql;
create table tmp
as select a.*, b.dp, b.tms, b.dfy
from tmp a left join STORAGE.GWPREDICTORSMONTHLY b 
on a.rankdate=b.monthenddate;quit;

proc sql;
create table sentts
as select a.*, b.cay
from tmp a left join storage.gwpredictorsqtr b 
on intck('month',b.qenddate,a.rankdate) in (0 1 2);
quit;


%portrettable(vixbeta, vixbeta, storage.vixout, ng=5, keepportret=1, portretname=vixportm, 
begindate='1jun1986'd,enddate='30nov2022'd, datafilter=filterprc>5 and meone>me_p20 ,  
betalist=vixbeta  mktbeta ,longterm=6, charnw=1);


proc sql;
create table sentts
as select a.*, b.ret as ret6
from sentts a left join storage.vixportm12 b 
on a.port=b.port
and a.rankdate=b.rankdate;
quit;


%portrettable(vixbeta, vixbeta, storage.vixout, ng=5, keepportret=1, portretname=vixportm, 
begindate='1dec1986'd,enddate='30nov2022'd, datafilter=filterprc>5 and meone>me_p20 ,  
betalist=vixbeta  mktbeta ,longterm=12, charnw=1);


proc sql;
create table sentts
as select a.*, b.ret as ret12
from sentts a left join storage.vixportm12 b 
on a.port=b.port
and a.rankdate=b.rankdate;
quit;

proc sort data=sentts; by port rankdate; run;
data sentts; set sentts; format rankdate yymmdd10.; run;
proc export data=sentts(keep=rankdate port ret ret6 sent_orth dp tms dfy cay) 
outfile="&workpath/tables/update2024/sentimentts.csv" dbms=csv replace; run;


proc sql;
create table sentts 
as select a.*, b.ret as lagret, b.ret6 as lagret6
from sentts a left join sentts b 
on a.port=b.port
and intck('month', b.rankdate, a.rankdate)=1;
quit;

proc sort data=sentts(where=(port="port5_1")); by port rankdate; run;


%regression(sentts, ret, sent_orth dp tms dfy cay, outname=outest1, star=1, nwqs=1);

%regression(sentts, ret6, sent_orth dp tms dfy cay, outname=outest6, star=1, nwqs=1);

%regression(sentts, ret12, sent_orth dp tms dfy cay, outname=outest12, star=1, nwqs=1);




%portrettable(vixbetapos, vixbeta, vixposout, ng=5, keepportret=1, portretname=posvixportm,
begindate="1Jan1986"d,enddate="30nov2022"d, datafilter=filterprc>5 and meone>me_p20 and pnum>=5 and nnum>=5,  
betalist=vixbeta,longterm=6, doublesort=1, dsvar=vixbetaneg, nds=5);


proc sql;
create table tmp
as select a.*, b.sent_orth
from storage.posvixportmds1 a left join storage.bwsentiment b 
on a.rankdate=b.monthenddate;
quit;

proc sql;
create table tmp
as select a.*, b.dp, b.tms, b.dfy
from tmp a left join STORAGE.GWPREDICTORSMONTHLY b 
on a.rankdate=b.monthenddate;quit;

proc sql;
create table sentts
as select a.*, b.cay
from tmp a left join storage.gwpredictorsqtr b 
on intck('month',b.qenddate,a.rankdate) in (0 1 2);
quit;


%portrettable(vixbetapos, vixbeta, vixposout, ng=5, keepportret=1, portretname=posvixportm,
begindate="1Jun1986"d,enddate="30nov2022"d, datafilter=filterprc>5 and meone>me_p20 and pnum>=5 and nnum>=5,  
betalist=vixbeta,longterm=6, doublesort=1, dsvar=vixbetaneg, nds=5);

proc sql;
create table sentts
as select a.*, b.ret as ret6
from sentts a left join storage.posvixportmds12 b 
on a.port=b.port
and a.rankdate=b.rankdate;
quit;


%portrettable(vixbetapos, vixbeta, vixposout, ng=5, keepportret=1, portretname=posvixportm,
begindate="1dec1986"d,enddate="30nov2022"d, datafilter=filterprc>5 and meone>me_p20 and pnum>=5 and nnum>=5,  
betalist=vixbeta,longterm=12, doublesort=1, dsvar=vixbetaneg, nds=5);


proc sql;
create table sentts
as select a.*, b.ret as ret12
from sentts a left join storage.posvixportmds12 b 
on a.port=b.port
and a.rankdate=b.rankdate;
quit;


proc sort data=sentts; by port rankdate; run;
data sentts; set sentts; format rankdate yymmdd10.; run;
proc export data=sentts(keep=rankdate port ret ret6 sent_orth dp tms dfy cay) 
outfile="&workpath/tables/update2024/sentimenttspos.csv" dbms=csv replace; run;


proc sql;
create table sentts 
as select a.*, b.ret as lagret, b.ret6 as lagret6
from sentts a left join sentts b 
on a.port=b.port
and intck('month', b.rankdate, a.rankdate)=1;
quit;

proc sort data=sentts(where=(port="port5_1")); by port rankdate; run;


%regression(sentts, ret, lagret sent_orth dp tms dfy cay, outname=outestpos1, star=1, nwqs=1);

%regression(sentts, ret6, sent_orth dp tms dfy cay, outname=outestpos6, star=1, nwqs=1);

%regression(sentts, ret12,  sent_orth dp tms dfy cay, outname=outestpos12, star=1, nwqs=1);






%portrettable(vixbetaneg, vixbeta, vixposout, ng=5, keepportret=1, portretname=negvixportm,
begindate="1Jan1986"d,enddate="30nov2022"d, datafilter=filterprc>5 and meone>me_p20 and pnum>=5 and nnum>=5,  
betalist=vixbeta,longterm=12, doublesort=1, dsvar=vixbetapos, nds=5);


proc sql;
create table tmp
as select a.*, b.sent_orth
from storage.negvixportmds1 a left join storage.bwsentiment b 
on a.rankdate=b.monthenddate;
quit;

proc sql;
create table tmp
as select a.*, b.dp, b.tms, b.dfy
from tmp a left join STORAGE.GWPREDICTORSMONTHLY b 
on a.rankdate=b.monthenddate;quit;

proc sql;
create table tmp
as select a.*, b.cay
from tmp a left join storage.gwpredictorsqtr b 
on intck('month',b.qenddate,a.rankdate) in (0 1 2);
quit;

proc sql;
create table tmp
as select a.*, b.ret as ret6
from tmp a left join storage.negvixportmds12 b 
on a.port=b.port
and a.rankdate=b.rankdate;
quit;

proc sort data=tmp; by port rankdate; run;
data tmp; set tmp; format rankdate yymmdd10.; run;
proc export data=tmp(keep=rankdate port ret ret6 sent_orth dp tms dfy cay) 
outfile="&workpath/tables/update2024/sentimenttsneg.csv" dbms=csv replace; run;


proc sql;
create table sentts 
as select a.*, b.ret as lagret, b.ret6 as lagret6
from tmp a left join tmp b 
on a.port=b.port
and intck('month', b.rankdate, a.rankdate)=1;
quit;

proc sort data=sentts(where=(port="port5_1")); by port rankdate; run;


%regression(sentts, ret, sent_orth dp tms dfy cay, outname=outestneg1, star=1, nwqs=1);

%regression(sentts, ret6, sent_orth dp tms dfy cay, outname=outestneg6, star=1, nwqs=1);



data storage.sentimenttscoef;
merge outest1 outest6(rename=(coef=coef6)) outestpos1(rename=(coef=coefpos)) 
outestpos6(rename=(coef=coefpos6)) outestneg1(rename=(coef=coefneg)) outestneg6(rename=(coef=coefneg6));
run;


%mend;
