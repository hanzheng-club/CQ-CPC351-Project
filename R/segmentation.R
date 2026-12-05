# Silhouette is calculated explicitly to avoid an extra package.
mean_silhouette <- function(x, groups) {
  distances <- as.matrix(dist(x))
  mean(vapply(seq_len(nrow(x)), function(i) {
    own <- which(groups == groups[i]); own <- setdiff(own,i)
    if (!length(own)) return(0)
    a <- mean(distances[i,own])
    b <- min(vapply(setdiff(unique(groups),groups[i]),function(g) mean(distances[i,groups==g]),numeric(1)))
    if (max(a,b)==0) 0 else (b-a)/max(a,b)
  }, numeric(1)))
}
segment_markets <- function(data, output_dir, seed=351) {
  d <- data[complete.cases(data), ]; counts <- table(d$year)
  eligible <- as.integer(names(counts[counts>=10]))
  if (!length(eligible)) stop("Need at least ten complete countries in one year.")
  year <- max(eligible); d <- d[d$year==year, ]; vars <- c("ev_sales_share_pct","ev_stock_share_pct")
  keep <- vapply(d[vars],sd,numeric(1)) > 0
  if (!any(keep)) stop("No varying cluster features remain.")
  x <- scale(d[vars[keep]])
  limit <- min(6,nrow(unique(as.data.frame(x)))-1,nrow(x)-1)
  if(limit<2) stop("Too few distinct feature profiles.")
  ks <- 2:limit; fits <- list()
  for (k in ks) { set.seed(seed); fits[[as.character(k)]] <- kmeans(x,centers=k,nstart=50,iter.max=100) }
  scores <- data.frame(k=ks,sse=vapply(fits,function(f) f$tot.withinss,numeric(1)),silhouette=vapply(fits,function(f) mean_silhouette(x,f$cluster),numeric(1)))
  k <- scores$k[which.max(scores$silhouette)]; fit <- fits[[as.character(k)]]
  # Relabel by increasing sales share so the profiles are easier to read.
  means <- tapply(d$ev_sales_share_pct,fit$cluster,mean)
  labels <- match(fit$cluster,order(means)); assignments <- data.frame(d[c("iso3","country","year")],cluster=labels)
  profiles <- aggregate(d[vars],list(cluster=labels),mean)
  profiles$n_countries <- as.integer(table(factor(labels,levels=profiles$cluster)))
  write.csv(assignments,file.path(output_dir,"clusters.csv"),row.names=FALSE)
  write.csv(profiles,file.path(output_dir,"cluster_profiles.csv"),row.names=FALSE)
  write.csv(scores,file.path(output_dir,"cluster_selection.csv"),row.names=FALSE)
  write.csv(data.frame(variable=vars[keep],center=attr(x,"scaled:center"),scale=attr(x,"scaled:scale")),file.path(output_dir,"cluster_scaling.csv"),row.names=FALSE)
  png(file.path(output_dir,"clusters.png"),1200,850)
  plot(d$ev_sales_share_pct,d$ev_stock_share_pct,col=labels+1,pch=19,xlab="EV sales share (%)",ylab="EV stock share (%)",main=paste("Country EV profiles:",year," k =",k))
  text(d$ev_sales_share_pct,d$ev_stock_share_pct,labels=d$iso3,pos=3,cex=.65); legend("topleft",legend=paste("Cluster",1:k),col=2:(k+1),pch=19); dev.off()
  png(file.path(output_dir,"cluster_selection.png"),1100,500); par(mfrow=c(1,2))
  plot(scores$k,scores$sse,type="b",xlab="k",ylab="Within-cluster SSE",main="Elbow inspection")
  plot(scores$k,scores$silhouette,type="b",xlab="k",ylab="Mean silhouette",main="Separation sensitivity"); dev.off()
  # Repeat with different seeds; compare co-membership, not arbitrary labels.
  stability <- do.call(rbind,lapply(c(1,42,351),function(s) {
    set.seed(s); f <- kmeans(x,k,nstart=50,iter.max=100)
    data.frame(seed=s,sse=f$tot.withinss,pair_agreement=mean(outer(f$cluster,f$cluster,"==")==outer(fit$cluster,fit$cluster,"==")))
  }))
  write.csv(stability,file.path(output_dir,"cluster_stability.csv"),row.names=FALSE)
  list(assignments=assignments,profiles=profiles,selected_year=year,k=k)
}
