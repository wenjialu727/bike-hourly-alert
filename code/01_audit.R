# Run from project root. Never use the final quarter in development.
options(warn=2)
read_dev <- function(file) {
 z <- unz("data/bike.zip",file)
 on.exit(close(z))
 open(z,"r")
 lines <- readLines(z,warn=FALSE)
 dates <- sub("^[^,]+,([^,]+),.*","\\1",lines[-1])
 stopifnot(all(grepl("^[0-9]{4}-[0-9]{2}-[0-9]{2}$",dates)))
 read.csv(text=paste(c(lines[1],lines[-1][dates<"2012-10-01"]),collapse="\n"))
}
d <- read_dev("hour.csv")
day <- read_dev("day.csv")
key <- as.integer(as.Date(d$dteday))*24+d$hr
stopifnot(!anyNA(d),!anyDuplicated(key),all(diff(key)>0),all(d$hr %in% 0:23),
 all(d$cnt>=0),all(d$cnt==d$registered+d$casual),
 all(d$workingday==(!(d$weekday %in% c(0,6)) & d$holiday==0)),
 !anyDuplicated(day$dteday),all(d$dteday<"2012-10-01"))
daily <- aggregate(cnt~dteday,d,sum)
stopifnot(identical(day$dteday,daily$dteday),all(day$cnt==daily$cnt))
missing <- setdiff(seq(min(key),max(key)),key)
gap <- data.frame(date=as.Date(missing%/%24,origin="1970-01-01"),hour=missing%%24)
write.csv(gap,"results/gaps.csv",row.names=FALSE)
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
x <- features(key,d$cnt,d$workingday)
# Adversarial check: replace targets and future measurements at several origins.
for(j in c(750,5000,which(d$dteday=="2012-07-01")[1],nrow(d))){
 y <- d$cnt
 y[j:length(y)] <- 99999
 trial <- features(key[1:j],y[1:j],d$workingday[1:j])
 stopifnot(isTRUE(all.equal(x[j,],trial[j,],check.attributes=FALSE)))
}
period <- ifelse(d$dteday<"2012-07-01","train",ifelse(d$dteday<"2012-08-01","calibration","review"))
ready <- complete.cases(x)
audit <- function(s){
 z <- period==s
 data.frame(period=s,rows=sum(z),complete=sum(z & ready),fallback=sum(z & !ready),
  no_last=sum(z & is.na(x$last)),no_week=sum(z & is.na(x$week)),no_profile=sum(z & is.na(x$profile)),
  no_delta=sum(z & is.na(x$delta)))
}
tab <- do.call(rbind,lapply(unique(period),audit))
stopifnot(all(tab$complete==c(12677,744,1464)))
stopifnot(all(is.na(x$last)==(!((key-1) %in% key))),all(is.na(x$week)==(!((key-168) %in% key))))
write.csv(tab,"results/audit.csv",row.names=FALSE)
out <- data.frame(d[,c("dteday","hr","workingday")],x,period,ready,cnt=d$cnt)
saveRDS(out,"results/development.rds")
# Training-only upper outer fence by hour and working-day status.
train <- subset(out,period=="train")
fence <- ave(train$cnt,train$hr,train$workingday,FUN=function(y) as.numeric(quantile(y,.75))+3*IQR(y))
unusual <- train[train$cnt>fence,c("dteday","hr","workingday","cnt")]
write.csv(unusual,"results/high-tail.csv",row.names=FALSE)
print(tab)
print(table(gap$hour))
cat("hours",length(key),"days",nrow(day),"gaps",nrow(gap),"days with gaps",length(unique(gap$date)),"high_tail",nrow(unusual),"missing before 6",sum(gap$hour<6),"\n")
cat("range",range(d$cnt),"\n")

