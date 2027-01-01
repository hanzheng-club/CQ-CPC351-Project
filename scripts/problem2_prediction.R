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

sales_path <- file.path(input_dir, "electric-car-sales-share.csv")
stock_path <- file.path(input_dir, "share-car-stocks-electric.csv")
if (!dir.exists(input_dir)) stop(paste("Input directory does not exist:", input_dir))
if (!file.exists(sales_path)) stop(paste("Missing required sales-share file:", sales_path))
if (!file.exists(stock_path)) stop(paste("Missing required stock-share file:", stock_path))

if (file.exists(output_dir) && !dir.exists(output_dir)) stop("Output path must be a directory.")
if (dir.exists(output_dir) && length(list.files(output_dir, all.files = TRUE, no.. = TRUE))) stop("Choose an empty output directory.")


# 1. Read both original files and validate them before merging.

sales <- read.csv(sales_path, check.names = FALSE, fileEncoding = "UTF-8-BOM")
stock <- read.csv(stock_path, check.names = FALSE, fileEncoding = "UTF-8-BOM")
expected_sales_cols <- c("Entity", "Code", "Year", "Share of new cars that are electric")
expected_stock_cols <- c("Entity", "Code", "Year", "Share of car stocks that are electric")
if (ncol(sales) != 4 || !identical(names(sales), expected_sales_cols)) stop("Unexpected sales-share source columns.")
if (ncol(stock) != 4 || !identical(names(stock), expected_stock_cols)) stop("Unexpected stock-share source columns.")
for (raw in list(sales, stock)) {
  if (anyDuplicated(raw[c("Entity", "Year")])) stop("Duplicate source entity-year keys.")
}

if (!dir.exists(output_dir) && !dir.create(output_dir, recursive = TRUE)) stop("Cannot create the output directory.")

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
if (!nrow(data) || anyNA(data[c("country", "iso3", "year")]) || any(!nzchar(trimws(data$country))) || any(!grepl("^[A-Z]{3}$", data$iso3))) stop("Invalid country identifiers.")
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
counts <- aggregate(cbind(sales = !is.na(data$ev_sales_share_pct), stock = !is.na(data$ev_stock_share_pct), complete = complete.cases(data)) ~ year, data, sum)
write.csv(data, file.path(output_dir, "accepted_data.csv"), row.names = FALSE)
write.csv(coverage, file.path(output_dir, "coverage.csv"), row.names = FALSE)
write.csv(counts, file.path(output_dir, "year_coverage.csv"), row.names = FALSE)
print(coverage)


# 2. Match current indicators to next year's sales share and split chronologically.

now <- data[c("iso3", "country", "year", "ev_sales_share_pct", "ev_stock_share_pct")]
now$target_year <- now$year + 1L
future <- data[c("iso3", "year", "ev_sales_share_pct")]
names(future)[2:3] <- c("target_year", "actual_pct")
pairs <- merge(now, future, by = c("iso3", "target_year"))
pairs <- pairs[complete.cases(pairs), ]
pairs <- pairs[order(pairs$target_year, pairs$iso3), ]
rownames(pairs) <- paste(pairs$iso3, pairs$target_year, sep = "_")
stopifnot(all(pairs$target_year == pairs$year + 1L), !anyNA(pairs), !anyDuplicated(rownames(pairs)))

years <- sort(unique(pairs$target_year))
if (length(years) < 4) stop("Need at least four target years.")
test_year <- max(years)
validation_year <- years[length(years) - 1]

# Training precedes validation and testing so future outcomes cannot enter EDA or fitting.
train <- pairs[pairs$target_year < validation_year, ]
validation <- pairs[pairs$target_year == validation_year, ]
test <- pairs[pairs$target_year == test_year, ]
if (nrow(train) < 4 || !nrow(validation) || !nrow(test)) stop("Insufficient observations for chronological evaluation.")
stopifnot(
  max(train$target_year) < min(validation$target_year),
  max(validation$target_year) < min(test$target_year),
  nrow(train) + nrow(validation) + nrow(test) == nrow(pairs)
)

splits <- data.frame(split = c("training", "validation", "test"), min_target_year = c(min(train$target_year), validation_year, test_year), max_target_year = c(max(train$target_year), validation_year, test_year), rows = c(nrow(train), nrow(validation), nrow(test)), countries = c(length(unique(train$iso3)), length(unique(validation$iso3)), length(unique(test$iso3))))
write.csv(pairs, file.path(output_dir, "prediction_pairs.csv"), row.names = FALSE)
write.csv(splits, file.path(output_dir, "prediction_splits.csv"), row.names = FALSE)


# 3. Explore the initial training pairs before fitting the model.

eda_variables <- c("ev_sales_share_pct", "ev_stock_share_pct", "actual_pct")
descriptive <- data.frame()
for (v in eda_variables) {
  x <- train[[v]]
  descriptive <- rbind(descriptive, data.frame(variable = v, n = length(x), min = min(x), q1 = unname(quantile(x, 0.25)), median = median(x), mean = mean(x), q3 = unname(quantile(x, 0.75)), max = max(x), sd = sd(x)))
}

write.csv(descriptive, file.path(output_dir, "descriptive_statistics.csv"), row.names = FALSE)
stopifnot(nrow(descriptive) == 3, all(descriptive$n == nrow(train)))

png(file.path(output_dir, "eda.png"), 1200, 900)
par(mfrow = c(2, 2))
train_label <- paste0("n = ", nrow(train), ", targets ", min(train$target_year), "-", max(train$target_year))
hist(train$ev_sales_share_pct, main = paste0("Training EV sales share at t (", train_label, ")"), xlab = "Current sales share (%)", col = "#56B4E9")
hist(train$ev_stock_share_pct, main = paste0("Training EV stock share at t (", train_label, ")"), xlab = "Current stock share (%)", col = "#009E73")
plot(train$ev_sales_share_pct, train$actual_pct, xlim = c(0, 100), ylim = c(0, 100), xlab = "Current EV sales share at t (%)", ylab = "Next-year EV sales share at t+1 (%)", main = paste0("Training predictor vs target (", train_label, ")"), pch = 19, col = rgb(0, 0.45, 0.70, 0.55))
abline(0, 1, col = "#D55E00", lty = 2, lwd = 1.6)
legend("topleft", legend = c("Training pair", "No-change line (y = x)"), col = c(rgb(0, 0.45, 0.70, 0.8), "#D55E00"), pch = c(19, NA), lty = c(NA, 2), lwd = c(NA, 1.6), bg = "white")
plot(counts$year, counts$complete, type = "b", pch = 19, xlab = "Year", ylab = "Complete countries", main = "Complete countries over time (full merged dataset)")
dev.off()


# 4. Evaluate the fixed formula on validation, then refit before the final test.

initial <- lm(actual_pct ~ ev_sales_share_pct + ev_stock_share_pct, data = train, singular.ok = FALSE)
validation_prediction <- predict(initial, validation)
final_data <- rbind(train, validation)
final <- lm(actual_pct ~ ev_sales_share_pct + ev_stock_share_pct, data = final_data, singular.ok = FALSE)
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

validation_predictions <- data.frame(validation[c("iso3", "country", "target_year", "actual_pct")], predicted_pct = as.numeric(validation_prediction), baseline_pct = validation$ev_sales_share_pct)
validation_predictions$out_of_bounds <- validation_predictions$predicted_pct < 0 | validation_predictions$predicted_pct > 100

predictions <- data.frame(test[c("iso3", "country", "target_year", "actual_pct")], predicted_pct = as.numeric(test_prediction), baseline_pct = test$ev_sales_share_pct)

# Keep raw predictions rather than hiding invalid percentages by clipping them.
predictions$out_of_bounds <- predictions$predicted_pct < 0 | predictions$predicted_pct > 100

write.csv(predictions, file.path(output_dir, "predictions.csv"), row.names = FALSE)
write.csv(validation_predictions, file.path(output_dir, "validation_predictions.csv"), row.names = FALSE)
write.csv(metrics, file.path(output_dir, "metrics.csv"), row.names = FALSE)
write.csv(data.frame(term = names(coef(final)), estimate = as.numeric(coef(final))), file.path(output_dir, "coefficients.csv"), row.names = FALSE)

# Record multicollinearity (VIF), influential observations, and pre-holdout sensitivity evidence.
cor_train <- cor(train[variables])
cor_final <- cor(final_data[variables])
vif_train <- 1 / (1 - cor_train[1, 2]^2)
vif_final <- 1 / (1 - cor_final[1, 2]^2)

cooks_vals <- cooks.distance(final)
lev_vals <- hatvalues(final)
resid_vals <- resid(final)
fitted_vals <- fitted(final)
influence_table <- data.frame(pair_id = rownames(final_data), iso3 = final_data$iso3, year = final_data$year, target_year = final_data$target_year, ev_sales_share_pct = final_data$ev_sales_share_pct, ev_stock_share_pct = final_data$ev_stock_share_pct, actual_pct = final_data$actual_pct, fitted_pct = as.numeric(fitted_vals), residual_pp = as.numeric(resid_vals), leverage = as.numeric(lev_vals), cooks_distance = as.numeric(cooks_vals))
influence_table <- influence_table[order(-influence_table$cooks_distance), ]
rownames(influence_table) <- NULL
top_influential <- head(influence_table, 10)

# Diagnostic sensitivity on the train+validation fit when excluding Cook's D > 1 rows (no test tuning).
high_cook <- cooks_vals > 1
if (any(high_cook)) {
  final_no_high_cook <- lm(actual_pct ~ ev_sales_share_pct + ev_stock_share_pct, data = final_data[!high_cook, ], singular.ok = FALSE)
  coef_sensitivity <- data.frame(term = names(coef(final)), initial_train = as.numeric(coef(initial)), final_train_val = as.numeric(coef(final)), final_excl_cooks_gt1 = as.numeric(coef(final_no_high_cook)))
} else {
  coef_sensitivity <- data.frame(term = names(coef(final)), initial_train = as.numeric(coef(initial)), final_train_val = as.numeric(coef(final)))
}

val_errors <- data.frame(validation_predictions[c("iso3", "country", "target_year", "actual_pct", "predicted_pct", "baseline_pct")], error_pp = validation_predictions$actual_pct - validation_predictions$predicted_pct)
top_val_errors <- head(val_errors[order(-abs(val_errors$error_pp)), ], 5)
test_errors <- data.frame(predictions[c("iso3", "country", "target_year", "actual_pct", "predicted_pct", "baseline_pct")], error_pp = predictions$actual_pct - predictions$predicted_pct)
top_test_errors <- head(test_errors[order(-abs(test_errors$error_pp)), ], 5)

capture.output(
  cat("=== Initial training model (targets ", min(train$target_year), "-", max(train$target_year), ", n = ", nrow(train), ") ===\n", sep = ""),
  summary(initial),
  cat("\n=== Final refitted model (targets ", min(final_data$target_year), "-", max(final_data$target_year), ", n = ", nrow(final_data), ") ===\n", sep = ""),
  summary(final),
  cat("\n=== Predictor correlation and Variance Inflation Factor (VIF) ===\n"),
  cat("Initial training correlation matrix (n =", nrow(train), "):\n"),
  print(cor_train),
  cat("Initial training VIF (both predictors):", round(vif_train, 4), "\n\n"),
  cat("Final refit correlation matrix (n =", nrow(final_data), "):\n"),
  print(cor_final),
  cat("Final refit VIF (both predictors):", round(vif_final, 4), "\n\n"),
  cat("=== Coefficient stability and Cook's D > 1 sensitivity (train+validation only) ===\n"),
  cat("Observations with Cook's D > 1 in final fit:", sum(high_cook), ifelse(any(high_cook), paste0(" (", paste(rownames(final_data)[high_cook], collapse = ", "), ")"), ""), "\n"),
  print(coef_sensitivity, row.names = FALSE),
  cat("\n=== Top 10 influential observations in final fit (by Cook's distance) ===\n"),
  print(top_influential, row.names = FALSE),
  cat("\n=== Out-of-bounds prediction counts ===\n"),
  cat("Validation (", validation_year, ") out_of_bounds: ", sum(validation_predictions$out_of_bounds), " / ", nrow(validation_predictions), "\n", sep = ""),
  cat("Test (", test_year, ") out_of_bounds: ", sum(predictions$out_of_bounds), " / ", nrow(predictions), "\n\n", sep = ""),
  cat("=== Largest absolute errors: Validation (", validation_year, ") ===\n", sep = ""),
  print(top_val_errors, row.names = FALSE),
  cat("\n=== Largest absolute errors: Test (", test_year, ") ===\n", sep = ""),
  print(top_test_errors, row.names = FALSE),
  file = file.path(output_dir, "model_summary.txt")
)

print(metrics)
stopifnot(
  nrow(validation_predictions) == nrow(validation),
  nrow(predictions) == nrow(test),
  !anyNA(validation_predictions),
  !anyNA(predictions),
  !anyNA(metrics),
  isTRUE(all.equal(sqrt(mean((validation_predictions$actual_pct - validation_predictions$predicted_pct)^2)), metrics$rmse_pp[metrics$split == "validation" & metrics$model == "linear"])),
  isTRUE(all.equal(mean(abs(validation_predictions$actual_pct - validation_predictions$predicted_pct)), metrics$mae_pp[metrics$split == "validation" & metrics$model == "linear"])),
  isTRUE(all.equal(sqrt(mean((validation_predictions$actual_pct - validation_predictions$baseline_pct)^2)), metrics$rmse_pp[metrics$split == "validation" & metrics$model == "persistence"])),
  isTRUE(all.equal(mean(abs(validation_predictions$actual_pct - validation_predictions$baseline_pct)), metrics$mae_pp[metrics$split == "validation" & metrics$model == "persistence"])),
  isTRUE(all.equal(sqrt(mean((predictions$actual_pct - predictions$predicted_pct)^2)), metrics$rmse_pp[metrics$split == "test" & metrics$model == "linear"])),
  isTRUE(all.equal(mean(abs(predictions$actual_pct - predictions$predicted_pct)), metrics$mae_pp[metrics$split == "test" & metrics$model == "linear"])),
  isTRUE(all.equal(sqrt(mean((predictions$actual_pct - predictions$baseline_pct)^2)), metrics$rmse_pp[metrics$split == "test" & metrics$model == "persistence"])),
  isTRUE(all.equal(mean(abs(predictions$actual_pct - predictions$baseline_pct)), metrics$mae_pp[metrics$split == "test" & metrics$model == "persistence"]))
)


# 5. Inspect predictions and residuals; a high fitted R-squared does not ensure forecasting accuracy.

png(file.path(output_dir, "prediction.png"), 1050, 820)
par(mar = c(5.5, 4.5, 4, 2))
axis_max <- max(100, ceiling(max(c(predictions$actual_pct, predictions$predicted_pct)) / 10) * 10)
plot(predictions$actual_pct, predictions$predicted_pct, xlim = c(0, axis_max), ylim = c(0, axis_max), xlab = "Actual EV sales share (%)", ylab = "Predicted EV sales share (%)", main = paste0("Final holdout predictions (", test_year, ", n = ", nrow(predictions), ")"), pch = 19, col = "#0072B2", cex = 1.1)
grid(col = "gray88", lty = "dotted")
abline(0, 1, col = "#D55E00", lty = 2, lwd = 1.8)
points(predictions$actual_pct, predictions$predicted_pct, pch = 19, col = "#0072B2", cex = 1.1)
legend("topleft", legend = c(paste0("Test country (", test_year, ")"), "Identity line: predicted = actual (y = x)"), col = c("#0072B2", "#D55E00"), pch = c(19, NA), lty = c(NA, 2), lwd = c(NA, 1.8), bg = "white")

# Place ISO3 labels without overlap, prioritising largest errors, Norway and Malaysia.
usr <- par("usr")
x_span <- usr[2] - usr[1]
y_span <- usr[4] - usr[3]
x_pad <- 0.008 * x_span
y_pad <- 0.012 * y_span
abs_err <- abs(predictions$actual_pct - predictions$predicted_pct)
priority <- order(-(predictions$iso3 %in% c("NOR", "MYS")), -abs_err, -predictions$actual_pct)
placed_x1 <- numeric()
placed_x2 <- numeric()
placed_y1 <- numeric()
placed_y2 <- numeric()
omitted_labels <- 0L
for (idx in priority) {
  px <- predictions$actual_pct[idx]
  py <- predictions$predicted_pct[idx]
  lbl <- predictions$iso3[idx]
  lw <- strwidth(lbl, cex = 0.72)
  lh <- strheight(lbl, cex = 0.72)
  chosen_pos <- NA_integer_
  chosen_box <- NULL
  for (cand_pos in c(3L, 4L, 2L, 1L)) {
    if (cand_pos == 3L) {
      bx1 <- px - lw / 2
      bx2 <- px + lw / 2
      by1 <- py + y_pad
      by2 <- py + y_pad + lh
    } else if (cand_pos == 4L) {
      bx1 <- px + x_pad
      bx2 <- px + x_pad + lw
      by1 <- py - lh / 2
      by2 <- py + lh / 2
    } else if (cand_pos == 2L) {
      bx1 <- px - x_pad - lw
      bx2 <- px - x_pad
      by1 <- py - lh / 2
      by2 <- py + lh / 2
    } else {
      bx1 <- px - lw / 2
      bx2 <- px + lw / 2
      by1 <- py - y_pad - lh
      by2 <- py - y_pad
    }
    in_bounds <- bx1 >= usr[1] && bx2 <= usr[2] && by1 >= usr[3] && by2 <= usr[4]
    if (!in_bounds) next
    overlaps_label <- length(placed_x1) > 0 && any(!(bx2 + 0.004 * x_span < placed_x1 | bx1 - 0.004 * x_span > placed_x2 | by2 + 0.006 * y_span < placed_y1 | by1 - 0.006 * y_span > placed_y2))
    if (overlaps_label) next
    other_pts <- setdiff(seq_len(nrow(predictions)), idx)
    overlaps_point <- any(predictions$actual_pct[other_pts] >= bx1 - 0.004 * x_span & predictions$actual_pct[other_pts] <= bx2 + 0.004 * x_span & predictions$predicted_pct[other_pts] >= by1 - 0.006 * y_span & predictions$predicted_pct[other_pts] <= by2 + 0.006 * y_span)
    if (!overlaps_point) {
      chosen_pos <- cand_pos
      chosen_box <- c(bx1, bx2, by1, by2)
      break
    }
  }
  if (!is.na(chosen_pos)) {
    text(px, py, labels = lbl, pos = chosen_pos, offset = 0.4, cex = 0.72)
    placed_x1 <- c(placed_x1, chosen_box[1])
    placed_x2 <- c(placed_x2, chosen_box[2])
    placed_y1 <- c(placed_y1, chosen_box[3])
    placed_y2 <- c(placed_y2, chosen_box[4])
  } else {
    omitted_labels <- omitted_labels + 1L
  }
}
if (omitted_labels > 0L) {
  mtext(paste0(omitted_labels, " crowded lower-share ISO3 labels omitted for legibility; full predictions in predictions.csv"), side = 1, line = 4.2, cex = 0.85, col = "gray35")
}
dev.off()

png(file.path(output_dir, "residual_diagnostics.png"), 1200, 900)
par(mfrow = c(2, 2))
plot(final)
dev.off()

capture.output(sessionInfo(), file = file.path(output_dir, "sessionInfo.txt"))
cat("COMPLETE: Problem 2 outputs saved in", output_dir, "\n")
