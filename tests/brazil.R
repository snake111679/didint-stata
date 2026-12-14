if (dir.exists("../conley/lib")) .libPaths("../conley/lib")
for (f in list.files("../didint-src/didint-HEAD/R",pattern="^d.*R$",full.names=TRUE)) source(f)
lines=readLines("../247726-V1/data/deforest_pp.dat",warn=FALSE)
d=read.delim(text=sub("^[^\t]*\t","",lines,useBytes=TRUE),quote="")
d=subset(d,year>=2007)
d$enter[is.na(d$enter)]=Inf
d$exposed=0
for(t in 2008:2011) d$exposed[d$year==t]=d[[paste0("G_",t)]][d$year==t]
b=subset(d,year==2007)
ix=match(d$muni_id,b$muni_id)
d$baseforest=log1p(b$forested[ix])
d$bases=b$S[ix]
a=read.csv("brazil.csv")
for(g in 0:1){
 u=did_int_staggered(d,"S","year","muni_id","enter","exposed",g,c("baseforest","bases"),
                     pre_period=2007,cohorts=2008,times=2008:2011,trim=.01,coords_cols=c("longitude","latitude"),cutoff=400)$per_cell
 v=a[a$exposure==g,]
 print(c(estimate=max(abs(u$estimate-v$estimate)),se=max(abs(u$se-v$se)),ci=max(abs(u$ci_lo-v$lo),abs(u$ci_hi-v$hi))))
 stopifnot(nrow(v)==4,nrow(u)==4,all(u$time==v$time),max(abs(u$se-v$se),abs(u$ci_lo-v$lo),abs(u$ci_hi-v$hi))<1e-9,all(u$n_total==v$N),all(u$n_at_g==v$N_g),max(abs(u$estimate-v$estimate))<1e-7)
}



