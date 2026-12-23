# Prospective comparison protocol for retrospective data. No Q4 outcomes.
# Jan-Jun 2012 screen by MAE. Lock winner then compare Jul-Sep with no reselection.
library(MASS)
v <- readRDS("results/development.rds")
raw <- read.csv(unz("data/bike.zip","hour.csv"))
raw <- subset(raw,dteday<"2012-10-01")
stopifnot(all(v$dteday==raw$dteday),all(v$hr==raw$hr))
t <- as.integer(as.Date(v$dteday))*24+v$hr
lagged <- function(x,k,fill=0){
 z <- x[match(t-k,t)]
 z[!is.finite(z)] <- fill
 z
}
v$ratio <- pmax(0,(v$profile+10)*exp(v$change)-10)
v$carry <- pmax(0,v$profile+v$delta)
v$moment <- lagged(v$change,1)
v$prior <- lagged(v$change,2)
v$dayerr <- lagged(v$cnt-v$ratio,24)
v$weekerr <- lagged(v$cnt-v$ratio,168)
v$dow <- factor(raw$weekday)
v$rain <- as.integer(lagged(raw$weathersit,1)>=3)
v$tempdiff <- lagged(raw$temp,1)-lagged(raw$temp,25)
v$tempdiff[!((t-25) %in% t)] <- 0
v$humidity <- lagged(raw$hum,1)
v$slope <- v$profile-(v$last-v$delta)
v$slot <- factor(v$hr)
v <- subset(v,ready)
v$m <- substr(v$dteday,1,7)
f1 <- cnt~log1p(profile)+log1p(week)+change*workingday
f2 <- cnt~ratio+profile+week+delta*workingday+slope
f3 <- update(f2,.~.+profile:moment+profile:prior)
f4 <- update(f3,.~.+dayerr+weekerr+profile:dow+slot:workingday)
f5 <- update(f4,.~.+profile:rain+profile:tempdiff+profile:humidity)
forms <- list(blend=f2,trend=f3,cycle=f4,weather=f5)
run <- function(m){
 a <- v[v$m<m,]
 b <- v[v$m==m,]
 old <- glm.nb(f1,data=a)
 stopifnot(old$converged)
 out <- data.frame(day=b$dteday,h=b$hr,y=b$cnt,ratio=b$ratio,carry=b$carry,typical=b$profile,nb=predict(old,b,type="response"))
 for(n in names(forms)){
  fit <- lm(forms[[n]],a)
  stopifnot(!anyNA(coef(fit)))
  out[[n]] <- pmax(0,predict(fit,b))
 }
 stopifnot(all(is.finite(as.matrix(out[,-1]))))
 out
}
score <- function(x)colMeans(abs(as.matrix(x[,-(1:3)])-x$y))
months <- sprintf("2012-%02d",1:9)
screen <- do.call(rbind,lapply(months[1:6],run))
print(score(screen))
winner <- names(which.min(score(screen)[names(forms)]))
print(winner)

stopifnot(winner=="cycle")
# Use the same growing window and no further selection.
review <- do.call(rbind,lapply(months[7:9],run))
allpred <- rbind(screen,review)
monthly <- do.call(rbind,lapply(months,function(m){
 x <- allpred[substr(allpred$day,1,7)==m,]
 data.frame(month=m,n=nrow(x),as.list(score(x)))
}))
print(monthly)
print(score(review))
print(sqrt(colMeans((as.matrix(review[,-(1:3)])-review$y)^2)))
write.csv(monthly,"results/06-plus-monthly.csv",row.names=FALSE)
# Paired circular calendar-day blocks. Positive means improvement.
.Random.seed <- readRDS("code/bootstrap.rds")
daily <- rowsum(cbind(abs(review$nb-review$y)-abs(review$cycle-review$y),
 abs(review$ratio-review$y)-abs(review$cycle-review$y),n=rep(1,nrow(review))),review$day)
N <- nrow(daily)
ci <- do.call(rbind,lapply(c(3,7,14),function(days){
 boot <- replicate(2000,{
 idx <- as.vector(outer(0:(days-1),sample.int(N,ceiling(N/days),TRUE)-1,"+"))[1:N]%%N+1
 s <- colSums(daily[idx,]);s[1:2]/s[3]
 })
 data.frame(days=days,base=c("nb","ratio"),gain=colMeans(daily)[1:2]/mean(daily[,3]),lo=apply(boot,1,quantile,.025),hi=apply(boot,1,quantile,.975))
}))
print(ci)
write.csv(ci,"results/06-plus-ci.csv",row.names=FALSE)
final <- lm(f4,data=v[v$m<"2012-07",])
print(head(coef(final),11))
write.csv(data.frame(term=names(coef(final)),estimate=coef(final)),"results/06-plus-coeff.csv",row.names=FALSE)
write.csv(review[,c("day","h","y","ratio","nb","cycle")],"results/06-plus-review.csv",row.names=FALSE)
print(table(v$m[v$m>="2012-01"]))
summarytab <- do.call(rbind,lapply(list(screen,review),function(x){
 errors <- as.matrix(x[,-(1:3)])-x$y
 data.frame(n=nrow(x),model=colnames(errors),mae=colMeans(abs(errors)),rmse=sqrt(colMeans(errors^2)))
}))
write.csv(summarytab,"results/06-plus-summary.csv",row.names=FALSE)
stopifnot(nrow(screen)==4337,nrow(review)==2208)
# One case audit per review month: matching past hours only.
for(month in months[7:9]){
 j <- which(v$m==month)[1]
 h <- match(paste(v$dteday[j],v$hr[j]),paste(raw$dteday,raw$hr))
 stopifnot(max(v$dteday[v$m<month])<v$dteday[j],all(t[match(t[h]-c(1,2,24,168),t)]<t[h]))
}
