# Phase 3. Run Rscript code/03_models.R after 01_audit.R.
library(MASS)
seed <- readRDS("code/bootstrap.rds")
.Random.seed <- seed
save_tab <- function(x,id)write.csv(x,paste0("results/03-",id,".csv"),row.names=FALSE)
stack <- function(l)do.call(rbind,l)
d <- readRDS("results/development.rds")
a <- subset(d,ready & period=="train")
v <- subset(d,ready & period!="train")
cal <- v$period=="calibration"; check <- !cal
stopifnot(max(d$dteday)=="2012-09-30",nrow(a)==12677,sum(cal)==744,sum(check)==1464)
key <- function(z)as.integer(as.Date(z$dteday))*24+z$hr
stopifnot(all(diff(key(v))==1))
groups <- list(review=check,Aug=check & v$dteday<"2012-09-01",Sep=v$dteday>="2012-09-01")
costs <- c(1,2,5,10); limits <- c(300,400,500,600)

f1 <- cnt~log1p(profile)+log1p(week)+asinh(delta/50)*workingday
f2 <- cnt~log1p(profile)+log1p(week)+change*workingday
mods <- list(linear0=lm(cnt~profile+week,a),
 linear=lm(cnt~profile+week+delta*workingday,a),
 poisson0=glm(f1,data=a,family=poisson()),nb0=glm.nb(f1,data=a),
 poisson=glm(f2,data=a,family=poisson()),nb=glm.nb(f2,data=a))
base <- data.frame(median=median(a$cnt),week=v$week,typical=v$profile,
 carry=pmax(0,v$profile+v$delta),ratio=pmax(0,(v$profile+10)*exp(v$change)-10))
pred <- function(m)pmax(0,predict(m,v,type="response"))
fore <- cbind(base,as.data.frame(lapply(mods,pred)))
stopifnot(all(is.finite(as.matrix(fore))))
diag_one <- function(m,name){
 e <- residuals(m,type="pearson")
 lagr <- function(k)cor(e,e[match(key(a)-k,key(a))],use="complete.obs")
 data.frame(model=name,ok=if(is.null(m$converged))TRUE else m$converged,
  dispersion=if(inherits(m,"glm"))sum(e^2)/df.residual(m) else NA,
  theta=if(is.null(m$theta))NA else m$theta,lag1=lagr(1),lag24=lagr(24),
  lag168=lagr(168),maxCook=max(cooks.distance(m)))
}
diagn <- stack(Map(diag_one,mods,names(mods)))
stopifnot(all(diagn$ok))
save_tab(diagn,"diagnostics")
auc <- function(y,p){
 n <- sum(y); z <- length(y)-n
 if(n*z==0)return(NA_real_)
 (sum(rank(p)[y==1])-n*(n+1)/2)/(n*z)
}
reg_metrics <- stack(lapply(names(groups),function(s){
 j <- groups[[s]]; y <- v$cnt[j]
 stack(lapply(names(fore),function(n){
  p <- fore[[n]][j]; e <- p-y
  data.frame(period=s,model=n,n=length(y),MAE=mean(abs(e)),RMSE=sqrt(mean(e^2)),
   bias=mean(e),R2=1-sum(e^2)/sum((y-mean(y))^2),AUC500=auc(y>=500,p))
 }))
}))
save_tab(reg_metrics,"regression")
mae <- setNames(reg_metrics$MAE[1:ncol(fore)],names(fore))
bench <- names(which.min(mae[names(base)]))
eligible <- mae[names(mods)]
close <- names(eligible)[eligible<=min(eligible)*1.01]
preferred <- c("linear","linear0",diagn$model[order(abs(diagn$dispersion-1),na.last=NA)])
winner <- intersect(preferred,close)[1]
stopifnot(!is.na(winner))
print(reg_metrics[1:ncol(fore),]);print(diagn);print(winner)
# Circular moving-block bootstrap, resampling matched hourly losses in 7-day blocks.
N <- sum(check); B <- 2000
blockweights <- replicate(B,{
 starts <- sample.int(N/24,ceiling(N/168),replace=TRUE)-1
 idx <- as.vector(outer(0:167,24*starts,"+"))[1:N]%%N+1
 tabulate(idx,nbins=N)
})
paired <- function(a,b,id){
 diff <- (a-b)[check]
 q <- quantile(as.vector(crossprod(diff,blockweights))/N,c(.025,.975))
 data.frame(comparison=id,difference=mean(diff),lo=q[1],hi=q[2])
}
err <- abs(as.matrix(fore)-v$cnt)
ci <- lapply(names(mods),function(n)paired(err[,n],err[,bench],paste(n,bench,sep="-")))
ci <- c(ci,list(paired(err[,"nb"],err[,"poisson"],"nb-poisson")))
scaleq <- function(p){
 q <- function(e)sort(e[cal])[ceiling(.9*(sum(cal)+1))]
 c(fixed=q(abs(v$cnt-p)),scaled=q(abs(v$cnt-p)/sqrt(p+1)))
}
intervals <- t(sapply(fore[names(mods)],scaleq))
save_tab(data.frame(model=rownames(intervals),intervals),"quantiles")
# Use the same history window and same work status for nonparametric probabilities.
hist <- sapply(2:29,function(i){
 j <- match(key(v)-24*i,key(d))
 ifelse(d$workingday[j]==v$workingday,d$cnt[j],NA)
})
stopifnot(all(apply(hist,1,median,na.rm=TRUE)==v$profile))
tune <- function(p,y,grid){
 fp <- sapply(grid,function(g)sum(cal & !y & p>=g))
 fn <- sapply(grid,function(g)sum(cal & y & p<g))
 sapply(costs,function(r)max(grid[fp+r*fn==min(fp+r*fn)]))
}
class_result <- function(k){
 train <- transform(a,peak=as.integer(cnt>=k))
 y <- v$cnt>=k
 fits <- list()
 warnings <- character()
 for(link in c("logit","probit")){
  fits[[link]] <- withCallingHandlers(glm(peak~sqrt(profile)+week+delta*workingday,
    data=train,family=binomial(link)),warning=function(w){
      warnings <<- c(warnings,paste(link,conditionMessage(w)));invokeRestart("muffleWarning")})
 }
 p <- data.frame(prior=mean(train$peak),history=rowMeans(hist>=k,na.rm=TRUE),
   logit=pred(fits$logit),probit=pred(fits$probit))
 stopifnot(all(is.finite(as.matrix(p))),all(p>=0 & p<=1))
 metrics <- stack(lapply(names(groups),function(s){
   j <- groups[[s]]
   stack(lapply(names(p),function(n){
     prob <- p[[n]][j]; event <- y[j]; flag <- prob>=.5
     data.frame(limit=k,period=s,model=n,n=sum(j),events=sum(event),
      Brier=mean((prob-event)^2),AUC=auc(event,prob),mean_prob=mean(prob),
      precision=if(any(flag))mean(event[flag]) else NA,recall=mean(flag[event]),
      fp=sum(flag & !event),fn=sum(!flag & event))
   }))
 }))
 reliability <- stack(lapply(names(p),function(n){
  prob <- p[[n]][check]; event <- y[check]
  bins <- pmin(9,floor(prob*10))
  stack(lapply(sort(unique(bins)),function(i){
   j <- bins==i
   data.frame(limit=k,model=n,lower=i/10,n=sum(j),prob=mean(prob[j]),observed=mean(event[j]))
  }))
 }))
 diag <- stack(Map(function(m,n)data.frame(limit=k,diag_one(m,n),
   extreme=sum(fitted(m)<1e-15|fitted(m)>1-1e-15),
   warning=paste(warnings[startsWith(warnings,n)],collapse=" | ")),fits,names(fits)))
 stopifnot(all(diag$ok))
 losses <- (as.matrix(p)-as.numeric(y))^2
 brier <- colMeans(losses[check,])
 pick <- if(brier["logit"]<=1.01*brier["probit"])"logit" else "probit"
 baseline <- names(which.min(brier[c("prior","history")]))
 compare <- list(paired(losses[,pick],losses[,baseline],paste(k,pick,baseline,sep="-")),
                 paired(losses[,"logit"],losses[,"probit"],paste(k,"logit-probit",sep="-")))
 cut <- data.frame(limit=k,ratio=costs,logit=tune(p$logit,y,(1:99)/100),
    probit=tune(p$probit,y,(1:99)/100),reg=tune(fore[[winner]],y,k*(50:148)/100))
 list(metrics=metrics,reliability=reliability,diag=diag,compare=stack(compare),
      cut=cut,pick=pick,fits=fits,p=p)
}
cl <- setNames(lapply(limits,class_result),limits)
extract <- function(field)stack(lapply(cl,"[[",field))
for(field in c("metrics","reliability","diag","cut"))save_tab(extract(field),field)
comparison <- rbind(stack(ci),extract("compare"))
save_tab(comparison,"paired")
print(comparison);print(cl[["500"]]$metrics);print(cl[["500"]]$cut)
print(sapply(cl,"[[","pick"))
# Parameter contrasts and influence check, keeping the full-data fits frozen.
coeff <- function(m,name)data.frame(model=name,term=names(coef(m)),estimate=unname(coef(m)))
coefficients_table <- stack(c(Map(coeff,mods,names(mods)),lapply(names(cl),function(k)
 stack(Map(coeff,cl[[k]]$fits,paste0(names(cl[[k]]$fits),k))))))
save_tab(coefficients_table,"coefficients")
sens <- stack(lapply(c("poisson","nb"),function(name){
 fit <- mods[[name]]
 cd <- cooks.distance(fit); i <- which.max(cd)
 smaller <- if(name=="nb")glm.nb(f2,data=a[-i,]) else glm(f2,data=a[-i,],family=poisson())
 alt <- pred(smaller)
 data.frame(model=name,date=a$dteday[i],hour=a$hr[i],actual=a$cnt[i],cook=cd[i],
   full=mae[name],omit_one=mean(abs(alt[check]-v$cnt[check])),shift=mean(abs(alt[check]-fore[[name]][check])))
}))
save_tab(sens,"influence");print(sens)
example <- data.frame(profile=450,week=450,workingday=rep(0:1,each=2),delta=rep(c(0,50),2))
example$change <- log((410+example$delta)/410)
example$expected <- predict(mods[[winner]],example,type="response")
example$prob <- predict(cl[["500"]]$fits$logit,example,type="response")
save_tab(example,"scenario");print(example)
regcoef <- lapply(mods,coef)
classcoef <- lapply(cl,function(x)lapply(x$fits,coef))
slot <- function(z)z$hr+24*z$workingday
trainall <- subset(d,period=="train")
typical <- tapply(trainall$cnt,slot(trainall),median)
freq <- sapply(limits,function(k)tapply(trainall$cnt>=k,slot(trainall),mean))
colnames(freq) <- as.character(limits)
freeze <- list(version="phase3-v1",seed=seed,train_end=max(a$dteday),cal_end=max(v$dteday[cal]),
 review_end=max(v$dteday),n_train=nrow(a),winner=winner,classifier=sapply(cl,"[[","pick"),
 baseline=bench,limits=limits,costs=costs,cuts=extract("cut"),quantiles=intervals,
 reg=regcoef,classification=classcoef,theta=mods$nb$theta,
 typical=typical,freq=freq,median=median(a$cnt),prior=sapply(limits,function(k)mean(a$cnt>=k)))
source("code/03_score.R")
replay <- score_frozen(freeze,v)
stopifnot(max(abs(replay$count-fore[[winner]]))<1e-8)
for(k in names(cl))stopifnot(max(abs(replay$probs[,k]-cl[[k]]$p[[freeze$classifier[k]]]))<1e-10)
stopifnot(all(is.finite(unlist(score_frozen(freeze,head(trainall,48))))))
saveRDS(freeze,"results/03-frozen.rds",version=3)
saveRDS(list(data=v,fore=fore,prob=lapply(cl,"[[","p")),"results/03-development.rds")
print(coef(mods$nb));print(coef(mods$linear));print(coef(cl[["500"]]$fits$logit))
cat("Frozen scores verified against R fitted models.\n")

