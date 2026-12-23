# Independent accounting checks against the saved, unrounded predictions.
z <- readRDS("results/04-replay.rds")
f <- readRDS("results/03-frozen.rds")
load_tab <- function(id)read.csv(paste0("results/04-",id,".csv"))
a <- load_tab("policy")
y <- z$actual
commute <- z$workingday==1 & z$hr %in% c(7:9,16:18)
m <- substr(z$dteday,6,7)
sets <- list(main=z$ready,all=rep(TRUE,nrow(z)),fallback=!z$ready,Oct=z$ready&m=="10",Nov=z$ready&m=="11",Dec=z$ready&m=="12",commute=z$ready&commute,other=z$ready&!commute)
for(i in seq_len(nrow(a))){
 row <- a[i,]
 k <- row$limit
 r <- row$ratio
 t <- subset(f$cuts,limit==k & ratio==r)
 cutoff <- switch(row$method,fixed_prob=.5,direct=k,tuned_prob=t$logit,tuned_count=t$reg)
 v <- if(grepl("prob",row$method))z[[paste0("logit",k)]] else z$nb
 j <- sets[[row$group]]
 mat <- table(factor(y[j]>=k,levels=c(FALSE,TRUE)),factor(v[j]>=cutoff,levels=c(FALSE,TRUE)))
 stopifnot(sum(mat)==row$n,mat[2,1]==row$fn,mat[1,2]==row$fp,mat[2,2]==row$hits,
           sum(mat[,2])==row$alerts,mat[1,2]+r*mat[2,1]==row$loss)
}
iv <- load_tab("intervals")
for(i in seq_len(nrow(iv))){
 a1 <- iv[i,]
 j <- sets[[a1$group]]
 h <- z[[paste0(a1$method,"_hi")]][j];l <- z[[paste0(a1$method,"_lo")]][j]
 stopifnot(all(l<=z$nb[j] & z$nb[j]<=h),sum(y[j]>=l & y[j]<=h)==a1$hits,
  abs(mean(h-l)-a1$width)<1e-8)
}
stopifnot(all(is.na(z$scaled_lo)==!z$ready),sum(z$ready)==2124,nrow(z)==2168)
b <- load_tab("budget")
for(i in 1:nrow(b)){
 rr <- b[i,]
 stopifnot(rr$budget==subset(a,group=="main"&limit==rr$limit&ratio==rr$ratio&method=="tuned_prob")$alerts,
 rr$hits+rr$miss==sum(z$ready & y>=rr$limit),rr$loss==rr$budget-rr$hits+rr$ratio*rr$miss)
}
cat(nrow(a),"policy rows,",nrow(iv),"interval rows,",nrow(b),"budget rows verified.\n")
