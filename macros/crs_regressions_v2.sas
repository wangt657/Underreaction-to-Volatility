%macro crs_regressions;

proc sql;
create table crsdata
as select a.*, b.compme, b.me20, b.shrcd1, b.shrcd2, log(a.me) as logme, b.rankdate, b.vixbeta, b.vixbetapos,
 b.vixbetaneg
from storage.underfmdata a left join 
storage.vixbetaallstk(keep=permno rankdate vixbeta vixbetapos vixbetaneg shrcd1 shrcd2 compme me20) b 
on a.permno=b.permno
and b.rankdate=a.lagmonthend;
quit;


proc sort data=crsdata nodupkey; by permno monthend; run;
data crsdata; set crsdata; filterprc=prc; ret=ret*100; run;


%winsor(crsdata, crsdatawin, monthend, vixbeta  vixbetapos vixbetaneg
 op gp inv acc ni beme mktbeta ivol  mom str me prc to logme dimbeta compme eg roe,
 winsor, 1 99);


%crsreg(crsdatawin, ret, monthend, vixbetapos vixbetaneg , 
 asymcrs1, 3, 0 1 2, me, me^=. and filterprc>1 and shrcd in (10 11) and beme>0 and compme>me20, 3, begindate='1jan2001'd, enddate='31dec2022'd, nedf=497, showstar=1, digit=3, weightvar=me, weighted=0);

%crsreg(crsdatawin, ret, monthend, vixbetapos vixbetaneg ivol mom str me prc to dimbeta gp inv acc ni beme , 
 asymcrs2, 3, 0 1 2, me, me^=. and filterprc>1 and shrcd in (10 11) and beme>0 and compme>me20, 3, begindate='1jan2001'd, enddate='31dec2022'd, nedf=497, showstar=1, digit=3, weightvar=me, weighted=0);

%crsreg(crsdatawin, ret, monthend, vixbetapos vixbetaneg , 
 asymcrs3, 3, 0 1 2, me, me^=. and filterprc>1 and shrcd in (10 11) and beme>0 and compme>me20 and exchcd^=3, 3, begindate='1jan2001'd, enddate='31dec2022'd, nedf=497, showstar=1, digit=3, weightvar=me, weighted=0);

%crsreg(crsdatawin, ret, monthend, vixbetapos vixbetaneg ivol mom str me prc to dimbeta gp inv acc ni beme, 
 asymcrs4, 3, 0 1 2, me, me^=. and filterprc>1 and shrcd in (10 11) and beme>0 and compme>me20 and exchcd^=3, 3, begindate='1jan2001'd, enddate='31dec2022'd, nedf=497, showstar=1, digit=3, weightvar=me, weighted=0);


          proc sort data=estasymcrs1(where=(ind^=100 and (paraname^="_adjrsq_" or _name_="PARAM"))); by ind _name_; run;
          proc sort data=estasymcrs2(where=(ind^=100 and (paraname^="_adjrsq_" or _name_="PARAM"))); by ind _name_; run;
          proc sort data=estasymcrs3(where=(ind^=100 and (paraname^="_adjrsq_" or _name_="PARAM"))); by ind _name_; run;
          proc sort data=estasymcrs4(where=(ind^=100 and (paraname^="_adjrsq_" or _name_="PARAM"))); by ind _name_; run;
       
            
          data storage.fullcrstable; 
          merge 
          estasymcrs1(rename=(coef=coef1)) 
          estasymcrs2(rename=(coef=coef2))
          estasymcrs3(rename=(coef=coef3))
          estasymcrs4(rename=(coef=coef4))
         
          ;
          run;
   
PROC DATASETS LIB=work NOlist MEMTYPE=data kill;RUN; QUIT;
PROC DATASETS LIB=work NOlist MEMTYPE=view kill;RUN; QUIT;
                 
          
%mend;

