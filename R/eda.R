# Exploratory summaries and plots; no outliers removed automatically.
explore_data <- function(d, out) {
  variables <- c("ev_sales_share_pct", "ev_stock_share_pct")
  desc <- do.call(rbind, lapply(variables, function(v) {
    x <- d[[v]]; x <- x[!is.na(x)]
    data.frame(variable=v, n=length(x), min=min(x), q1=unname(quantile(x,.25)), median=median(x), mean=mean(x), q3=unname(quantile(x,.75)), max=max(x), sd=sd(x))
  }))
  write.csv(desc,file.path(out,"descriptive_statistics.csv"),row.names=FALSE)
  counts <- aggregate(cbind(sales=!is.na(d$ev_sales_share_pct), stock=!is.na(d$ev_stock_share_pct), complete=complete.cases(d)) ~ year, d, sum)
  write.csv(counts,file.path(out,"year_coverage.csv"),row.names=FALSE)
  png(file.path(out,"eda.png"),width=1200,height=900); par(mfrow=c(2,2))
  hist(d$ev_sales_share_pct,main="EV sales share",xlab="Percent of new cars",col="lightblue")
  hist(d$ev_stock_share_pct,main="EV stock share",xlab="Percent of cars in use",col="lightgreen")
  plot(d$ev_sales_share_pct,d$ev_stock_share_pct,xlab="Sales share (%)",ylab="Stock share (%)",main="All country-year observations")
  plot(counts$year,counts$complete,type="b",xlab="Year",ylab="Complete countries",main="Coverage over time"); dev.off()
  invisible(desc)
}
