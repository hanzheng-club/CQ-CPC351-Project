# Run from Code in RStudio, using Ctrl+Enter from top to bottom.
# Change output_dir before another run; existing results are never overwritten.
input_dir <- "data"
output_dir <- "outputs/problem1-01"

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


# 2. Select the latest year with enough matched countries for clustering.

complete_data <- data[complete.cases(data), ]
year_counts <- table(complete_data$year)
eligible_years <- as.integer(names(year_counts[year_counts >= 10]))
if (!length(eligible_years)) stop("Need ten complete countries in one year.")
selected_year <- max(eligible_years)
countries <- complete_data[complete_data$year == selected_year, ]
rownames(countries) <- NULL


# 3. Describe the same matched country rows used in the clustering.

descriptive <- data.frame()
for (v in variables) {
  x <- countries[[v]]
  descriptive <- rbind(descriptive, data.frame(variable = v, n = length(x), min = min(x), q1 = unname(quantile(x, 0.25)), median = median(x), mean = mean(x), q3 = unname(quantile(x, 0.75)), max = max(x), sd = sd(x)))
}

write.csv(descriptive, file.path(output_dir, "descriptive_statistics.csv"), row.names = FALSE)

png(file.path(output_dir, "eda.png"), 1200, 900)
par(mfrow = c(2, 2))
hist(countries$ev_sales_share_pct, main = paste0("EV sales share in ", selected_year, " (n = ", nrow(countries), ")"), xlab = "Percent of new cars (%)", col = "#56B4E9")
hist(countries$ev_stock_share_pct, main = paste0("EV stock share in ", selected_year, " (n = ", nrow(countries), ")"), xlab = "Percent of cars in use (%)", col = "#009E73")
plot(countries$ev_sales_share_pct, countries$ev_stock_share_pct, xlab = "EV sales share (%)", ylab = "EV stock share (%)", main = paste0("Matched countries in ", selected_year, " (n = ", nrow(countries), ")"), pch = 19, col = "#0072B2")
plot(counts$year, counts$complete, type = "b", pch = 19, xlab = "Year", ylab = "Complete countries", main = "Complete countries over time (full merged dataset)")
dev.off()


# 4. Compare countries in the selected year, giving each country one observation.

keep <- c(sd(countries$ev_sales_share_pct) > 0, sd(countries$ev_stock_share_pct) > 0)
if (any(!keep)) {
  dropped_features <- variables[!keep]
  cat("Dropped zero-variance clustering feature(s):", paste(dropped_features, collapse = ", "), "\n")
}
if (!any(keep)) stop("No varying features remain.")

# Standardising prevents the more spread-out indicator from dominating distance.
retained_variables <- variables[keep]
x <- scale(countries[retained_variables])
limit <- min(6, nrow(unique(as.data.frame(x))) - 1, nrow(x) - 1)
if (limit < 2) stop("Too few distinct country profiles.")
fits <- list()
scores <- data.frame()
candidate_details <- data.frame()
distances <- as.matrix(dist(x))
for (k in 2:limit) {
  set.seed(351)
  candidate <- kmeans(x, centers = k, nstart = 50, iter.max = 100)
  fits[[as.character(k)]] <- candidate
  # Silhouette compares closeness to the assigned group with the nearest other group.
  silhouettes <- numeric(nrow(x))
  for (i in seq_len(nrow(x))) {
    own <- which(candidate$cluster == candidate$cluster[i])
    own <- setdiff(own, i)
    if (!length(own)) next
    a <- mean(distances[i, own])
    other_distances <- numeric()
    for (g in setdiff(unique(candidate$cluster), candidate$cluster[i])) {
      other_distances <- c(other_distances, mean(distances[i, candidate$cluster == g]))
    }
    b <- min(other_distances)
    if (max(a, b) > 0) silhouettes[i] <- (b - a) / max(a, b)
  }
  scores <- rbind(scores, data.frame(k = k, sse = candidate$tot.withinss, silhouette = mean(silhouettes)))
  size_summary <- paste(sort(as.integer(table(candidate$cluster))), collapse = ",")
  candidate_details <- rbind(candidate_details, data.frame(k = k, sse = candidate$tot.withinss, mean_silhouette = mean(silhouettes), min_silhouette = min(silhouettes), cluster_sizes = size_summary, has_singleton = any(table(candidate$cluster) == 1)))
}

# SSE falls with more groups; the highest silhouette is the explicit selection rule.
k <- scores$k[which.max(scores$silhouette)]
fit <- fits[[as.character(k)]]

order_var <- retained_variables[1]
means <- tapply(countries[[order_var]], fit$cluster, mean)
labels <- match(fit$cluster, order(means))
assignments <- data.frame(countries[c("iso3", "country", "year")], cluster = labels)
profiles <- aggregate(countries[variables], list(cluster = labels), mean)
profiles$n_countries <- as.integer(table(factor(labels, levels = profiles$cluster)))
write.csv(assignments, file.path(output_dir, "clusters.csv"), row.names = FALSE)
write.csv(profiles, file.path(output_dir, "cluster_profiles.csv"), row.names = FALSE)
write.csv(scores, file.path(output_dir, "cluster_selection.csv"), row.names = FALSE)
write.csv(data.frame(variable = retained_variables, center = attr(x, "scaled:center"), scale = attr(x, "scaled:scale")), file.path(output_dir, "cluster_scaling.csv"), row.names = FALSE)

print(scores)
print(profiles)


# 5. Check sensitivity to different starting seeds and record cluster diagnostics.

ref_pairs <- outer(fit$cluster, fit$cluster, "==")
distinct_pairs <- upper.tri(ref_pairs)
stability <- data.frame()
for (seed in c(1, 42, 351)) {
  set.seed(seed)
  repeated <- kmeans(x, k, nstart = 50, iter.max = 100)
  rep_pairs <- outer(repeated$cluster, repeated$cluster, "==")
  agreement <- mean(rep_pairs[distinct_pairs] == ref_pairs[distinct_pairs])
  stability <- rbind(stability, data.frame(seed = seed, sse = repeated$tot.withinss, pair_agreement = agreement))
}

write.csv(stability, file.path(output_dir, "cluster_stability.csv"), row.names = FALSE)

# Record within-cluster spread, z-score extremes, outlier and scaling sensitivity without altering the chosen model.
cluster_spread <- data.frame()
for (g in seq_len(k)) {
  sub <- countries[labels == g, ]
  cluster_spread <- rbind(cluster_spread, data.frame(cluster = g, n_countries = nrow(sub), sales_min = min(sub$ev_sales_share_pct), sales_median = median(sub$ev_sales_share_pct), sales_mean = mean(sub$ev_sales_share_pct), sales_max = max(sub$ev_sales_share_pct), sales_sd = sd(sub$ev_sales_share_pct), stock_min = min(sub$ev_stock_share_pct), stock_median = median(sub$ev_stock_share_pct), stock_mean = mean(sub$ev_stock_share_pct), stock_max = max(sub$ev_stock_share_pct), stock_sd = sd(sub$ev_stock_share_pct)))
}

z_max <- apply(abs(x), 1, max)
z_extremes <- data.frame(countries[c("iso3", "country")], ev_sales_share_pct = countries$ev_sales_share_pct, ev_stock_share_pct = countries$ev_stock_share_pct, max_abs_z = z_max)
z_extremes <- z_extremes[z_extremes$max_abs_z >= 2, ]
z_extremes <- z_extremes[order(-z_extremes$max_abs_z), ]
rownames(z_extremes) <- NULL

# Sensitivity 1: exclude the most extreme standardized observation (diagnostic only).
top_idx <- which.max(z_max)
outlier_iso <- countries$iso3[top_idx]
sub_countries <- countries[-top_idx, ]
sub_keep <- c(sd(sub_countries$ev_sales_share_pct) > 0, sd(sub_countries$ev_stock_share_pct) > 0)
no_outlier_scores <- data.frame()
if (any(sub_keep)) {
  x_sub <- scale(sub_countries[variables[sub_keep]])
  sub_limit <- min(6, nrow(unique(as.data.frame(x_sub))) - 1, nrow(x_sub) - 1)
  sub_dist <- as.matrix(dist(x_sub))
  if (sub_limit >= 2) {
    for (sk in 2:sub_limit) {
      set.seed(351)
      sub_km <- kmeans(x_sub, centers = sk, nstart = 50, iter.max = 100)
      sub_sil <- numeric(nrow(x_sub))
      for (i in seq_len(nrow(x_sub))) {
        own <- setdiff(which(sub_km$cluster == sub_km$cluster[i]), i)
        if (!length(own)) next
        a <- mean(sub_dist[i, own])
        other_d <- numeric()
        for (g in setdiff(unique(sub_km$cluster), sub_km$cluster[i])) {
          other_d <- c(other_d, mean(sub_dist[i, sub_km$cluster == g]))
        }
        b <- min(other_d)
        if (max(a, b) > 0) sub_sil[i] <- (b - a) / max(a, b)
      }
      no_outlier_scores <- rbind(no_outlier_scores, data.frame(k = sk, sse = sub_km$tot.withinss, mean_silhouette = mean(sub_sil), cluster_sizes = paste(sort(as.integer(table(sub_km$cluster))), collapse = ",")))
    }
  }
}

# Sensitivity 2: unscaled k-means at the selected k (diagnostic only).
set.seed(351)
unscaled_km <- kmeans(countries[retained_variables], centers = k, nstart = 50, iter.max = 100)
unscaled_means <- tapply(countries[[order_var]], unscaled_km$cluster, mean)
unscaled_labels <- match(unscaled_km$cluster, order(unscaled_means))
unscaled_pairs <- outer(unscaled_km$cluster, unscaled_km$cluster, "==")
unscaled_agreement <- mean(unscaled_pairs[distinct_pairs] == ref_pairs[distinct_pairs])
unscaled_high <- countries$iso3[unscaled_labels == max(unscaled_labels)]

capture.output(
  cat("Selected year:", selected_year, "| Countries:", nrow(countries), "| Retained features:", paste(retained_variables, collapse = ", "), "\n"),
  cat("Selected k:", k, "| Label ordering variable:", order_var, "\n\n"),
  cat("Candidate k summary (seed = 351, nstart = 50, iter.max = 100):\n"),
  print(candidate_details, row.names = FALSE),
  cat("\nSeed stability (unordered distinct pairs, excluding self-pairs):\n"),
  print(stability, row.names = FALSE),
  cat("\nWithin-cluster spread in original percentage units (selected k):\n"),
  print(cluster_spread, row.names = FALSE),
  cat("\nStandardised observations with |z| >= 2:\n"),
  print(z_extremes, row.names = FALSE),
  cat("\nSensitivity excluding highest-|z| country (", outlier_iso, ", n = ", nrow(sub_countries), ") [diagnostic only]:\n", sep = ""),
  print(no_outlier_scores, row.names = FALSE),
  cat("\nSensitivity without standardisation at k =", k, "[diagnostic only]:\n"),
  cat("Unscaled cluster sizes:", paste(as.integer(table(unscaled_labels)), collapse = ", "), "\n"),
  cat("Pairwise agreement with standardised partition:", round(unscaled_agreement, 6), "\n"),
  cat("Highest-adoption cluster ISO3 (unscaled):", paste(unscaled_high, collapse = ", "), "\n"),
  file = file.path(output_dir, "cluster_diagnostics.txt")
)

stopifnot(
  !anyDuplicated(assignments$iso3),
  nrow(assignments) == nrow(countries),
  sum(profiles$n_countries) == nrow(countries),
  identical(sort(unique(assignments$cluster)), seq_len(k)),
  all(scores$sse >= 0),
  all(scores$silhouette >= -1 & scores$silhouette <= 1),
  nrow(descriptive) == length(variables),
  all(descriptive$n == nrow(countries)),
  isTRUE(all.equal(stability$pair_agreement[stability$seed == 351], 1)),
  isTRUE(all.equal(stability$sse[stability$seed == 351], fit$tot.withinss))
)


# 6. Save labelled figures; dev.off() finishes each image file.

cluster_palette <- c("#0072B2", "#D55E00", "#009E73", "#CC79A7", "#E69F00", "#56B4E9")
point_cols <- cluster_palette[labels]

png(file.path(output_dir, "clusters.png"), 1200, 850)
par(mar = c(5.5, 4.5, 4, 2))
x_max <- max(100, ceiling(max(countries$ev_sales_share_pct) / 10) * 10)
y_max <- max(40, ceiling(max(countries$ev_stock_share_pct) / 5) * 5)
plot(countries$ev_sales_share_pct, countries$ev_stock_share_pct, col = point_cols, pch = 19, cex = 1.15, xlim = c(0, x_max), ylim = c(0, y_max), xlab = "EV sales share (%)", ylab = "EV stock share (%)", main = paste0("Country EV profiles (", selected_year, ", k = ", k, ")"))
grid(col = "gray88", lty = "dotted")
points(countries$ev_sales_share_pct, countries$ev_stock_share_pct, col = point_cols, pch = 19, cex = 1.15)
legend("topleft", legend = paste("Cluster", 1:k), col = cluster_palette[1:k], pch = 19, pt.cex = 1.15, bg = "white")

# Place country labels greedily without overlap, prioritising higher-adoption markets and Malaysia.
usr <- par("usr")
x_span <- usr[2] - usr[1]
y_span <- usr[4] - usr[3]
x_pad <- 0.008 * x_span
y_pad <- 0.014 * y_span
priority <- order(-labels, -(countries$iso3 == "MYS"), -countries$ev_sales_share_pct)
placed_x1 <- numeric()
placed_x2 <- numeric()
placed_y1 <- numeric()
placed_y2 <- numeric()
omitted_labels <- 0L
for (idx in priority) {
  px <- countries$ev_sales_share_pct[idx]
  py <- countries$ev_stock_share_pct[idx]
  lbl <- countries$iso3[idx]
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
    other_pts <- setdiff(seq_len(nrow(countries)), idx)
    overlaps_point <- any(countries$ev_sales_share_pct[other_pts] >= bx1 - 0.004 * x_span & countries$ev_sales_share_pct[other_pts] <= bx2 + 0.004 * x_span & countries$ev_stock_share_pct[other_pts] >= by1 - 0.006 * y_span & countries$ev_stock_share_pct[other_pts] <= by2 + 0.006 * y_span)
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
  mtext(paste0(omitted_labels, " crowded lower-adoption ISO3 labels omitted for legibility; full assignments in clusters.csv"), side = 1, line = 4.2, cex = 0.85, col = "gray35")
}
dev.off()

png(file.path(output_dir, "cluster_selection.png"), 1100, 500)
par(mfrow = c(1, 2))
plot(scores$k, scores$sse, type = "b", pch = 19, col = "#0072B2", xaxt = "n", xlab = "Number of clusters (k)", ylab = "Within-cluster SSE", main = "Elbow inspection")
axis(1, at = scores$k)
abline(v = k, col = "#D55E00", lty = 2)
plot(scores$k, scores$silhouette, type = "b", pch = 19, col = "#0072B2", xaxt = "n", xlab = "Number of clusters (k)", ylab = "Mean silhouette", main = "Separation sensitivity")
axis(1, at = scores$k)
abline(v = k, col = "#D55E00", lty = 2)
points(k, scores$silhouette[scores$k == k], pch = 19, col = "#D55E00", cex = 1.4)
dev.off()

capture.output(sessionInfo(), file = file.path(output_dir, "sessionInfo.txt"))
cat("COMPLETE: Problem 1 outputs saved in", output_dir, "\n")
