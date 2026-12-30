#!/usr/bin/env Rscript
# Run from project root: Rscript tests/test_app.R
source("R/analysis.R")

expect_error <- function(expr) {
  stopifnot(inherits(tryCatch(force(expr), error = identity), "error"))
}

demo <- load_catalog(mode = "demo")$catalog
stopifnot(nrow(demo) == 12L, nrow(select_products(demo, "Both", TRUE)) == 5L,
          nrow(select_products(demo, "Demo Brand B", FALSE)) == 6L)
for (brand in c("Both", unique(demo$brand))) {
  for (top in c(TRUE, FALSE)) {
    data <- select_products(demo, brand, top)
    for (n in c(100L, 1000L, 4500L, 10000L)) {
      s <- simulate_votes(data, n)
      stopifnot(sum(s$simulated_votes) == n, all(s$simulated_votes >= 0),
                abs(sum(s$weight) - 1) < 1e-10,
                abs(sum(s$expected_votes) - n) < 1e-7,
                identical(s$simulated_votes, simulate_votes(data, n)$simulated_votes),
                identical(s$rating_count, data$rating_count))
    }
  }
}
# Reject malformed catalog/invalid vote counts; use brand+key identity.
bad <- demo; bad$rating[1] <- 9
expect_error(validate_catalog(bad))
bad <- demo; bad$rating_count[1] <- -1
expect_error(validate_catalog(bad))
expect_error(validate_catalog(rbind(demo, demo[1, ])))
expect_error(simulate_votes(demo, 10001))
same_name <- demo; same_name$name[1:2] <- "Duplicate display name"
stopifnot(sum(simulate_votes(validate_catalog(same_name),1000)$simulated_votes)==1000)

# A repository clone with no raw data can run in demo mode.
empty <- tempfile("flavor-demo-")
dir.create(empty)
stopifnot(load_catalog(empty,mode="auto")$mode == "demo")
expect_error(load_catalog(empty,mode="historical"))

Sys.setenv(FLAVOR_DATA_MODE="demo")
source("app.R")
shiny::testServer(server, {
  session$setInputs(brand="Both",showTop=TRUE,n=1000)
  stopifnot(nrow(simulation())==5L,sum(simulation()$simulated_votes)==1000,
            grepl("synthetic ratings",output$selectionSummary),
            grepl("Synthetic ratings",output$summaryTable),
            grepl("Simulated votes",output$flavorPlot))
  session$setInputs(showTop=FALSE)
  stopifnot(nrow(simulation())==12L)
  session$setInputs(brand="Demo Brand B",n=4500)
  stopifnot(nrow(simulation())==6L,sum(simulation()$simulated_votes)==4500,
            sum(simulation()$rating_count)==535,
            grepl("4,500 simulated votes",output$selectionSummary))
})
cat("PASS: synthetic model, validations, Shiny brand/filter/slider, table and plot.\n")

if (all(file.exists(file.path("data", c("bj_products.csv","talenti_products.csv"))))) {
  historical <- load_catalog(mode="historical")$catalog
  stats <- brand_summary(historical)
  stopifnot(nrow(historical)==102L,
            identical(as.integer(stats$products), c(57L,45L)),
            identical(as.integer(stats$rating_count), c(7954L,4074L)))
  bj <- simulate_votes(select_products(historical,"Ben & Jerry’s",TRUE),1000)
  stopifnot(identical(bj$simulated_votes,c(307L,290L,197L,120L,86L)),
            bj$rating_count[1]==983)
  Sys.setenv(FLAVOR_DATA_MODE="historical")
  source("app.R")
  shiny::testServer(server,{
    session$setInputs(brand="Both",showTop=TRUE,n=1000)
    stopifnot(nrow(simulation())==5L,sum(simulation()$simulated_votes)==1000,
              grepl("recorded ratings",output$selectionSummary),
              grepl("Recorded ratings",output$summaryTable),
              grepl("Simulated votes",output$flavorPlot))
    session$setInputs(brand="Talenti",showTop=FALSE,n=2300)
    stopifnot(nrow(simulation())==45L,sum(simulation()$simulated_votes)==2300,
              sum(simulation()$rating_count)==4074)
  })
  cat("PASS: historical catalog counts, original 1,000-vote sample, and historical Shiny controls.\n")
} else {
  cat("SKIP: historical checks need the two authorized local CSVs.\n")
}
