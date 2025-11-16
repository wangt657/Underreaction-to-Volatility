%macro addvarstovixbeta;
/*
proc sql;
create table storage.vixbeta
as select distinct a.*, b.dimbeta
from storage.vixbeta a left join storage.dimsonbeta b 
on a.permno=b.permno
and intck('month',b.rankdate,a.rankdate)=1;
quit;
*/

proc sql;
create table storage.vixbeta
as select distinct a.*, b.tomktbeta as dtomkt, b.tovixbeta as dtovix
from storage.vixbeta a left join storage.toreg b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;

/*
proc sql;
create table storage.vixbeta
as select distinct a.*, b.beta as dimbeta, b.ivol as welchivol
from storage.vixbeta a left join storage.welchidiovol b 
on a.permno=b.permno
and intck('month',b.rankdate,a.rankdate)=1;
quit;
*/
proc sql;
create table storage.vixbeta
as select distinct a.*, b.ivol
from storage.vixbeta a left join storage.ivol b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;

%mend;