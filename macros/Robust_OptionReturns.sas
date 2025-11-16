%tspredict(storage.vixportm1, optret=vsret);

proc export data=storage.Model2 outfile="&workpath/tables/TABLEO3A.xlsx" dbms=xlsx replace; run;
proc export data=storage.Model4 outfile="&workpath/tables/TABLEO3B.xlsx" dbms=xlsx replace; run;


%tspredict(storage.vixportm1,optret=stradret);
data storage.stradreg; set storage.vsreg; run;
%tspredict(storage.vixportm1,optret=stradret,rvrange=0);
data storage.stradreglowrv; set storage.vsreg; run;
%tspredict(storage.vixportm1,optret=stradret,rvrange=1);
data storage.stradreghighrv; set storage.vsreg; run;

proc export data=storage.stradreg outfile="&workpath/tables/TABLEO3C.xlsx" dbms=xlsx replace; run;
proc export data=storage.stradreglowrv outfile="&workpath/tables/TABLEO3D.xlsx" dbms=xlsx replace; run;
proc export data=storage.stradreghighrv outfile="&workpath/tables/TABLEO3E.xlsx" dbms=xlsx replace; run;


%tspredict(storage.posvixportm1);
proc export data=storage.Model1 outfile="&workpath/tables/TABLEO3F.xlsx" dbms=xlsx replace; run;

%tspredict(storage.signvixportm1);
proc export data=storage.Model1 outfile="&workpath/tables/TABLEO3G.xlsx" dbms=xlsx replace; run;

%tspredict(storage.negvixportm1);
proc export data=storage.Model1 outfile="&workpath/tables/TABLEO3H.xlsx" dbms=xlsx replace; run;



