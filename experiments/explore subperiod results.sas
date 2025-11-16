%portrettable(vixbeta, vixbeta, storage.vixout, ng=5, keepportret=1, portretname=vixportmnas, 
begindate='1Jan1986'd,enddate='30Nov2022'd, datafilter=filterprc>5 and meone>me_p20 and exchcd=3,  
betalist=vixbeta  mktbeta ,longterm=6, charnw=1);

%portrettable(vixbeta, vixbeta, storage.vixout, ng=5, keepportret=1, portretname=vixportmadjmnas, 
begindate='1Jan1986'd,enddate='30Nov2022'd, datafilter=filterprc>5 and meone>me_p20 and exchcd=3,  
betalist=vixbeta  mktbeta ,longterm=6, charnw=1, retname=mktadjret);


%postform_portbeta(Day,vixholdbeta,keepport=1,portname=vixportdnas,START=1jan1986,END=31dec2022, filters=meone>me_p20 and filterprc>5 and exchcd=3);



%vixportsubperiod(vixportmnas1, vixportmadjmnas1, vixportdnas, vixportbyvix);



%portrettable(vixbeta, vixbeta, storage.vixout, ng=5, keepportret=1, portretname=vixportmny, 
begindate='1Jan1986'd,enddate='30Nov2022'd, datafilter=filterprc>5 and meone>me_p20 and exchcd^=3,  
betalist=vixbeta  mktbeta ,longterm=6, charnw=1);

%portrettable(vixbeta, vixbeta, storage.vixout, ng=5, keepportret=1, portretname=vixportmadjmny, 
begindate='1Jan1986'd,enddate='30Nov2022'd, datafilter=filterprc>5 and meone>me_p20 and exchcd^=3,  
betalist=vixbeta  mktbeta ,longterm=6, charnw=1, retname=mktadjret);


%postform_portbeta(Day,vixholdbeta,keepport=1,portname=vixportdny,START=1jan1986,END=31dec2022, filters=meone>me_p20 and filterprc>5 and exchcd^=3);


%vixportsubperiod(vixportmny1, vixportmadjmny1, vixportdny, vixportbyvix);

