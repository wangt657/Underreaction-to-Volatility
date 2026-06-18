%portrettable(vixbetapos, vixbetaallstk, storage.vixout, ng=5, keepportret=1, portretname=vixportm, 
   begindate="1jan1986"d,enddate="30Nov2023"d, nw=13, datafilter=shrcd in (10 11) and  compme>me20 and filterprc>1,  
   betalist=beme logme, longterm=6, charnw=13,charvw=0, charwtvar=meone, shortversion=0, 
   vintage=2022,fvbsuffix=full,nwkernel=qs,msfretname=msfret,formfvixbeta=0,doublesort=1,nds=5,dsvar=vixbetaneg);
      
            
proc sql;
create table ewretdat2
as select distinct a.*,  b.smb as smb5
from storage.vixportmds1 a left join storage.ff5f b
on a.retdate=b.monthend;
quit;

proc sql;
create table ewretdat2
as select distinct a.*, b.r_me, r_ia, r_roe, r_eg,mgmt, perf, hml_devil, fin, pead
from ewretdat2 a left join storage.factorzoo b
on a.retdate=b.monthend;
quit;    

data ewretdat2; set ewretdat2; format retdate yymmdd10.; run;

proc sort data=ewretdat2; by port retdate; run;

proc model data=ewretdat2(where=(retdate>'1jan2001'd));
   by port;
   instruments mktrf hml smb5 rmw cma umd;
   exret=b0+b1*mktrf+b2*hml+b3*smb5+b4*rmw+b5*cma+b6*umd;
   fit exret/ gmm kernel=qs vardef=n;
   ods output ParameterEstimates=estimates  ResidSummary=fitout;
run;

proc model data=ewretdat2(where=(retdate>'1jan2001'd));
   by port;
   instruments mktrf r_me r_ia r_roe r_eg;
   exret=b0+b1*mktrf+b2*r_me+b3*r_ia+b5*r_roe+b6*r_eg;
   fit exret/ gmm kernel=qs vardef=n;
   ods output ParameterEstimates=estimates  ResidSummary=fitout;
run;


proc reg data=ewretdat2 outest=tmp;
    by port;
    model exret=mktrf hml smb5 rmw cma umd;
    output out=reg_out
        r = resid ;          /* raw residuals */
run;
quit;



proc sort data=reg_out(where=(port="port5_1")) out=lsport;
    by retdate;
run;

/* Create cumulative sum */
data cum;
    set lsport;
    by retdate;
    retain cumX 0;        /* keep running total */
    cumX + resid;             /* cumulative sum */
   format retdate yymmdd10.;
run;


data cboe; set cboe.cboe; monthend=intnx('month',date,0,'E'); run;
proc sort data=cboe nodupkey; by date; run;
proc sort data=cboe; by monthend descending date; run;
proc sort data=cboe nodupkey out=cboem; by monthend; run;
data cboem; set cboem; dvix=vix-lag(vix); dvxo=vxo-lag(vxo); dlag=date-lag(date); run;
data cboem; set cboem; where dlag<40; if missing(dvix) then do; dvix=dvxo; vix=vxo; end; run;

proc sql;
create table cum2
as select a.*, b.dvix, b.vix
from cum a left join cboem b 
on intck('month',a.retdate,b.date)=0
order by a.retdate;
quit;

proc sgplot data=cum2;
    series x=retdate y=cumX       / y2axis legendlabel="Series 1";
    series x=retdate y=vix       / legendlabel="Series 2";
    xaxis  label="Date";
    yaxis  label="Y2 (left axis)";
    y2axis label="Y1 (right axis)";
run;








