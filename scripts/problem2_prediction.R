# Run from Code in RStudio, using Ctrl+Enter from top to bottom.
# Change output_dir before another run; existing results are never overwritten.
input_dir <- "data"
output_dir <- "outputs/problem2-01"

args <- commandArgs(trailingOnly = TRUE)
if (!interactive() && sys.nframe() == 0L && length(args) > 0) {
  if (length(args) != 2) stop("Supply the data directory and a new output directory.")
  input_dir <- args[1]
  output_dir <- args[2]
}

if (dir.exists(output_dir) && length(list.files(output_dir, all.files = TRUE, no.. = TRUE))) stop("Choose an empty output directory.")
if (!dir.exists(output_dir) && !dir.create(output_dir, recursive = TRUE)) stop("Cannot create the output directory.")


# 1. Read both original files and validate them before merging.

sales <- read.csv(file.path(input_dir, "electric-car-sales-share.csv"), check.names = FALSE, fileEncoding = "UTF-8-BOM")
stock <- read.csv(file.path(input_dir, "share-car-stocks-electric.csv"), check.names = FALSE, fileEncoding = "UTF-8-BOM")
for (raw in list(sales, stock)) {
  if (ncol(raw) != 4 || !identical(names(raw)[1:3], c("Entity", "Code", "Year"))) stop("Unexpected source columns.")
  if (anyDuplicated(raw[c("Entity", "Year")])) stop("Duplicate source entity-year keys.")
}

raw_sales_rows <- nrow(sales)
raw_stock_rows <- nrow(stock)
names(sales) <- c("country", "iso3", "year", "ev_sales_share_pct")
names(stock) <- c("country", "iso3", "year", "ev_stock_share_pct")

# Regional totals must not be analysed as individual countries.
excluded <- c("World", "Europe", "European Union (27)", "Rest of World")
excluded_rows <- sum(sales$country %in% excluded) + sum(stock$country %in% excluded)
sales <- sales[!sales$country %in% excluded, ]
stock <- stock[!stock$country %in% excluded, ]

# Full joining exposes unavailable values; missing shares are never replaced with zero.
merged <- merge(sales, stock, by = c("iso3", "year"), all = TRUE, suffixes = c("_sales", "_stock"))
both <- !is.na(merged$country_sales) & !is.na(merged$country_stock)
if (any(merged$country_sales[both] != merged$country_stock[both])) stop("Country labels disagree.")
data <- data.frame(country = ifelse(is.na(merged$country_sales), merged$country_stock, merged$country_sales), iso3 = merged$iso3, year = merged$year, ev_sales_share_pct = merged$ev_sales_share_pct, ev_stock_share_pct = merged$ev_stock_share_pct)
if (!nrow(data) || anyNA(data[c("country", "iso3", "year")]) || any(!nzchar(data$country)) || any(!grepl("^[A-Z]{3}$", data$iso3))) stop("Invalid country identifiers.")
if (!is.numeric(data$year) || any(!is.finite(data$year) | data$year != floor(data$year))) stop("Years must be finite integers.")
if (anyDuplicated(data[c("iso3", "year")])) stop("Duplicate country-year keys.")
variables <- c("ev_sales_share_pct", "ev_stock_share_pct")
for (v in variables) {
  if (!is.numeric(data[[v]]) || any(!is.na(data[[v]]) & (!is.finite(data[[v]]) | data[[v]] < 0 | data[[v]] > 100))) stop(paste("Invalid percentage:", v))
}

data <- data[order(data$iso3, data$year), ]
rownames(data) <- NULL

values <- c(raw_sales_rows = raw_sales_rows, raw_stock_rows = raw_stock_rows, excluded_aggregate_rows = excluded_rows, accepted_rows = nrow(data), countries = length(unique(data$iso3)), min_year = min(data$year), max_year = max(data$year), missing_sales = sum(is.na(data$ev_sales_share_pct)), missing_stock = sum(is.na(data$ev_stock_share_pct)), complete_rows = sum(complete.cases(data)), incomplete_rows = sum(!complete.cases(data)))

coverage <- data.frame(metric = names(values), value = as.character(values))
write.csv(data, file.path(output_dir, "accepted_data.csv"), row.names = FALSE)
write.csv(coverage, file.path(output_dir, "coverage.csv"), row.names = FALSE)
print(coverage)


# 2. Inspect distributions and coverage before interpreting the model.

descriptive <- data.frame()
for (v in variables) {
  x <- data[[v]][!is.na(data[[v]])]
  descriptive <- rbind(descriptive, data.frame(variable = v, n = length(x), min = min(x), q1 = unname(quantile(x, .25)), median = median(x), mean = mean(x), q3 = unname(quantile(x, .75)), max = max(x), sd = sd(x)))
}

counts <- aggregate(cbind(sales = !is.na(data$ev_sales_share_pct), stock = !is.na(data$ev_stock_share_pct), complete = complete.cases(data)) ~ year, data, sum)
write.csv(descriptive, file.path(output_dir, "descriptive_statistics.csv"), row.names = FALSE)
write.csv(counts, file.path(output_dir, "year_coverage.csv"), row.names = FALSE)

png(file.path(output_dir, "eda.png"), 1200, 900)
par(mfrow = c(2, 2))
hist(data$ev_sales_share_pct, main = "EV sales share", xlab = "Percent of new cars", col = "lightblue")
hist(data$ev_stock_share_pct, main = "EV stock share", xlab = "Percent of cars in use", col = "lightgreen")
plot(data$ev_sales_share_pct, data$ev_stock_share_pct, xlab = "Sales share (%)", ylab = "Stock share (%)", main = "All country-year observations")
plot(counts$year, counts$complete, type = "b", xlab = "Year", ylab = "Complete countries", main = "Coverage over time")
dev.off()


# 3. Match current indicators to exactly next year's sales share for the same country.

now <- data[c("iso3", "country", "year", "ev_sales_share_pct", "ev_stock_share_pct")]
now$target_year <- now$year + 1L
future <- data[c("iso3", "year", "ev_sales_share_pct")]
names(future)[2:3] <- c("target_year", "actual_pct")
pairs <- merge(now, future, by = c("iso3", "target_year"))
pairs <- pairs[complete.cases(pairs), ]
pairs <- pairs[order(pairs$target_year, pairs$iso3), ]
stopifnot(all(pairs$target_year == pairs$year + 1L), !anyNA(pairs))
years <- sort(unique(pairs$target_year))
if (length(years) < 4) stop("Need at least four target years.")
test_year <- max(years)
validation_year <- years[length(years) - 1]

# Training precedes validation and testing so future outcomes cannot enter fitting.
train <- pairs[pairs$target_year < validation_year, ]
validation <- pairs[pairs$target_year == validation_year, ]
test <- pairs[pairs$target_year == test_year, ]
if (nrow(train) < 4 || !nrow(validation) || !nrow(test)) stop("Insufficient observations for chronological evaluation.")
stopifnot(max(train$target_year) < min(validation$target_year), max(validation$target_year) < min(test$target_year))


# 4. Evaluate the fixed formula on validation, then refit before the final test.

initial <- lm(actual_pct ~ ev_sales_share_pct + ev_stock_share_pct, data = train, singular.ok = FALSE)
validation_prediction <- predict(initial, validation)
final <- lm(actual_pct ~ ev_sales_share_pct + ev_stock_share_pct, data = rbind(train, validation), singular.ok = FALSE)
test_prediction <- predict(final, test)
metrics <- data.frame()
for (split in c("validation", "test")) {
  if (split == "validation") {
    evaluation <- validation
    estimated <- validation_prediction
  } else {
    evaluation <- test
    estimated <- test_prediction
  }
  # Persistence assumes next year's share equals the current share.
  for (model in c("linear", "persistence")) {
    if (model == "linear") predicted <- estimated else predicted <- evaluation$ev_sales_share_pct
    errors <- evaluation$actual_pct - predicted
    metrics <- rbind(metrics, data.frame(split = split, model = model, n = nrow(evaluation), rmse_pp = sqrt(mean(errors^2)), mae_pp = mean(abs(errors))))
  }
}

predictions <- data.frame(test[c("iso3", "country", "target_year", "actual_pct")], predicted_pct = as.numeric(test_prediction), baseline_pct = test$ev_sales_share_pct)

# Keep raw predictions rather than hiding invalid percentages by clipping them.
predictions$out_of_bounds <- predictions$predicted_pct < 0 | predictions$predicted_pct > 100

splits <- data.frame(split = c("training", "validation", "test"), min_target_year = c(min(train$target_year), validation_year, test_year), max_target_year = c(max(train$target_year), validation_year, test_year), rows = c(nrow(train), nrow(validation), nrow(test)), countries = c(length(unique(train$iso3)), length(unique(validation$iso3)), length(unique(test$iso3))))
write.csv(predictions, file.path(output_dir, "predictions.csv"), row.names = FALSE)
write.csv(metrics, file.path(output_dir, "metrics.csv"), row.names = FALSE)
write.csv(pairs, file.path(output_dir, "prediction_pairs.csv"), row.names = FALSE)
write.csv(splits, file.path(output_dir, "prediction_splits.csv"), row.names = FALSE)
write.csv(data.frame(term = names(coef(final)), estimate = as.numeric(coef(final))), file.path(output_dir, "coefficients.csv"), row.names = FALSE)

capture.output(summary(initial), summary(final), cor(train[variables]), file = file.path(output_dir, "model_summary.txt"))

print(metrics)
stopifnot(isTRUE(all.equal(sqrt(mean((predictions$actual_pct - predictions$predicted_pct)^2)), metrics$rmse_pp[metrics$split == "test" & metrics$model == "linear"])))


# 5. Inspect predictions and residuals; a high fitted R-squared does not ensure forecasting accuracy.

png(file.path(output_dir, "prediction.png"), 1000, 750)
plot(predictions$actual_pct, predictions$predicted_pct, xlab = "Actual EV sales share (%)", ylab = "Predicted EV sales share (%)", main = paste("Final holdout:", test_year), pch = 19)
abline(0, 1, col = "red")
text(predictions$actual_pct, predictions$predicted_pct, labels = predictions$iso3, pos = 3, cex = .65)
dev.off()

png(file.path(output_dir, "residual_diagnostics.png"), 1200, 900)
par(mfrow = c(2, 2))
plot(final)
dev.off()

capture.output(sessionInfo(), file = file.path(output_dir, "sessionInfo.txt"))
cat("COMPLETE: Problem 2 outputs saved in", output_dir, "\n")
