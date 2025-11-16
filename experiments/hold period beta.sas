proc reg data=storage.vixportd(where=(futdate>'1jan1988'd and port="port5_1"));
model ret=mktrf dvix;
run;

proc sgplot data=storage.vixportd(where=(dvix<100 and port="port5_1"));
scatter x=dvix y=ret;
run;
data tmp; set storage.vixportd(where=(port="port5_1")); format futdate yymmdd10.; run;
proc sort data=tmp; by dvix; run;
data tmp; set cboe.cboe; run;
proc rank data=storage.vixportd(where=(futdate>'1jan1986'd and  port="port5_1")) groups=10 out=tmp;
var dvix;
ranks vixr;
run;
proc sort data=tmp; by vixr; run;
proc means data=tmp; by vixr; var ret; run;
