%macro create_bayesian_data;
     
%postform_portbeta(Day,vixholdbeta,keepport=1,betadata=vixbetaallstk, portname=vixportd,START=1jan&g_beginyear,
      END=31dec&g_endyear, filters=shrcd in (10 11), dsffilters=shrcd in (10 11)); 
 
proc sql;
create table vixportd
as select a.*, (b.stradret-a.rf) as stradret
from storage.vixportd(where=(port="port5_1")) a left join STORAGE.DAILYSTRADDLE b 
on a.futdate=b.date;
quit;

proc sql;
create table vixportd
as select a.*, (b.stradret-a.rf) as ostradret
from vixportd a left join storage.oexoptions b 
on a.futdate=b.date;
quit;

proc sql;
create table vixportd
as select a.*, b.hml as hml, b.smb as smb, b.umd as umd, b.rmw as rmw, b.cma as cma,
 b.mktrf as mkt2
from vixportd a left join ff.fivefactors_daily b 
on a.futdate=b.date;
quit;

data vixportd; set vixportd; ret=ret/100; run;


proc reg data=vixportd(where=('31Dec2000'd>date>'1jan1986'd )) outest=stockparapre noprint;
model ret=mktrf;
output out=retrespre residual=retres;
run;
proc reg data=vixportd(where=('31Dec2000'd>date>'1jan1986'd)) noprint;
model dvix=mktrf;
output out=dvixrespre residual=dvixres;
run;
proc reg data=vixportd(where=('31Dec2000'd>date>'1jan1986'd)) outest=oexpara noprint;
model ostradret=mktrf;
output out=ostradretres residual=stradretres;
run;


proc reg data=vixportd(where=(date>'1jan1996'd and stradret^=.)) outest=stockpara noprint;
model ret=mktrf;
output out=retres residual=retres;
run;
proc reg data=vixportd(where=(date>'1jan1996'd and stradret^=.)) outest=spxpara noprint;
model stradret=mktrf;
output out=stradretres residual=stradretres;
run;
proc reg data=vixportd(where=(date>'1jan1996'd and stradret^=.)) noprint;
model dvix=mktrf;
output out=dvixres residual=dvixres;
run;

data allres;
merge retres(keep=futdate retres) stradretres(keep=futdate stradretres) dvixres(keep=futdate dvixres);
by futdate;
run;

data allres; 
set allres;
if _n_=1 then set stockpara(keep=intercept);
retres=retres+intercept;
drop intercept;
run;
data allres; 
set allres;
if _n_=1 then set spxpara(keep=intercept);
stradretres=stradretres+intercept;
drop intercept;
run;

proc sql;
create table allres1
as select a.*,b.rf, (a.stradretres)*.0212 as stradresscaled
from allres a left join vixportd b 
on a.futdate=b.futdate;
quit;



data allrespre;
merge retrespre(keep=futdate retres ret mktrf hml smb umd) 
 ostradretres(keep=futdate stradretres) dvixrespre(keep=futdate dvixres dvix);
by futdate;
run;

data allrespre; 
set allrespre;
if _n_=1 then set stockparapre(keep=intercept);
retres=retres+intercept;
drop intercept;
run;
data allrespre; 
set allrespre;
if _n_=1 then set oexpara(keep=intercept);
stradretres=stradretres+intercept;
drop intercept;
run;


proc sql;
create table storage.bayesianinputahxz
as select a.*,b.rf,  (a.stradretres)*.0212 as stradresscaled, b.stradret*0.0212 as stradretscaled
from allrespre a left join vixportd b 
on a.futdate=b.futdate;
quit;



proc reg data=vixportd(where=(date>'1jan1996'd and stradret^=.)) outest=stockpara noprint;
model ret=mktrf hml smb umd;
output out=retres residual=retres;
run;
proc reg data=vixportd(where=(date>'1jan1996'd and stradret^=.)) outest=spxpara noprint;
model stradret=mktrf hml smb umd;
output out=stradretres residual=stradretres;
run;
proc reg data=vixportd(where=(date>'1jan1996'd and stradret^=.)) noprint;
model dvix=mktrf hml smb umd;
output out=dvixres residual=dvixres;
run;

data allres;
merge retres(keep=futdate retres ret mktrf hml smb umd) stradretres(keep=futdate stradretres stradret)
 dvixres(keep=futdate dvixres dvix);
by futdate;
run;

data allres; 
set allres;
if _n_=1 then set stockpara(keep=intercept);
retres=retres+intercept;
drop intercept;
run;
data allres; 
set allres;
if _n_=1 then set spxpara(keep=intercept);
stradretres=stradretres+intercept;
drop intercept;
run;

proc sql;
create table allres
as select a.*,b.rf, (a.stradretres)*.0212 as stradresscaled, a.stradret*0.0212 as stradretscaled
from allres a left join vixportd b 
on a.futdate=b.futdate;
quit;

proc sql;
create table storage.bayesianinput
as select a.*, b.retres as retres1, b.stradresscaled as stradresscaled1, b.dvixres as dvixres1
from allres a left join allres1 b 
on a.futdate=b.futdate;
quit;

data storage.bayesianinput; set storage.bayesianinput; format futdate yymmdd10.; run;

proc export data=storage.bayesianinput(keep=futdate retres1 stradresscaled1 dvixres1 retres stradretscaled stradresscaled dvixres dvix ret mktrf smb hml umd) 
outfile="&workpath/Python/Output/Bayesian_Data.csv" dbms=csv replace; run;

proc export data=storage.bayesianinputahxz(keep=futdate retres dvixres dvix ret stradretscaled stradresscaled mktrf smb hml umd) 
outfile="&workpath/Python/Output/Bayesian_Data_AHXZ.csv" dbms=csv replace; run;

%mend;

