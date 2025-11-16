data tmp;
set sdc.wrds_ma_details;
where dateeff>'1jan2000'd;
keep tmanames amanames dateeff divest form phda pctown spin splitoff acusip master_cusip anation tnation apublic tpublic;
run;

data tmp2; set tmp; where spin="Yes"; run;