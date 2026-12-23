# A single chronological holdout. Use --dry to replay Aug-Sep only.
options(warn=2)
dry <- "--dry" %in% commandArgs(TRUE)
target <- "results/04-snapshot.rds"
if(!dry && file.exists(target))stop("Existing predictions are immutable. Run code/04_metrics.R.")
source("code/03_score.R")
f <- readRDS("results/03-frozen.rds")
stopifnot(f$version=="phase3-v1",f$review_end=="2012-09-30",f$baseline=="ratio")
# Copy only the feature function from the hash-checked audit script.
features <- function(t,y,work){
 lookup <- function(k) match(t-k,t)
 lagged <- function(k) y[lookup(k)]
 hist <- sapply(2:29,function(i){
   j <- lookup(24*i)
   ifelse(work[j]==work,y[j],NA)
 })
 typical <- apply(hist,1,median,na.rm=TRUE)
 prev <- lagged(1)
 prev_typ <- typical[lookup(1)]
 data.frame(last=prev,week=lagged(168),profile=typical,delta=prev-prev_typ,
            change=log((prev+10)/(prev_typ+10)),history=rowSums(!is.na(hist)))
}

if(dry){
 d <- readRDS("results/development.rds")
 start <- "2012-08-01"
} else {
 d <- read.csv(unz("data/bike.zip","hour.csv"))
 start <- "2012-10-01"
 stopifnot(all(d$casual+d$registered==d$cnt),max(d$dteday)=="2012-12-31")
}
t <- as.integer(as.Date(d$dteday))*24+d$hr
stopifnot(all(diff(t)>0),all(d$hr %in% 0:23),all(d$cnt>=0))
j <- which(d$dteday>=start)
# Every feature uses strictly earlier time keys. Current target excluded from scoring input.
x <- features(t,d$cnt,d$workingday)[j,]
z <- data.frame(d[j,c("dteday","hr","workingday")],x,ready=complete.cases(x))
h <- sapply(2:29,function(i){
 k <- match(t[j]-24*i,t)
 ifelse(d$workingday[k]==z$workingday,d$cnt[k],NA)
})
stopifnot(isTRUE(all.equal(as.numeric(apply(h,1,median,na.rm=TRUE)),z$profile)))
g <- score_frozen(f,z)
ok <- z$ready
out <- data.frame(z,nb=g$count,ratio=pmax(0,(z$profile+10)*exp(z$change)-10),
 carry=pmax(0,z$profile+z$delta),median=f$median)
calc <- function(form,b,link=identity){
 m <- model.matrix(form,z[ok,])
 stopifnot(identical(colnames(m),names(b)))
 result <- rep(NA_real_,nrow(z))
 result[ok] <- link(drop(m%*%b))
 result
}
out$poisson <- calc(~log1p(profile)+log1p(week)+change*workingday,f$reg$poisson,exp)
out$linear <- pmax(0,calc(~profile+week+delta*workingday,f$reg$linear))
for(k in names(f$classifier)){
 out[[paste0("logit",k)]] <- g$probs[,k]
 out[[paste0("probit",k)]] <- calc(~sqrt(profile)+week+delta*workingday,f$classification[[k]]$probit,pnorm)
 out[[paste0("history",k)]] <- rowMeans(h>=as.numeric(k),na.rm=TRUE)
}
out$actual <- d$cnt[j]
stopifnot(!anyNA(out[ok,]),all(is.finite(out$nb)))
if(dry){
 ref <- readRDS("results/03-development.rds")
 i <- ref$data$period=="review"
 for(n in c("nb","poisson","linear","ratio","carry"))stopifnot(max(abs(out[[n]]-ref$fore[[n]][i]))<1e-8)
 for(k in names(f$classifier))for(n in c("logit","probit","history"))
  stopifnot(max(abs(out[[paste0(n,k)]]-ref$prob[[k]][[n]][i]))<1e-10)
 cat("17 prediction columns match the 1464 development hours.\n")
} else {
 saveRDS(out,target)
 cat("Test snapshot saved.\n")
}
