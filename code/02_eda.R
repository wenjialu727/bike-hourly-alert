# Phase 2, base R only. Execute from project root.
options(warn=2)
d <- subset(readRDS("results/development.rds"),period=="train")
stopifnot(nrow(d)==13003,max(d$dteday)=="2012-06-30")
d$date <- as.Date(d$dteday)
d$t <- as.integer(d$date)*24+d$hr
d$dev <- d$cnt-d$profile
d$block <- as.integer(d$date-as.Date("2011-01-03"))%/%7
d$window <- ifelse(d$hr %in% 7:9,"am",ifelse(d$hr %in% 12:14,"mid",ifelse(d$hr %in% 16:18,"pm","other")))
save_table <- function(x,name)write.csv(x,paste0("results/02-",name,".csv"),row.names=FALSE)
byhour <- do.call(rbind,lapply(split(d,list(d$hr,d$workingday)),function(z)
  data.frame(work=z$workingday[1],hour=z$hr[1],n=nrow(z),mean=mean(z$cnt),median=median(z$cnt),q25=quantile(z$cnt,.25),q75=quantile(z$cnt,.75),high=sum(z$cnt>=500))))
save_table(byhour,"hours")
print(byhour[byhour$hour %in% c(8,12:18),])
print(table(d$window,d$workingday,d$cnt>=500))
# Fully observed three-hour windows on individual days. Average within week first.
wd <- subset(d,block>=0 & block<77 & window!="other")
wd <- subset(wd,ave(hr,date,window,FUN=length)==3)
means <- with(wd,tapply(cnt,list(block,workingday,window),mean))
dif <- means[,2,]-means[,1,]
dif <- cbind(dif,contrast=dif[,"am"]-dif[,"mid"])
dif <- dif[complete.cases(dif),]
save_table(data.frame(week=rownames(dif),dif),"week-differences")
.Random.seed <- readRDS("code/bootstrap.rds")
B <- 2000
boot <- replicate(B,colMeans(dif[sample.int(nrow(dif),replace=TRUE),,drop=FALSE]))
ci <- function(x)as.numeric(quantile(x,c(.025,.975)))
test <- data.frame(window=colnames(dif),weeks=nrow(dif),mean=colMeans(dif),
   lo=apply(boot,1,function(x)ci(x)[1]),hi=apply(boot,1,function(x)ci(x)[2]),
   positive=colSums(dif>0),negative=colSums(dif<0))
print(test)
print(binom.test(sum(dif[,"contrast"]>0),sum(dif[,"contrast"]!=0)))
save_table(test,"contrasts")
# Compare calendar lags. Resample weeks of target timestamps jointly via cross-products.
lags <- c(1,2,3,6,12,24,168)
id <- replicate(B,sample.int(77,replace=TRUE))
weights <- apply(id,2,tabulate,nbins=77)
lag_stats <- function(k){
 x <- d$dev[match(d$t-k,d$t)]
 y <- d$dev
 if(k==1) stopifnot(isTRUE(all.equal(x,d$delta)))
 j <- is.finite(x+y)&d$block>=0&d$block<77
 x <- x[j]; y <- y[j]
 s <- rowsum(cbind(n=rep(1,length(x)),x,y,xx=x*x,yy=y*y,xy=x*y),d$block[j])
 full <- matrix(0,77,6,dimnames=list(NULL,colnames(s)))
 full[as.integer(rownames(s))+1,] <- s
 s <- full
 v <- as.data.frame(crossprod(weights,s))
 r <- with(v,(xy-x*y/n)/sqrt((xx-x^2/n)*(yy-y^2/n)))
 data.frame(lag=k,pairs=length(x),r=cor(x,y),lo=ci(r)[1],hi=ci(r)[2],rho=cor(x,y,method="spearman"))
}
lt <- do.call(rbind,lapply(lags,lag_stats))
print(lt); save_table(lt,"lags")
z <- subset(d,ready)
z$pred <- pmax(0,(z$profile+10)*exp(z$change)-10)
z$gain <- abs(z$dev)-abs(z$pred-z$cnt)
z$sign <- ifelse(z$dev*z$delta<0,"reverse",ifelse(z$dev*z$delta==0,"zero","persist"))
impact <- do.call(rbind,lapply(split(z,z$sign),function(x)data.frame(group=x$sign[1],n=nrow(x),base=mean(abs(x$dev)),ratio=mean(abs(x$cnt-x$pred)),gain=mean(x$gain))))
print(impact);save_table(impact,"direction")
cases <- z[order(z$gain),c("dteday","hr","last","delta","profile","cnt","pred","gain")]
save_table(rbind(head(cases,5),tail(cases,5)),"cases")
print(head(cases,3))
print(tail(cases,2))
print(c(median=median(d$cnt),mean=mean(d$cnt),var=var(d$cnt),max=max(d$cnt),average_gain=mean(z$gain)))
print(tapply(d$cnt>=500,format(d$date,"%Y-%m"),sum))

if(.Platform$OS.type=="windows" && !l10n_info()[["UTF-8"]]) invisible(Sys.setlocale("LC_CTYPE","Chinese_China.utf8"))
source("code/02_plots.R",encoding="UTF-8")
stopifnot(all(range(z$dev)>=-700 & range(z$dev)<=600),all(range(z$delta)>=-700 & range(z$delta)<=600))
monthly <- aggregate(cbind(hours=rep(1,nrow(d)),high=as.integer(d$cnt>=500))~month,data=transform(d,month=format(date,"%Y-%m")),sum)
save_table(monthly,"monthly")
sgn <- function(x)binom.test(sum(x>0),sum(x!=0))$p.value
print(c(weeks=sgn(dif[,"contrast"]),four_week_blocks=sgn(tapply(dif[1:76,"contrast"],rep(1:19,each=4),mean))))
print(c(sum(d$cnt>=500),sum(z$cnt>=500),sum(d$hr %in% 16:18 & d$cnt>=500)))
