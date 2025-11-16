libname storage '/scratch/ou/wangtong';
libname mydata '/home/ou/wangt657/data';

%let md = (year(date)*12 + month(date) - 1925*12 - 11);


/********************************************************************************************

      PART 1: create a dataset containing the following variables:

      wficn - fund identifier

      md - month dummy indexing months

      permno - stock identifier

      D - dollars invested in a the 'permno' stock

********************************************************************************************/

 

/* Thomson Financial s12type1 file reports two dates: RDATE and FDATE. As of this writing,

   out of 1133304 observations in that file, only 242739 (21%) had the two dates equal.

   RDATE is the date as of which the positions are held by the fund. FDATE is a 'vintage date'

   and is used as a key for joining some databases. Not sure why it is called 'F'DATE, but

   it has nothing to do with a filing date for our intents and purposes. Check out

   http://goo.gl/lMI3l (esp. page 5) for details (you have to be a WRDS member).

 

   As an example, try pulling fundno = 1099 (ROYCE HERITAGE FUND). You will see that for

   many RDATEs (e.g., RDATE = 30JUN1996), there are multiple FDATEs. We'll use this fund later

   in another example.

 

   For a particular FUNDNO-RDATE pair, we now pick the first FDATE because "when a fund's

   holdings are not reported in the next quarter or if the holdings data for a fund fail

   to be collected for any reason, both RDATE and holdings data in other tables are carried

   forward to the next FDATE set, creating cases of 'stale' data." Using the first available

   FDATE for a given FUNDNO-RDATE avoids the staleness. We also exclude funds with

   investment objective codes (IOC) of 1,5,6, and 7: International, Municipal Bonds,

   Bond & Preferred, and Balanced, respectively, just to keep the size of the file down. */

proc sort data = tfn.s12type1 (keep=fundno rdate fdate ioc assets

      where=(ioc not in (1,5,6,7)) ) out = holdings1 (drop=ioc);

      by fundno rdate fdate;

run;

 

/* there are several funds that report more than once in a given month; for those funds

   we keep only the last report of the month (e.g., fundno = 72600 in Nov 1997) */

data holdings1; set holdings1;

      by fundno rdate;

      if first.rdate;

      date = rdate;

      md = &md;

      drop date;

run;

 

/* 'md' is month dummy that corresponds to the month of RDATE. Note that FUNDNO-FDATE and

   FUNDNO-RDATE are unique identifiers (keys) */

data holdings1; set holdings1;

      by fundno md;

      if last.md;

run;

 

/* MFLINKS file was recently updated to allow more direct linking from Thomson Financial

   Note that fundno+fdate+rdate is a unique identifier (key) in both mfl.mflink2 and hodlings1

 

   If you only have access to the old (pre-June 2013) version of mfl.mflink2 file, then replace

   the following (uncommented) statement that creates table holdings2 with these ones:

      proc sql;

            create table mflink as select wficn, fundno, sdate1,

            case when sdate2 = max(sdate2) then mdy(12,31,2012) else sdate2 end as sdate2 format date9.

            from mfl.mflink2;

 

            create table holdings2 as select b.wficn, a.*

            from holdings1 as a, mflink as b

            where a.fundno = b.fundno and fdate between sdate1 and sdate2

            order by wficn, rdate, assets;

 

            drop table mflink;

      quit;

 

   Note that the previous version of mfl.mflink2 file stops in June of 2010. The above

   statements assume here that the links that are valid at that time remain valid through

   the end of 2012. This is likely accurate for the vast majority of the funds. This assumption

   can be improved upon (tediously) by using portfolio identifiers from CRSP (crsp_cl_grp),

   which are available starting in 1998. */



proc sql;

      create table holdings2 as select b.wficn, a.*

      from holdings1 as a left join  mydata.mflink2 as b

      on a.fundno = b.fundno and a.fdate = b.fdate and a.rdate = b.rdate

      order by wficn, rdate, assets;

quit;


/* add holdings from the s12type3 dataset: we don't need FUNDNO after this, so drop it */

proc sql;

      create table holdings3

      as select wficn, a.fundno, rdate, md, a.fdate, assets, cusip, shares

      from holdings2 as a, tfn.s12type3 as b

      where a.fdate = b.fdate and a.fundno = b.fundno;

quit;

 

/* link historical CUSIP to CRSP to get unique stock identifier PERMNO */

proc sql;

      create table holdings4

      as select wficn, fundno, rdate, md, fdate, assets, permno, shares

      from holdings3 as a, (select distinct ncusip, permno from crsp.msenames

    where not missing(ncusip)) as b

      where a.cusip = b.ncusip;

quit;



/* one last thing to do is to adjust shares held by the fund for stock splits, etc. The number

   of shares is reported as of FDATE but the effective holding date is RDATE. If a particular

   stock (PERMNO) had some event such as a stock split which affected the number of shares

   outstanding, the reported number of shares needs to be adjusted.

 
   As an example, let's continue with fundno = 1099 (ROYCE HERITAGE FUND) reference above. Its

   wficn is 105794, and its SEC's Edgar filings are here: http://goo.gl/t5mAi

   On RDATE=March 31 2010, the fund held permno = 76489 (LUFKIN INDUSTRIES), and the number

   of shares reported in s12type3 file is 43,400. However, if we dig up the actual SEC filing

   for that quarter (http://goo.gl/yTkHb), we'll see that the fund actually held only 21,700

   shares which amounted to an investment of $1,717,555. Why the difference? It's because

   Lufkin Industries had a 2:1 split in June 2010, and the number of shares in s12type3 is

   already adjusted for the split. So we need to re-adjust it back before we compute dollar

   investments for every fund-month-stock observation */


proc sql;

      create table storage.mfholdings(where=(rdate<'30sep2020'd))

      as select a.*, shares*b.cfacshr as shares_adj

      from holdings4 as a, crsp.msf (keep=permno date cfacshr) as b

      where a.permno = b.permno and year(fdate) = year(date) and month(fdate) = month(date);

quit;

proc sort data=storage.mfholdings; by permno rdate; run;
proc means data=storage.mfholdings noprint; by permno rdate; var shares_adj; output out=tmp1 sum=shares_adj; run;
proc means data=storage.mfholdings(where=(not missing(wficn))) noprint; by permno rdate; 
var shares_adj; output out=tmp2 sum=shares_adj_eq; run;

data storage.mfholdings2;
merge tmp1 tmp2;
by permno rdate;
run;


