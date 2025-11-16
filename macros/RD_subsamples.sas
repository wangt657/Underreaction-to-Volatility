data storage.vixbeta3; set storage.vixbeta2;  if missing(rd) then rd=0; run;

%postform_portbeta(Day,vixholdbeta,keepport=1,portname=vixportd,START=1jan1986,END=31dec2022, filters=meone>me_p20 and filterprc>5 and rd=0, betadata=vixbeta3);
%postform_portbeta(Day,vix3fholdbeta,betaname=vixbeta3f, betaname2=coskew, factornum=3,keepport=1, portname=vix3fportd,START=1jan1986,END=31dec2022, filters=meone>me_p20 and filterprc>5 and rd=0, betadata=vixbeta3);
%postform_portbeta(Day,cosk3fholdbeta,betaname=coskew, betaname2=vixbeta3f, factorname1=mktsqr, factorname2=dvix, factornum=3,keepport=1, portname=cosk3fportd,START=1jan1986,END=31dec2022, filters=meone>me_p20 and filterprc>5 and rd=0, betadata=vixbeta3);


data holdbeta(where=(paraname not in ("Up beta" "Down beta")));
set storage.vixholdbetaday
storage.vix3fholdbetaday
storage.cosk3fholdbetaday;
drop _name_;
run;


%portrettable(vixbeta, vixbeta3, storage.vixout, ng=5, keepportret=1, portretname=vixportm, 
begindate='1Jan1986'd,enddate='31Dec2022'd, datafilter=filterprc>5 and meone>me_p20 and rd=0,  
betalist=vixbeta  mktbeta ,longterm=6, charnw=1);

%portrettable(vixbeta3f, vixbeta3, storage.coskout1, ng=5, keepportret=1, portretname=vix3fportm, 
begindate='1Jan1986'd,enddate='31Dec2022'd, datafilter=filterprc>5 and meone>me_p20 and rd=0,  
betalist=vixbeta3f coskew mktbeta3f ,longterm=6, charnw=1);

%portrettable(coskew, vixbeta3, storage.coskout2, ng=5, keepportret=1, portretname=cosk3fportm, 
begindate='1Jan1986'd,enddate='31Dec2022'd, datafilter=filterprc>5 and meone>me_p20 and rd=0,  
betalist=vixbeta3f coskew mktbeta3f ,longterm=6, charnw=1);


%vixportsubperiod(vixportm1, vixportd, vixportbyvix);
%vixportsubperiod(vix3fportm1, vix3fportd, vix3fportbyvix);
%vixportsubperiod(cosk3fportm1, cosk3fportd, cosk3fportbyvix);

data vixbyvixday;
merge storage.vixportbyvixd(keep=vixr ret rethdg stradret) 
storage.vix3fportbyvixd(keep=vixr ret rethdg  rename=(ret=v3ret rethdg=v3hdg)) 
storage.cosk3fportbyvixd(keep=vixr ret rethdg rename=(ret=c3ret rethdg=c3hdg));
run;

data vixbyvixm;
merge storage.vixportbyvixm(keep=vixr ret rethdg stradret vsret) 
storage.vix3fportbyvixm(keep=vixr ret rethdg  rename=(ret=v3ret rethdg=v3hdg)) 
storage.cosk3fportbyvixm(keep=vixr ret rethdg rename=(ret=c3ret rethdg=c3hdg));
run;

proc export data=vixbyvixday outfile="&workpath/tables/update2024/All Exchanges/TABLE2_PANEL_B_lowRD.xlsx" dbms=xlsx replace; run;
proc export data=vixbyvixm outfile="&workpath/tables/update2024/All Exchanges/TABLE2_PANEL_C_lowRD.xlsx" dbms=xlsx replace; run;


proc sql;
create table storage.vixbetadncrsp
as select a.*, b.rd
from storage.vixbetadncrsp a left join storage.vixbeta3 b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;


%vixbetadnport(1993,2022, myfilter=meone>me_p20 and rd=0);


proc export data=storage.vixoutdn outfile="&workpath/tables/update2024/All Exchanges/TABLE3_PANEL_A_lowRD.xlsx" dbms=xlsx replace; run;
proc export data=storage.dnbyvix outfile="&workpath/tables/update2024/All Exchanges/TABLE3_PANEL_B_lowRD.xlsx" dbms=xlsx replace; run;

proc sql;
create table storage.vixbeta
as select distinct a.*, b.rd
from storage.vixbeta a left join storage.vixbeta3 b 
on a.permno=b.permno
and a.rankdate=b.rankdate;
quit;

%asymvixbetas(1986, 2022, myfilter=meone>me_p20 and rd=0);

proc export data=storage.asymport outfile="&workpath/tables/update2024/All Exchanges/TABLE4_PANEL_A_lowRD.xlsx" dbms=xlsx replace; run;
proc export data=storage.asymbyvix outfile="&workpath/tables/update2024/All Exchanges/TABLE4_PANEL_B_lowRD.xlsx" dbms=xlsx replace; run;




%include "&workpath/macros/test_hypothesis_timeseries.sas";

%test_hypothesis_timeseries(storage.vixportm1, windown=12, nw=18, scalebyvar=1, myfilter=meone>me_p20 and rd=0);
proc export data=storage.roll12 outfile="&workpath/tables/update2024/All Exchanges/TABLE6_PANEL_B_lowRD.xlsx" dbms=xlsx replace; run;
%test_hypothesis_timeseries(storage.vixportm1, windown=12, nw=18, scalebyvar=0, myfilter=meone>me_p20 and rd=0);
proc export data=storage.roll12 outfile="&workpath/tables/update2024/All Exchanges/TABLE6_PANEL_A_lowRD.xlsx" dbms=xlsx replace; run;
proc export data=alphabysign outfile="&workpath/tables/update2024/All Exchanges/TABLE6_PANEL_C_lowRD.xlsx" dbms=xlsx replace; run;


