%include '/home/ou/wangt657/OptionMetrics/combineoptdata.sas';
%include '/home/ou/wangt657/Underreaction to volatility/makedatafordhret.sas';
%include '/home/ou/wangt657/OptionMetrics/dlthedgeret_holidays.sas';
%include '/home/ou/wangt657/OptionMetrics/expfridays.sas';
%include '/home/ou/wangt657/OptionMetrics/addpermno.sas';

libname storage '/scratch/ou/wangtong';

/*

%combineoptdata(1996,2020,call);
%makedatafordhret(2,call);

%combineoptdata(1996,2020,put);
%makedatafordhret(2,put);

*/

data histvol;
set optionm.HVOLD:(where=(days=60));
run;

%dlthedgeret_holidays(call, a, maxterm=2, suffix=s);
%dlthedgeret_holidays(put, a, maxterm=2, suffix=s);

proc sort data=storage.acallret; by secid form_date expdate ;run;
proc sort data=storage.aputret; by secid form_date expdate;run;


data storage.dlthedgeret;
merge storage.acallret(keep=secid form_date  expdate optret optret2 optret3 dhgain dhgaintrue gain money iv optprc baspread spread1 spread2 dhgainnoh dhgaintruenoh dhcost rename=(optret=acret optret2=acret2 optret3=acret3 dhgain=acdhgain dhgaintrue=acdhgaintrue gain=acgain money=acmoney iv=aciv optprc=acoptprc baspread=acbaspread spread1=acspread1 spread2=acspread2 dhgainnoh=acdhgainnoh dhgaintruenoh=acdhgaintruenoh dhcost=acdhcost)) 
storage.aputret(keep=secid form_date  expdate optret optret2 optret3 dhgain dhgaintrue gain money iv optprc baspread spread1 spread2 dhgainnoh dhgaintruenoh dhcost rename=(optret=apret optret2=apret2 optret3=apret3 dhgain=apdhgain dhgaintrue=apdhgaintrue gain=apgain money=apmoney iv=apiv optprc=apoptprc baspread=apbaspread spread1=apspread1 spread2=apspread2 dhgainnoh=apdhgainnoh dhgaintruenoh=apdhgaintruenoh dhcost=apdhcost));
by secid form_date expdate;
monthend=intnx('month',form_date,0,'E');
format monthend yymmdd10.;
run;

%addpermno(storage.dlthedgeret, storage.dlthedgeret_wrds)

data storage.dlthedgeret_wrds;
set storage.dlthedgeret_wrds;
where score<3;
run;

data tmp;
set optionm.distrd;
where distr_type^="%";
if distr_type in ("1" "2" "3") then special=0; else special=1;
keep secid ex_date special declare_date;
run;

proc sql;
create table storage.dlthedgeret_wrds
as select distinct a.*, sum(b.special) as special
from storage.dlthedgeret_wrds a left join tmp b 
on a.secid=b.secid
and a.form_date<b.ex_date<=a.expdate
group by a.secid, a.form_date, a.expdate;
quit;


