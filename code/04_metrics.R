# Use saved scores only. No refitting, optimization or threshold selection.
options(warn=2)
z <- readRDS("results/04-snapshot.rds")
f <- readRDS("results/03-frozen.rds")
save_tab <- function(id,x)write.csv(x,paste0("results/04-",id,".csv"),row.names=FALSE)
stack <- function(x)do.call(rbind,x)
ok <- z$ready; y <- z$actual
month <- substr(z$dteday,6,7)
peak <- z$workingday==1 & z$hr %in% c(7:9,16:18)
sets <- list(main=ok,Oct=ok & month=="10",Nov=ok & month=="11",Dec=ok & month=="12",
 commute=ok & peak,other=ok & !peak,fallback=!ok,all=rep(TRUE,length(y)))
sets <- Filter(any,sets)
byset <- function(fun)stack(lapply(names(sets),function(s) cbind(group=s,fun(sets[[s]],s))))
auc <- function(event,p){
 n <- sum(event);m <- length(p)-n
 if(!n || !m)return(NA_real_)
 (sum(rank(p)[event])-n*(n+1)/2)/(n*m)
}
div <- function(a,b)if(b==0)NA_real_ else a/b
reg <- byset(function(j,s){
 models <- if(s %in% c("fallback","all"))"nb" else c("median","week","profile","carry","ratio","linear","poisson","nb")
 stack(lapply(models,function(m){
  e <- z[[m]][j]-y[j]
  data.frame(model=m,n=sum(j),MAE=mean(abs(e)),RMSE=sqrt(mean(e^2)),bias=mean(e),
   R2=1-div(sum(e^2),sum((y[j]-mean(y[j]))^2)),AUC=auc(y[j]>=500,z[[m]][j]))
 }))
})
save_tab("regression",reg)
p <- z$nb
for(method in c("fixed","scaled")){
 w <- f$quantiles["nb",method]*if(method=="fixed")1 else sqrt(p+1)
 z[[paste0(method,"_lo")]] <- ifelse(ok,pmax(0,floor(p-w)),NA)
 z[[paste0(method,"_hi")]] <- ifelse(ok,ceiling(p+w),NA)
}
inter <- byset(function(j,s){
 j <- j & ok
 stack(lapply(c("fixed","scaled"),function(m){
  lo <- z[[paste0(m,"_lo")]][j];hi <- z[[paste0(m,"_hi")]][j]
  below <- sum(y[j]<lo);above <- sum(y[j]>hi);n <- sum(j)
  data.frame(method=m,n=n,below=below,above=above,hits=n-below-above,coverage=div(n-below-above,n),width=mean(hi-lo))
 }))
})
inter <- subset(inter,!group %in% c("all","fallback"))
save_tab("intervals",inter)
classification <- reliability <- policy <- equal <- list()
loss <- function(flag,event,r)as.integer(flag & !event)+r*as.integer(!flag & event)
for(k in f$limits){
 event <- y>=k;prob <- z[[paste0("logit",k)]]
 classification[[as.character(k)]] <- byset(function(j,s){
  methods <- if(s %in% c("fallback","all"))"logit" else c("history","logit","probit")
  stack(lapply(methods,function(m){
   a <- z[[paste0(m,k)]][j];b <- event[j];flag <- a>=.5
   data.frame(limit=k,model=m,n=sum(j),events=sum(b),mean_prob=mean(a),Brier=mean((b-a)^2),
    AUC=auc(b,a),precision=div(sum(b&flag),sum(flag)),recall=div(sum(b&flag),sum(b)),
    fp=sum(flag&!b),fn=sum(!flag&b))
  }))
 })
 bins <- pmin(9,floor(10*prob))
 reliability[[as.character(k)]] <- stack(lapply(sort(unique(bins[ok])),function(bin){
  i <- ok & bins==bin
  data.frame(limit=k,lower=bin/10,n=sum(i),prob=mean(prob[i]),events=sum(event[i]),observed=mean(event[i]))
 }))
 for(r in f$costs){
  cut <- subset(f$cuts,limit==k & ratio==r)
  stopifnot(nrow(cut)==1)
  flags <- list(fixed_prob=prob>=.5,tuned_prob=prob>=cut$logit,direct=p>=k,tuned_count=p>=cut$reg)
  id <- paste(k,r)
  policy[[id]] <- byset(function(j,s)stack(lapply(names(flags),function(n){
   a <- flags[[n]][j]; b <- event[j]
   data.frame(limit=k,ratio=r,method=n,n=sum(j),alerts=sum(a),hits=sum(a&b),fp=sum(a&!b),fn=sum(!a&b),
     precision=div(sum(a&b),sum(a)),recall=div(sum(a&b),sum(b)),loss=sum(loss(a,b,r)))
  })))
  budget <- sum(flags$tuned_prob[ok])
  equal[[id]] <- stack(lapply(c("logit","nb","ratio","history"),function(n){
    score <- switch(n,logit=prob,history=z[[paste0("history",k)]],z[[n]])
    i <- which(ok); selected <- i[head(order(-score[i],i),budget)]
    hits <- sum(event[selected])
    data.frame(limit=k,ratio=r,ranker=n,budget=budget,hits=hits,miss=sum(event[ok])-hits,
       loss=budget-hits+r*(sum(event[ok])-hits))
  }))
  if(k==500 && r==5)mainloss <- lapply(flags,loss,event=event,r=r)
 }
}
save_tab("classification",stack(classification)); save_tab("calibration",stack(reliability))
save_tab("policy",stack(policy));save_tab("budget",stack(equal))
save_tab("fallback",z[!ok,c("dteday","hr","last","week","profile","actual","nb","logit500")])
save_tab("cases",head(z[order(-abs(y-p)*ok),c("dteday","hr","actual","nb","scaled_lo","scaled_hi","logit500")],10))
# Resample calendar dates to keep gaps in their actual blocks.
.Random.seed <- f$seed
days <- seq(as.Date("2012-10-01"),as.Date("2012-12-31"),by="day")
di <- match(as.Date(z$dteday),days)
stopifnot(!anyNA(di))
N <- length(days)
W <- replicate(2000,tabulate(as.vector(outer(0:6,sample.int(N,ceiling(N/7),TRUE)-1,"+"))[1:N]%%N+1,nbins=N))
paired <- function(id,values){
 totals <- function(x)as.vector(crossprod(tapply(x[ok],factor(di[ok],levels=1:N),sum,default=0),W))
 stat <- totals(values)/totals(rep(1,nrow(z)))
 q <- quantile(stat,c(.025,.975))
 data.frame(metric=id,mean=mean(values[ok]),lower=q[1],upper=q[2])
}
ci <- list(nb_ratio=abs(p-y)-abs(z$ratio-y),nb_poisson=abs(p-y)-abs(z$poisson-y),
 logit_history=(z$logit500-(y>=500))^2-(z$history500-(y>=500))^2,
 scaled_hit=as.numeric(y>=z$scaled_lo & y<=z$scaled_hi),
 tuned_fixed=mainloss$tuned_prob-mainloss$fixed_prob,tuned_reg=mainloss$tuned_prob-mainloss$tuned_count)
save_tab("uncertainty",stack(Map(paired,names(ci),ci)))
saveRDS(z,"results/04-replay.rds")
