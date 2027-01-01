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


# 2. Select the latest year with enough matched countries for clustering.

complete_data <- data[complete.cases(data), ]
year_counts <- table(complete_data$year)
eligible_years <- as.integer(names(year_counts[year_counts >= 10]))
if (!length(eligible_years)) stop("Need ten complete countries in one year.")
selected_year <- max(eligible_years)
countries <- complete_data[complete_data$year == selected_year, ]


# 3. Describe the same matched country rows used in the clustering.

descriptive <- data.frame()
for (v in variables) {
  x <- countries[[v]]
  descriptive <- rbind(descriptive, data.frame(variable = v, n = length(x), min = min(x), q1 = unname(quantile(x, .25)), median = median(x), mean = mean(x), q3 = unname(quantile(x, .75)), max = max(x), sd = sd(x)))
}

counts <- aggregate(cbind(sales = !is.na(data$ev_sales_share_pct), stock = !is.na(data$ev_stock_share_pct), complete = complete.cases(data)) ~ year, data, sum)
write.csv(descriptive, file.path(output_dir, "descriptive_statistics.csv"), row.names = FALSE)
write.csv(counts, file.path(output_dir, "year_coverage.csv"), row.names = FALSE)

png(file.path(output_dir, "eda.png"), 1200, 900)
par(mfrow = c(2, 2))
hist(countries$ev_sales_share_pct, main = paste("EV sales share in", selected_year), xlab = "Percent of new cars", col = "lightblue")
hist(countries$ev_stock_share_pct, main = paste("EV stock share in", selected_year), xlab = "Percent of cars in use", col = "lightgreen")
plot(countries$ev_sales_share_pct, countries$ev_stock_share_pct, xlab = "Sales share (%)", ylab = "Stock share (%)", main = paste("Matched countries in", selected_year))
plot(counts$year, counts$complete, type = "b", xlab = "Year", ylab = "Complete countries", main = "Coverage over time")
dev.off()


# 4. Compare countries in the selected year, giving each country one observation.

keep <- c(sd(countries$ev_sales_share_pct) > 0, sd(countries$ev_stock_share_pct) > 0)
if (!any(keep)) stop("No varying features remain.")

# Standardising prevents the more spread-out indicator from dominating distance.
x <- scale(countries[variables[keep]])
limit <- min(6, nrow(unique(as.data.frame(x))) - 1, nrow(x) - 1)
if (limit < 2) stop("Too few distinct country profiles.")
fits <- list()
scores <- data.frame()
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
}

# SSE falls with more groups; the highest silhouette is the explicit selection rule.
k <- scores$k[which.max(scores$silhouette)]
fit <- fits[[as.character(k)]]

means <- tapply(countries$ev_sales_share_pct, fit$cluster, mean)
labels <- match(fit$cluster, order(means))
assignments <- data.frame(countries[c("iso3", "country", "year")], cluster = labels)
profiles <- aggregate(countries[variables], list(cluster = labels), mean)
profiles$n_countries <- as.integer(table(factor(labels, levels = profiles$cluster)))
write.csv(assignments, file.path(output_dir, "clusters.csv"), row.names = FALSE)
write.csv(profiles, file.path(output_dir, "cluster_profiles.csv"), row.names = FALSE)
write.csv(scores, file.path(output_dir, "cluster_selection.csv"), row.names = FALSE)
write.csv(data.frame(variable = variables[keep], center = attr(x, "scaled:center"), scale = attr(x, "scaled:scale")), file.path(output_dir, "cluster_scaling.csv"), row.names = FALSE)

print(scores)
print(profiles)


# 4. Check sensitivity to different starting seeds without comparing arbitrary labels.

stability <- data.frame()
for (seed in c(1, 42, 351)) {
  set.seed(seed)
  repeated <- kmeans(x, k, nstart = 50, iter.max = 100)
  agreement <- mean(outer(repeated$cluster, repeated$cluster, "==") == outer(fit$cluster, fit$cluster, "=="))
  stability <- rbind(stability, data.frame(seed = seed, sse = repeated$tot.withinss, pair_agreement = agreement))
}

write.csv(stability, file.path(output_dir, "cluster_stability.csv"), row.names = FALSE)
stopifnot(!anyDuplicated(assignments$iso3), nrow(assignments) == nrow(countries), sum(profiles$n_countries) == nrow(countries))


# 5. Save labelled figures; dev.off() finishes each image file.

png(file.path(output_dir, "clusters.png"), 1200, 850)
plot(countries$ev_sales_share_pct, countries$ev_stock_share_pct, col = labels + 1, pch = 19, xlab = "EV sales share (%)", ylab = "EV stock share (%)", main = paste("Country EV profiles:", selected_year, " k =", k))
text(countries$ev_sales_share_pct, countries$ev_stock_share_pct, labels = countries$iso3, pos = 3, cex = .65)
legend("topleft", legend = paste("Cluster", 1:k), col = 2:(k + 1), pch = 19)
dev.off()

png(file.path(output_dir, "cluster_selection.png"), 1100, 500)
par(mfrow = c(1, 2))
plot(scores$k, scores$sse, type = "b", xlab = "k", ylab = "Within-cluster SSE", main = "Elbow inspection")
plot(scores$k, scores$silhouette, type = "b", xlab = "k", ylab = "Mean silhouette", main = "Separation sensitivity")
dev.off()

capture.output(sessionInfo(), file = file.path(output_dir, "sessionInfo.txt"))
cat("COMPLETE: Problem 1 outputs saved in", output_dir, "\n")
