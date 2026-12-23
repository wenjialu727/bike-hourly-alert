ink <- "#16393E"; teal <- "#00796D"; amber <- "#BC571A"; muted <- "#48676C"
start <- function(name,title,desc,left=5){
 png(paste0("figures/04-",name,".png"),width=1200,height=630,res=120,type="cairo",bg="white")
 par(mar=c(3.8,left,4.9,2),family="Microsoft YaHei",las=1,fg=ink,col.axis=muted,mgp=c(2.6,.65,0),xaxs="i",yaxs="i",tcl=0)
 plot.new()
 mtext(title,3,2.6,adj=0,font=2,cex=1.28,col=ink)
 mtext(desc,3,1.0,adj=0,cex=.9,col=muted)
}
finish <- function(note){
 mtext(note,1,2.4,adj=0,col=muted,cex=.8)
 dev.off()
}
iv <- read.csv("results/04-intervals.csv")
start("coverage","整体覆盖达到目标，通勤时段仍漏掉约六分之一","实际覆盖率（%）    /    2012 年第四季度    /    虚线为 90% 目标")
plot.window(c(.45,6.55),c(78,101))
axis(2,seq(80,100,5),col=NA)
axis(1,1:6,c("全部","10 月","11 月","12 月","工作日通勤","其他时段"),col=NA)
abline(h=seq(80,100,5),col="#DBE6E4")
abline(h=90,col=muted,lty=2,lwd=2)
legend("topleft",legend=c("固定误差幅度","按预测量调整"),pch=c(17,16),col=c(amber,teal),bty="n",text.col=ink,horiz=TRUE)
for(i in 1:2){
 g <- subset(iv,method==c("fixed","scaled")[i])
 x <- 1:6+c(-.18,.18)[i]
 col <- c(amber,teal)[i]
 points(x,g$coverage*100,pch=c(17,16)[i],col=col,cex=1.5)
 text(x,g$coverage*100,sprintf("%.1f",100*g$coverage),pos=c(1,3)[i],col=col,font=2,cex=.88)
}
finish("2,124 个历史完整小时  ·  工作日通勤为 7–9 点和 16–18 点开始的 354 个小时。44 个回退小时未计算区间。")
s <- subset(read.csv("results/04-policy.csv"),group=="main" & limit==500)
q <- subset(s,ratio==5)
start("loss","把提醒线从 50% 降到 28%，少漏 18 次，多误报 29 次","每小时至少 500 单算高负荷    /    误报计 1 分，漏报计 5 分，总损失越低越好",6.2)
plot.window(c(0,215),c(.4,5))
axis(1,seq(0,200,50),col=NA)
axis(2,4:1,c("概率 ≥ 50%","概率 ≥ 28%","预测 ≥ 500 单","预测 ≥ 460 单"),col=NA,cex.axis=.87)
abline(v=seq(0,200,50),col="#DDE6E6")
legend("topright",legend=c("误报损失","漏报损失"),fill=c(teal,amber),border=NA,bty="n",text.col=ink,horiz=TRUE)
for(i in 1:4){
 j <- 5-i
 rect(0,j-.28,q$fp[i],j+.28,col=teal,border=NA)
 rect(q$fp[i],j-.28,q$loss[i],j+.28,col=amber,border=NA)
 text(q$fp[i]/2,j,q$fp[i],col="white")
 text((q$loss[i]+q$fp[i])/2,j,5*q$fn[i],col="white")
 text(q$loss[i],j,q$loss[i],pos=4,font=2,col=ink)
}
finish("2012 年第四季度  ·  2,124 小时  ·  28% 与 460 单均在 7 月选定。条内数字是损失分数。")
start("cost","漏报越昂贵，沿用固定提醒线的代价越高","横轴为漏报代价倍数，纵轴为同一测试期的综合损失（分）。请在相同倍数下比较策略。")
plot.window(c(.75,10.8),c(30,365))
axis(1,c(1,2,5,10),col=NA);axis(2,seq(50,350,50),col=NA)
abline(h=seq(50,350,50),col="#DFE9E8")
cols <- c("#5B6874",amber,"#8971AC",teal)
for(i in 1:4){
 g <- s[s$method==q$method[i],]
 lines(g$ratio,g$loss,col=cols[i],pch=c(1,17,0,16)[i],type="o",lwd=2.5,lty=c(2,1,3,1)[i])
 text(10,g$loss[4],g$loss[4],pos=4,col=cols[i],cex=.86)
}
legend("topleft",legend=c("概率 50%","按代价选概率线","预测 500 单","按代价选单量线"),col=cols,lty=c(2,1,3,1),pch=c(1,17,0,16),lwd=2,bty="n",text.col=ink)
finish("500 单情景  ·  只计算 1、2、5、10 倍四个情景，连线便于比较。选线均使用 7 月记录。")
