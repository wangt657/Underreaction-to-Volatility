libname storage '/scratch/ou/wangtong';


options sasautos=('/wrds/wrdsmacros/', SASAUTOS) MAUTOSOURCE;
%crspmerge(s=d,start=1jan1993,end=31Dec2021,sfvars=permno date shrout cfacshr,
sevars=exchcd shrcd,filters=exchcd in (1 2 3) and shrcd in (10 11));


data oibdata1 oibdata2 oibdata3;
set storage.oibimpact;
where not missing(permno);
if period=1 then output oibdata1;
if period=2 then output oibdata2;
if period=3 then output oibdata3;
run;

proc sql;
create table dniob
as select a.permno,a.date,a.shrout,a.cfacshr,  b.sum_ibuysize/a.shrout as buym, b.sum_isellsize/a.shrout as sellm,
b.sum_ibuysize*a.cfacshr as buymadj,
b.sum_isellsize*a.cfacshr as sellmadj
from crsp_d(keep=permno date shrout cfacshr) a left join oibdata1 b 
on a.permno=b.permno
and a.date=b.date;

create table dniob
as select a.*, b.sum_ibuysize/a.shrout as buym2, b.sum_isellsize/a.shrout as sellm2,
b.sum_ibuysize*a.cfacshr as buym2adj,
b.sum_isellsize*a.cfacshr as sellm2adj
from dniob a left join oibdata2 b 
on a.permno=b.permno
and a.date=b.date;

create table dniob
as select distinct a.*, 
b.sum_ibuysize/a.shrout as buyday, b.sum_isellsize/a.shrout as sellday,
b.sum_ibuysize*a.cfacshr as buydayadj,
b.sum_isellsize*a.cfacshr as selldayadj
from dniob a left join oibdata3 b 
on a.permno=b.permno
and a.date=b.date;
quit;


data dniob;
set dniob;

if missing(buyday) then buyday=0;
if missing(sellday) then sellday=0;
if missing(buydayadj) then buydayadj=0;
if missing(selldayadj) then selldayadj=0;

if missing(buym) then buym=0;
if missing(sellm) then sellm=0;
if missing(sellmadj) then sellmadj=0;
if missing(buymadj) then buymadj=0;

if missing(buym2) then buym2=0;
if missing(sellm2) then sellm2=0;
if missing(sellm2adj) then sellm2adj=0;
if missing(buym2adj) then buym2adj=0;

netmadj=sum(buymadj,buym2adj, -sellmadj, -sellm2adj);
netdayadj=sum(buydayadj,-selldayadj);

stom=sum(buym,-sellm,buym2,-sellm2);
stom2=sum(buym2,-sellm2);
stoday=sum(buyday,-sellday);

noibm=sum(stom,stom2)/sum(buym,sellm,buym2,sellm2);
noibm2=stom2/sum(buym2,sellm2);
noibday=stoday/sum(buyday,sellday);
noib=sum(stom,stom2,stoday)/sum(buym,sellm,buym2,sellm2,buyday,sellday);
 
qend=intnx('qtr',date,0,'E'); 
drop buym sellm buym2 sellm2 buyday sellday;
run;


proc sort data=dniob; by permno qend; run;
proc means data=dniob noprint; by permno qend; 
output out=storage.dnoibq sum(stom)=stom sum(stoday)=stoday 
mean(noibm)=noibm mean(noibday)=noibday sum(netmadj)=netmadj sum(netdayadj)=netdayadj; run;



proc sql;
create table vixfactor
as select *, intnx('qtr',futdate,0,'E') as rankdate
from storage.vixfactorday1;
quit;

proc reg data=vixfactor noprint;
by rankdate;
model dvix=mktrf;
output out=vixres
r=dvixres;
run;

proc sql;
create table dniob 
as select a.*, b.dvixres
from dniob a left join vixres b 
on a.date=b.futdate;
quit;


proc sort data=dniob; by permno qend; run;
proc means data=dniob(where=(dvixres>0)) noprint; by permno qend; 
output out=storage.dnoibqp mean(stom)=stom mean(stoday)=stoday 
 mean(netmadj)=netmadj mean(netdayadj)=netdayadj; run;
 
 proc means data=dniob(where=(dvixres<=0)) noprint; by permno qend; 
output out=storage.dnoibqn mean(stom)=stom mean(stoday)=stoday 
 mean(netmadj)=netmadj mean(netdayadj)=netdayadj; run;
















