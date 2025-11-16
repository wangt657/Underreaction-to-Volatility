proc sql;
create table  vixfactor
as select a.*, b.custgamma as custgammal, b.custvega as custvegal
from storage.vixfactorday1 a left join storage.cboegammalong b
on a.futdate=b.quote_date;
quit; 

proc sql;
create table  vixfactor
as select a.*, b.custgamma as custgammas, b.custvega as custvegas
from vixfactor a left join storage.cboegammashort b
on a.futdate=b.quote_date;
quit; 

data vixfactor; set vixfactor;
lsgamma=custgammas/abs(custgammal);
lsvega=custvegas/abs(custvegal);
run;

proc reg data=vixfactor noprint;
model dvix=mktrf;
output out=vixres
r=dvixres;
run;

proc reg data=vixres; 
model dvixres=lsgamma;
run; 

proc sgplot data=vixfactor;
series x=futdate y=lsgamma;
run;