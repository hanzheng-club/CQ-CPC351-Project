make_pairs <- function(d) {
  now <- d[c("iso3","country","year","ev_sales_share_pct","ev_stock_share_pct")]
  now$target_year <- now$year+1L
  future <- d[c("iso3","year","ev_sales_share_pct")]; names(future)[2:3] <- c("target_year","actual_pct")
  p <- merge(now,future,by=c("iso3","target_year"))
  p <- p[complete.cases(p), ]; p[order(p$target_year,p$iso3), ]
}
error_metrics <- function(actual,predicted) c(rmse_pp=sqrt(mean((actual-predicted)^2)),mae_pp=mean(abs(actual-predicted)))
predict_adoption <- function(data,output_dir) {
  pairs <- make_pairs(data); years <- sort(unique(pairs$target_year))
  if(length(years)<4) stop("Need at least four target years.")
  test_year <- max(years); validation_year <- years[length(years)-1]
  train <- pairs[pairs$target_year<validation_year, ]; val <- pairs[pairs$target_year==validation_year, ]; test <- pairs[pairs$target_year==test_year, ]
  fit_model <- function(d) {
    if(nrow(d)<4) stop("Too few training observations.")
    lm(actual_pct ~ ev_sales_share_pct + ev_stock_share_pct,data=d,singular.ok=FALSE)
  }
  initial <- fit_model(train); val_pred <- predict(initial,val)
  # Formula is fixed before inspecting the final holdout; validation is not the test.
  final <- fit_model(rbind(train,val)); test_pred <- predict(final,test)
  rows <- function(split,d,p) {
    a <- error_metrics(d$actual_pct,p); b <- error_metrics(d$actual_pct,d$ev_sales_share_pct)
    data.frame(split=split,model=c("linear","persistence"),n=nrow(d),rmse_pp=c(a[1],b[1]),mae_pp=c(a[2],b[2]))
  }
  metrics <- rbind(rows("validation",val,val_pred),rows("test",test,test_pred))
  predictions <- data.frame(test[c("iso3","country","target_year","actual_pct")],predicted_pct=as.numeric(test_pred),baseline_pct=test$ev_sales_share_pct)
  predictions$out_of_bounds <- predictions$predicted_pct<0 | predictions$predicted_pct>100
  write.csv(predictions,file.path(output_dir,"predictions.csv"),row.names=FALSE)
  write.csv(metrics,file.path(output_dir,"metrics.csv"),row.names=FALSE)
  write.csv(pairs,file.path(output_dir,"prediction_pairs.csv"),row.names=FALSE)
  write.csv(data.frame(split=c("training","validation","test"),min_target_year=c(min(train$target_year),validation_year,test_year),max_target_year=c(max(train$target_year),validation_year,test_year),rows=c(nrow(train),nrow(val),nrow(test)),countries=c(length(unique(train$iso3)),length(unique(val$iso3)),length(unique(test$iso3)))),file.path(output_dir,"prediction_splits.csv"),row.names=FALSE)
  write.csv(data.frame(term=names(coef(final)),estimate=as.numeric(coef(final))),file.path(output_dir,"coefficients.csv"),row.names=FALSE)
  capture.output(summary(initial),summary(final),cor(train[c("ev_sales_share_pct","ev_stock_share_pct")]),file=file.path(output_dir,"model_summary.txt"))
  png(file.path(output_dir,"prediction.png"),1000,750)
  plot(predictions$actual_pct,predictions$predicted_pct,xlab="Actual EV sales share (%)",ylab="Predicted EV sales share (%)",main=paste("Final holdout:",test_year),pch=19); abline(0,1,col="red"); text(predictions$actual_pct,predictions$predicted_pct,labels=predictions$iso3,pos=3,cex=.65); dev.off()
  png(file.path(output_dir,"residual_diagnostics.png"),1200,900); par(mfrow=c(2,2)); plot(final); dev.off()
  capture.output(sessionInfo(),file=file.path(output_dir,"sessionInfo.txt"))
  list(predictions=predictions,metrics=metrics)
}
