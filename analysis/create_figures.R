#!/usr/bin/env Rscript
# Reproduce the historical figures and aggregate summary from authorized inputs.
source("R/analysis.R")
library(ggplot2)

args <- commandArgs(trailingOnly = TRUE)
data_dir <- if (length(args) >= 1) args[1] else "data"
figure_dir <- if (length(args) >= 2) args[2] else "figures"
output_dir <- if (length(args) >= 3) args[3] else "outputs"
loaded <- load_catalog(data_dir, mode = "historical")
catalog <- loaded$catalog
summary <- brand_summary(catalog)
top <- do.call(rbind, lapply(split(catalog, catalog$brand), select_products,
                            brand = "Both", top_only = TRUE))
top$label <- paste(top$name, top$brand, sep = "|")
top$label <- factor(top$label, levels = top$label[order(top$rating_count)])
strip_brand <- function(x) sub("\\|.*$", "", x)
ink <- "#203345"
palette <- c("Ben & Jerry’s" = "#B35F45", "Talenti" = "#17857D")
note <- "Source: historical course product CSVs. Counts are ratings, not sales or market share."
base <- theme_minimal(base_size = 14) +
  theme(plot.background = element_rect(fill = "white", colour = NA),
        panel.grid.minor = element_blank(), panel.grid.major.y = element_blank(),
        plot.title = element_text(face = "bold", colour = ink, size = 20, margin = margin(b = 6)),
        plot.subtitle = element_text(colour = "#536574", size = 12, margin = margin(b = 15)),
        plot.caption = element_text(colour = "#657480", size = 10, hjust = 0, margin = margin(t = 12)),
        axis.title = element_text(colour = ink, size = 12),
        axis.text = element_text(colour = ink, size = 12),
        strip.text.y.left = element_text(angle = 0, hjust = 0, face = "bold", size = 13, colour = ink),
        plot.margin = margin(18, 22, 18, 18))

p_top <- ggplot(top, aes(x = rating_count, y = label, fill = brand)) +
  geom_col(width = 0.65, show.legend = FALSE) +
  geom_text(aes(label = format(rating_count, big.mark = ",")), hjust = -0.18,
            colour = ink, size = 4.1) +
  facet_grid(brand ~ ., scales = "free_y", space = "free_y", switch = "y") +
  scale_y_discrete(labels = strip_brand) +
  scale_x_continuous(limits = c(0, max(top$rating_count) * 1.13),
                     breaks = seq(0, 1000, 200), expand = expansion(mult = c(0, 0))) +
  scale_fill_manual(values = palette) +
  labs(title = "The most-rated flavors in each brand",
       subtitle = "Five highest-count products per brand · same rating-count scale",
       x = "Recorded product ratings", y = NULL, caption = note) +
  base + theme(strip.placement = "outside")

s <- simulate_votes(select_products(catalog, "Ben & Jerry’s", TRUE), 1000)
votes <- rbind(
  data.frame(name = s$name, values = s$expected_votes, metric = "Expected"),
  data.frame(name = s$name, values = s$simulated_votes, metric = "Simulated")
)
votes$name <- factor(votes$name, levels = rev(s$name))
votes$metric <- factor(votes$metric, levels = c("Expected", "Simulated"))
p_sim <- ggplot(votes, aes(x = values, y = name, fill = metric)) +
  geom_col(position = position_dodge(width = .74), width = .67) +
  geom_text(aes(label = sprintf("%.0f", values)),
            position = position_dodge(width = .74), hjust = -.15,
            colour = ink, size = 4.1) +
  scale_fill_manual(values = c("Expected" = "#7294B4", "Simulated" = "#B35F45")) +
  scale_x_continuous(limits = c(0, max(votes$values) * 1.14),
                     breaks = seq(0, 350, 50), expand = expansion(mult = c(0, 0))) +
  labs(title = "Review-weighted simulation follows the historical mix",
       subtitle = "Example: 1,000 hypothetical votes among Ben & Jerry’s five most-rated flavors",
       x = "Expected or simulated votes", y = NULL, fill = NULL,
       caption = "Weights = product rating count ÷ counts in the selection. Seed = 123; simulated votes are not actual ratings.") +
  base + theme(legend.position = "bottom")

dir.create(figure_dir, recursive = TRUE, showWarnings = FALSE)
dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)
ggsave(file.path(figure_dir, "top-five-by-brand.png"), p_top, width = 12, height = 7.5,
       dpi = 150, bg = "white")
ggsave(file.path(figure_dir, "simulated-votes-example.png"), p_sim, width = 12, height = 6.5,
       dpi = 150, bg = "white")
lines <- c("Historical product catalog summary",
           sprintf("Products: %d | Total recorded ratings: %d", nrow(catalog), sum(catalog$rating_count)),
           sprintf("%s: %d products | %d ratings | mean product rating %.4f | count-weighted rating %.4f",
                   summary$brand,summary$products,summary$rating_count,
                   summary$mean_product_rating,summary$weighted_rating),
           "Most-rated product within each brand:",
           vapply(split(catalog,catalog$brand), function(x) {
             x <- select_products(x,"Both",TRUE)
             sprintf("%s: %s (%d ratings; average %.1f)", x$brand[1], x$name[1],
                     x$rating_count[1], x$rating[1])
           },character(1)),
           "Example: 1,000 simulated votes among five most-rated Ben & Jerry’s products, seed 123.",
           sprintf("%s: expected %.2f | simulated %d", s$name,s$expected_votes,s$simulated_votes),
           "Simulation is hypothetical; weights are rating counts, not ratings scores or market share.",
           sprintf("Runtime: %s | ggplot2 %s", R.version.string, packageVersion("ggplot2")))
writeLines(lines,file.path(output_dir,"historical-summary.txt"))
cat(paste(lines,collapse="\n"),"\n")
