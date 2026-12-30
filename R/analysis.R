# Shared analysis functions for the Flavor Faceoff portfolio adaptation.
# Uses only historical product key, name, rating and rating_count.
# No review text, customer identities or product imagery are needed.

read_products <- function(path, brand) {
  raw <- read.csv(path, check.names = FALSE, stringsAsFactors = FALSE,
                  fileEncoding = "UTF-8-BOM", na.strings = c("", "NA"))
  required <- c("key", "name", "rating", "rating_count")
  if (!all(required %in% names(raw))) {
    stop("Missing required columns in ", basename(path), ": ",
         paste(setdiff(required, names(raw)), collapse = ", "), call. = FALSE)
  }
  out <- raw[, required, drop = FALSE]
  out$brand <- brand
  out$key <- trimws(out$key)
  out$name <- trimws(out$name)
  out$rating <- suppressWarnings(as.numeric(out$rating))
  out$rating_count <- suppressWarnings(as.numeric(out$rating_count))
  out
}

validate_catalog <- function(catalog) {
  if (!nrow(catalog)) stop("Catalog has no products.", call. = FALSE)
  if (anyNA(catalog$key) || anyNA(catalog$name) || anyNA(catalog$brand) ||
      any(!nzchar(catalog$key)) || any(!nzchar(catalog$name)) ||
      any(!nzchar(catalog$brand))) {
    stop("Product identifiers, names and brands must be nonempty.", call. = FALSE)
  }
  if (anyDuplicated(paste(catalog$brand, catalog$key, sep = "|"))) {
    stop("Duplicate product keys within a brand.", call. = FALSE)
  }
  if (any(!is.finite(catalog$rating) | catalog$rating < 1 | catalog$rating > 5)) {
    stop("Ratings must be numeric and between 1 and 5.", call. = FALSE)
  }
  if (any(!is.finite(catalog$rating_count) | catalog$rating_count < 0 |
          catalog$rating_count != floor(catalog$rating_count))) {
    stop("Rating counts must be nonnegative integers.", call. = FALSE)
  }
  if (sum(catalog$rating_count) <= 0) {
    stop("At least one positive historical rating count is required.", call. = FALSE)
  }
  catalog
}

demo_catalog <- function() {
  # Explicitly invented data, not observed products or company claims.
  data.frame(key = paste0("demo_", 1:12),
             name = c("Vanilla Swirl", "Chocolate Chunk", "Berry Ripple",
                      "Caramel Flake", "Mint Crunch", "Coffee Scoop",
                      "Cocoa Crumble", "Lemon Sorbet", "Maple Ripple",
                      "Peach Freeze", "Coconut Cream", "Pistachio Twist"),
             rating = c(4.2, 4.6, 4.1, 4.0, 4.5, 3.8,
                        4.6, 4.0, 4.4, 3.9, 4.3, 4.1),
             rating_count = c(70, 180, 92, 51, 108, 33,
                              135, 89, 112, 44, 61, 94),
             brand = rep(c("Demo Brand A", "Demo Brand B"), each = 6),
             stringsAsFactors = FALSE)
}

load_catalog <- function(data_dir = "data", mode = "auto") {
  if (!mode %in% c("auto", "historical", "demo")) stop("Invalid data mode.")
  paths <- file.path(data_dir, c("bj_products.csv", "talenti_products.csv"))
  exists <- file.exists(paths)
  if (mode == "demo" || (mode == "auto" && !any(exists))) {
    return(list(catalog = validate_catalog(demo_catalog()), mode = "demo"))
  }
  if (!all(exists)) {
    stop("Historical mode requires both bj_products.csv and talenti_products.csv. ",
         "Use demo mode without historical files.", call. = FALSE)
  }
  catalog <- rbind(read_products(paths[1], "Ben & Jerry’s"),
                   read_products(paths[2], "Talenti"))
  list(catalog = validate_catalog(catalog), mode = "historical")
}

select_products <- function(catalog, brand = "Both", top_only = TRUE) {
  if (!brand %in% c("Both", unique(catalog$brand))) {
    stop("Unknown brand selection.", call. = FALSE)
  }
  out <- if (brand == "Both") catalog else catalog[catalog$brand == brand, ]
  out <- out[order(-out$rating_count, out$brand, out$name, out$key), ]
  if (isTRUE(top_only)) out <- head(out, 5)
  if (!nrow(out) || sum(out$rating_count) <= 0) {
    stop("Selected products have no usable rating counts.", call. = FALSE)
  }
  out
}

simulate_votes <- function(products, n = 1000L, seed = 123L) {
  if (length(n) != 1L || !is.finite(n) || n < 100 || n > 10000 ||
      n != floor(n)) stop("Simulated votes must be a whole number from 100 to 10,000.",
                         call. = FALSE)
  products$weight <- products$rating_count / sum(products$rating_count)
  # Sampling product indexes instead of names prevents collisions across brands.
  set.seed(seed)
  votes <- sample.int(nrow(products), size = as.integer(n),
                      replace = TRUE, prob = products$weight)
  products$simulated_votes <- tabulate(votes, nbins = nrow(products))
  products$expected_votes <- n * products$weight
  products$simulated_share <- products$simulated_votes / n
  products
}

brand_summary <- function(catalog) {
  do.call(rbind, lapply(split(catalog, catalog$brand), function(subset) {
    data.frame(brand = subset$brand[1],
               products = nrow(subset),
               rating_count = sum(subset$rating_count),
               mean_product_rating = mean(subset$rating),
               weighted_rating = if(sum(subset$rating_count)>0)
                 weighted.mean(subset$rating, subset$rating_count) else NA_real_,
               stringsAsFactors = FALSE)
  }))
}
