# Run from didint-stata/ with Rscript --vanilla tests/reference.R
for (f in list.files("../didint-src/didint-HEAD/R",pattern="^d.*R$",full.names=TRUE)) source(f)
set.seed(17)
n=500
x=rnorm(n); z=rnorm(n); lon=runif(n,-60,-50); lat=runif(n,-10,-1)
w=rbinom(n,1,plogis(x-.3*z))
g=rbinom(n,1,plogis(.6*z+.3*w))
y0=rnorm(n)
y1=y0+x+w*(1+g)+rnorm(n)
y2=y0+z+w*(2+g)+rnorm(n)
d=data.frame(x,z,w,g,y0,y1,y2,lon,lat)
write.csv(d,"tests/wide.csv",row.names=FALSE)
a=did_int_2x2(d,"y1","y0","w","g",1,c("x","z"),trim=.12)
b=did_int_dynamic(d,"y0",c("y1","y2"),"w","g",0,c("x","z"),trim=.12)
cc=sample(c(2,3,Inf),n,TRUE)
p=do.call(rbind,lapply(1:4,function(t) {
 G=rbinom(n,1,plogis(.4*x-.5*z+.2*t))
 data.frame(id=1:n,t,cc,G,x,z,y=y0+t*x+(t>=cc)*(1+G)+rnorm(n))
}))
u=did_int_staggered(p,"y","t","id","cc","G",1,c("x","z"),trim=.12)
p$cc[is.infinite(p$cc)]=NA
write.csv(p,"tests/long.csv",row.names=FALSE,na="")
hac=function(dist,cut) {
 h=a$influence/length(a$influence)
 sqrt(drop(t(h)%*%pmax(1-dist/cut,0)%*%h))
}
# Direct calls through upstream didint to conleyreg 0.1.9, sf with s2 on.
if (dir.exists("../conley/lib")) .libPaths("../conley/lib")
sf::sf_use_s2(TRUE)
spatial=function(method,k) did_int_2x2(d,"y1","y0","w","g",1,c("x","z"),trim=.12,
  coords=as.matrix(d[,c("lon","lat")]),cutoff=k,dist_fn=method)$se
ref=rbind(c(a$estimate,a$se),as.matrix(b$per_period[,2:3]),c(b$agg$simple_avg,b$agg$se),
 as.matrix(u$per_cell[,4:5]),c(u$agg$simple$estimate,u$agg$simple$se),
 as.matrix(u$agg$event_time[,2:3]),as.matrix(u$agg$cohort[,2:3]),
 c(a$estimate,hac(as.matrix(dist(d[a$keep_idx,c("lon","lat")])),2)),c(a$estimate,spatial("spherical",200)),c(a$estimate,spatial("euclidean",200)),c(a$estimate,spatial("euclidean",2)))
write.csv(ref,"tests/expected.csv",row.names=FALSE)
print(ref)


