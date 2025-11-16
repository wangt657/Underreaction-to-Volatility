%macro crs_regressions;

proc sql;
create table crsdata
as select a.*, b.compme, b.me20, b.rankdate, b.vixbeta, b.vixbetapos,
 b.vixbetaneg
from storage.underfmdata a left join 
storage.vixbetaallstk(keep=permno rankdate vixbeta vixbetapos vixbetaneg compme me20) b 
on a.permno=b.permno
and intck('month',b.rankdate,a.monthend)=1;
quit;

/*
proc sql;
create table crsdata
as select a.*, b.dvixday*100 as dvixday, b.dvixnight*100 as dvixnight
from crsdata a left join storage.vixbetadncrsp b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;

proc sql;
create table crsdata
as select a.*, b.max1
from crsdata a left join storage.max b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;

proc sql;
create table crsdata
as select a.*, b.skewpred
from crsdata a left join storage.skewpred b 
on a.permno=b.permno
and a.rankdate=b.monthend;
quit;
*/

proc sort data=crsdata nodupkey; by permno monthend; run;
data crsdata; set crsdata; filterprc=prc; ret=ret*100; run;


%winsor(crsdata, crsdatawin, monthend, vixbeta  vixbetapos vixbetaneg
 op gp inv acc ni beme mktbeta ivol  mom str nmom me prc to compme,
 winsor, 1 99);

data crsdatawin; set crsdatawin; 
vixmktbeta=vixbeta*mktbeta;
logme=log(me);
run;
 
%crsreg(crsdatawin, ret, monthend, vixbeta3f coskew, 
 asymcrs1, 3, 0 1 2, me, me^=. and filterprc>5 and exchcd^=3 and vixbetapos^=. and beme>0, 3, enddate='31dec2020'd, begindate='1feb1993'd, nedf=497, showstar=1, digit=3, weightvar=me);

%crsreg(crsdatawin, ret, monthend, vixbeta3f coskew, 
 asymcrs2, 3, 0 1 2, me, me^=. and filterprc>5 and exchcd^=3 and dvixday^=. and beme>0, 3, enddate='31dec2020'd, begindate='1feb1993'd, nedf=497, showstar=1, digit=3,weightvar=me,  weighted=1);

%crsreg(crsdatawin, ret, monthend, vixbeta3f coskew gp inv acc ni beme mktbeta ivol max1 mom str me prc to, 
 asymcrs3, 3, 0 1 2, me, me^=. and filterprc>5 and exchcd^=3 and vixbetapos^=. and beme>0, 3, enddate='31dec2020'd, begindate='1feb1993'd, nedf=484, showstar=1, digit=3, weightvar=me);

%crsreg(crsdatawin, ret, monthend, vixbeta3f coskew gp inv acc ni beme mktbeta ivol max1 mom str me prc to, 
 asymcrs4, 3, 0 1 2, me, me^=. and filterprc>5 and exchcd^=3 and dvixday^=. and beme>0, 3, enddate='31dec2020'd, begindate='1feb1993'd, nedf=484, showstar=1, digit=3,weightvar=me,  weighted=1);


%crsreg(crsdatawin, ret, monthend, vixbetapos vixbetaneg, 
 asymcrs5, 3, 0 1 2, me, me^=. and filterprc>5 and exchcd^=3 and vixbetapos^=. and beme>0 and pnum>=5 and nnum>=5, 3, enddate='31dec2020'd, begindate='1feb1993'd, nedf=497, showstar=1, digit=3, weightvar=me);

%crsreg(crsdatawin, ret, monthend, vixbetapos vixbetaneg, 
 asymcrs6, 3, 0 1 2, me, me^=. and filterprc>5 and exchcd^=3 and dvixday^=. and beme>0 and pnum>=5 and nnum>=5, 3, enddate='31dec2020'd, begindate='1feb1993'd, nedf=497, showstar=1, digit=3,weightvar=me,  weighted=1);

%crsreg(crsdatawin, ret, monthend, vixbetapos vixbetaneg gp inv acc ni beme mktbeta ivol max1 mom str me prc to, 
 asymcrs7, 3, 0 1 2, me, me^=. and filterprc>5 and exchcd^=3 and vixbetapos^=. and beme>0 and pnum>=5 and nnum>=5, 3, enddate='31dec2020'd, begindate='1feb1993'd, nedf=484, showstar=1, digit=3, weightvar=me);

%crsreg(crsdatawin, ret, monthend, vixbetapos vixbetaneg gp inv acc ni beme mktbeta ivol max1 mom str me prc to, 
 asymcrs8, 3, 0 1 2, me, me^=. and filterprc>5 and exchcd^=3 and dvixday^=. and beme>0 and pnum>=5 and nnum>=5, 3, enddate='31dec2020'd, begindate='1feb1993'd, nedf=484, showstar=1, digit=3,weightvar=me,  weighted=1);


%crsreg(crsdatawin, ret, monthend, dvixday dvixnight, 
 asymcrs9, 3, 0 1 2, me, me^=. and filterprc>5 and exchcd^=3 and vixbetapos^=. and beme>0, 3, enddate='31dec2020'd, begindate='1feb1993'd, nedf=497, showstar=1, digit=3, weightvar=me);

%crsreg(crsdatawin, ret, monthend, dvixday dvixnight, 
 asymcrs10, 3, 0 1 2, me, me^=. and filterprc>5 and exchcd^=3 and dvixday^=. and beme>0, 3, enddate='31dec2020'd, begindate='1feb1993'd, nedf=497, showstar=1, digit=3,weightvar=me,  weighted=1);

%crsreg(crsdatawin, ret, monthend, dvixday dvixnight gp inv acc ni beme mktbeta ivol max1 mom str me prc to, 
 asymcrs11, 3, 0 1 2, me, me^=. and filterprc>5 and exchcd^=3 and vixbetapos^=. and beme>0, 3, enddate='31dec2020'd, begindate='1feb1993'd, nedf=484, showstar=1, digit=3, weightvar=me);

%crsreg(crsdatawin, ret, monthend, dvixday dvixnight gp inv acc ni beme mktbeta ivol max1 mom str me prc to, 
 asymcrs12, 3, 0 1 2, me, me^=. and filterprc>5 and exchcd^=3 and dvixday^=. and beme>0, 3, enddate='31dec2020'd, begindate='1feb1993'd, nedf=484, showstar=1, digit=3,weightvar=me,  weighted=1);



          proc sort data=estasymcrs1(where=(ind^=100 and (paraname^="_adjrsq_" or _name_="PARAM"))); by ind _name_; run;
          proc sort data=estasymcrs2(where=(ind^=100 and (paraname^="_adjrsq_" or _name_="PARAM"))); by ind _name_; run;
          proc sort data=estasymcrs3(where=(ind^=100 and (paraname^="_adjrsq_" or _name_="PARAM"))); by ind _name_; run;
          proc sort data=estasymcrs4(where=(ind^=100 and (paraname^="_adjrsq_" or _name_="PARAM"))); by ind _name_; run;
          proc sort data=estasymcrs5(where=(ind^=100 and (paraname^="_adjrsq_" or _name_="PARAM"))); by ind _name_; run;
          proc sort data=estasymcrs6(where=(ind^=100 and (paraname^="_adjrsq_" or _name_="PARAM"))); by ind _name_; run;       
          proc sort data=estasymcrs7(where=(ind^=100 and (paraname^="_adjrsq_" or _name_="PARAM"))); by ind _name_; run;
          proc sort data=estasymcrs8(where=(ind^=100 and (paraname^="_adjrsq_" or _name_="PARAM"))); by ind _name_; run;
          proc sort data=estasymcrs9(where=(ind^=100 and (paraname^="_adjrsq_" or _name_="PARAM"))); by ind _name_; run;
          proc sort data=estasymcrs10(where=(ind^=100 and (paraname^="_adjrsq_" or _name_="PARAM"))); by ind _name_; run;
          proc sort data=estasymcrs11(where=(ind^=100 and (paraname^="_adjrsq_" or _name_="PARAM"))); by ind _name_; run;
          proc sort data=estasymcrs12(where=(ind^=100 and (paraname^="_adjrsq_" or _name_="PARAM"))); by ind _name_; run;
            
 
          data storage.fullcrstable; 
          merge 
          estasymcrs1(rename=(coef=coef1)) 
          estasymcrs2(rename=(coef=coef2))
          estasymcrs3(rename=(coef=coef3))
          estasymcrs4(rename=(coef=coef4))
          estasymcrs5(rename=(coef=coef5))
          estasymcrs6(rename=(coef=coef6)) 
          estasymcrs7(rename=(coef=coef7)) 
          estasymcrs8(rename=(coef=coef8))
          estasymcrs9(rename=(coef=coef9))
          estasymcrs10(rename=(coef=coef10))
          estasymcrs11(rename=(coef=coef11))
          estasymcrs12(rename=(coef=coef12))
          ;
          run;
   
PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;
PROC DATASETS LIB=work NOlist MEMTYPE=view kill;RUN; QUIT;
                 
          
%mend;

