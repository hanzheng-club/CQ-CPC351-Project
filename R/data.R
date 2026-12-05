# Reading and validating the two preserved OWID downloads.
validate_data <- function(d) {
  required <- c("country", "iso3", "year", "ev_sales_share_pct", "ev_stock_share_pct")
  if (!all(required %in% names(d))) stop("Missing required columns; use the canonical schema.")
  if (!nrow(d)) stop("No country observations remain.")
  if (anyNA(d[c("country", "iso3", "year")]) || any(!nzchar(d$country)) || any(!grepl("^[A-Z]{3}$", d$iso3))) stop("Invalid country keys.")
  if (!is.numeric(d$year) || any(!is.finite(d$year) | d$year != floor(d$year))) stop("Year must be a finite integer.")
  if (anyDuplicated(d[c("iso3", "year")])) stop("Duplicate country-year keys; inspect the input.")
  for (v in required[4:5]) {
    if (!is.numeric(d[[v]]) || any(!is.na(d[[v]]) & (!is.finite(d[[v]]) | d[[v]] < 0 | d[[v]] > 100))) stop(paste("Invalid percent values in", v))
  }
  d[order(d$iso3, d$year), required]
}
prepare_data <- function(input_path) {
  if (dir.exists(input_path)) {
    read_share <- function(file, value_name) {
      x <- read.csv(file.path(input_path, file), check.names = FALSE, fileEncoding = "UTF-8-BOM")
      if (ncol(x) != 4 || !identical(names(x)[1:3], c("Entity", "Code", "Year"))) stop("Unexpected raw CSV schema.")
      names(x) <- c("country", "iso3", "year", value_name)
      if (anyDuplicated(x[c("country", "year")])) stop("Duplicate raw entity-year keys.")
      x
    }
    a <- read_share("electric-car-sales-share.csv", "ev_sales_share_pct")
    b <- read_share("share-car-stocks-electric.csv", "ev_stock_share_pct")
    # These are the non-country labels present in the audited source files.
    excluded <- c("World", "Europe", "European Union (27)", "Rest of World")
    removed <- rbind(a[a$country %in% excluded, 1:3], b[b$country %in% excluded, 1:3])
    a <- a[!a$country %in% excluded, ]; b <- b[!b$country %in% excluded, ]
    m <- merge(a, b, by = c("iso3", "year"), all = TRUE, suffixes = c("_sales", "_stock"))
    both <- !is.na(m$country_sales) & !is.na(m$country_stock)
    if (any(m$country_sales[both] != m$country_stock[both])) stop("Country labels disagree across sources.")
    d <- data.frame(country = ifelse(is.na(m$country_sales), m$country_stock, m$country_sales), iso3=m$iso3, year=m$year,
                    ev_sales_share_pct=m$ev_sales_share_pct, ev_stock_share_pct=m$ev_stock_share_pct)
    # Counts before filtering are read directly to keep the audit unambiguous.
    raw_counts <- c(raw_sales_rows=nrow(read.csv(file.path(input_path,"electric-car-sales-share.csv"))),
                    raw_stock_rows=nrow(read.csv(file.path(input_path,"share-car-stocks-electric.csv"))), excluded_aggregate_rows=nrow(removed))
  } else {
    if (!file.exists(input_path)) stop("Input does not exist; provide the data directory or canonical CSV.")
    d <- read.csv(input_path, fileEncoding="UTF-8-BOM"); raw_counts <- c(input_rows=nrow(d))
  }
  d <- validate_data(d)
  metrics <- c(raw_counts, accepted_rows=nrow(d), countries=length(unique(d$iso3)), min_year=min(d$year), max_year=max(d$year),
               missing_sales=sum(is.na(d$ev_sales_share_pct)), missing_stock=sum(is.na(d$ev_stock_share_pct)),
               complete_rows=sum(complete.cases(d)), incomplete_rows=sum(!complete.cases(d)))
  list(data=d, coverage=data.frame(metric=names(metrics), value=as.character(metrics)))
}
