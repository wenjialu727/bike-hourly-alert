# Sensitivity analysis only. Frozen outputs are never modified.
z <- readRDS("results/04-snapshot.rds")
f <- readRDS("results/03-frozen.rds")
k <- 500; r <- 5
cuts <- subset(f$cuts,limit==k & ratio==r)
loss <- function(a)ifelse(z$actual>=k,r*(!a),1*a)
scores <- cbind(MAE_gain=abs(z$ratio-z$actual)-abs(z$nb-z$actual),
 Brier_gain=(z$history500-(z$actual>=k))^2-(z$logit500-(z$actual>=k))^2,
 threshold_gain=loss(z$logit500>=.50)-loss(z$logit500>=cuts$logit),
 count_gain=loss(z$logit500>=cuts$logit)-loss(z$nb>=cuts$reg))
dates <- seq(as.Date('2012-10-01'),as.Date('2012-12-31'),by='day')
idx <- match(as.Date(z$dteday),dates)
j <- z$ready
daily <- matrix(0,length(dates),5)
s <- rowsum(cbind(scores[j,],n=1),idx[j])
daily[as.integer(rownames(s)),] <- s
sensitivity <- function(days){
 .Random.seed <- f$seed
 N <- length(dates)
 res <- replicate(2000,{
  blocks <- sample.int(N,ceiling(N/days),TRUE)-1
  ii <- as.vector(outer(0:(days-1),blocks,"+"))[1:N]%%N+1
  sums <- colSums(daily[ii,])
  sums[1:4]/sums[5]
 })
 data.frame(days=days,metric=colnames(scores),estimate=colMeans(scores[j,]),lower=apply(res,1,quantile,.025),upper=apply(res,1,quantile,.975))
}
out <- do.call(rbind,lapply(c(3,7,14),sensitivity))
original <- read.csv("results/04-uncertainty.csv")
v <- original[c(1,3,5,6),]
stopifnot(max(abs(out$estimate[5:8]-v$mean*c(-1,-1,-1,1)))<1e-10,
 max(abs(out$lower[5:8]-c(-v$upper[1:3],v$lower[4])))<1e-10,
 max(abs(out$upper[5:8]-c(-v$lower[1:3],v$upper[4])))<1e-10)
write.csv(out,"results/06-sensitivity.csv",row.names=FALSE)
print(out)
