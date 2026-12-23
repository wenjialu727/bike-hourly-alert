# Export frozen results only, without re-estimation. Output to temporary build directory.
args <- commandArgs(TRUE)
stopifnot(length(args)==1)
d <- readRDS("results/03-development.rds")
z <- readRDS("results/04-replay.rds")
f <- readRDS("results/03-frozen.rds")
b <- d$data
b$actual <- b$cnt
b$nb <- d$fore$nb
w <- sqrt(b$nb+1)*f$quantiles["nb","scaled"]
b$scaled_lo <- pmax(0,floor(b$nb-w))
b$scaled_hi <- ceiling(b$nb+w)
for(k in names(d$prob)) b[[paste0("logit",k)]] <- d$prob[[k]]$logit
cols <- c("dteday","hr","workingday","last","week","profile","nb","scaled_lo","scaled_hi","actual",paste0("logit",f$limits))
x <- rbind(b[,cols],z[,cols])
stopifnot(nrow(x)==4376,!anyDuplicated(paste(x$dteday,x$hr)))
write.csv(x,file.path(args[1],"rows.csv"),row.names=FALSE)
# Reference values for independent testing of the JS engine
j <- b$period=="review"
cases <- do.call(rbind,lapply(f$limits,function(k){
 p <- b[[paste0("logit",k)]][j]
 y <- b$actual[j]>=k
 do.call(rbind,lapply(1:99,function(g)data.frame(k=k,g=g,fp=sum(p>=g/100 & !y),fn=sum(p<g/100 & y))))
}))
write.csv(cases,"results/05-reference.csv",row.names=FALSE)
