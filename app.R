# Portfolio adaptation of the original DAT 301 Lab 3 Shiny app.
library(shiny)
library(plotly)
source("R/analysis.R", local = TRUE)

loaded <- load_catalog("data", mode = Sys.getenv("FLAVOR_DATA_MODE", "auto"))
catalog <- loaded$catalog
is_demo <- loaded$mode == "demo"
brand_choices <- c("Both", unique(catalog$brand))
palette <- setNames(c("#B35F45", "#17857D"), unique(catalog$brand))

theme_css <- "
body { font-family: system-ui, -apple-system, BlinkMacSystemFont, sans-serif; background: #f6f7f8; color: #203345; }
.container-fluid { max-width: 1440px; padding: 24px; }
h1,h2,h3 { color: #203345; font-weight: 700; }
.hero { background: white; border: 1px solid #e3e7e9; border-radius: 14px; padding: 22px 28px; margin: 0 0 18px; }
.hero h1 { margin: 0 0 8px; font-size: 31px; }
.hero p { color: #536574; font-size: 16px; margin: 0 0 14px; }
.mode { display: inline-block; background: #e8f2ef; color: #11645d; padding: 7px 12px; border-radius: 18px; font-weight: 700; }
.mode.demo { background: #fff0dc; color: #904719; }
.well { background: white; border: 1px solid #e3e7e9; border-radius: 12px; box-shadow: none; }
.card { background: white; border: 1px solid #e3e7e9; border-radius: 12px; padding: 18px; margin: 0 0 16px; }
.caption { color: #536574; line-height: 1.5; }
.metric-summary { color: #203345; font-weight: 600; font-size: 15px; }
.table-responsive { overflow-x: auto; }
"

ui <- fluidPage(
  title = "Flavor Faceoff",
  tags$head(tags$style(HTML(theme_css))),
  tags$div(class = "hero",
    tags$h1("Flavor Faceoff"),
    tags$p(if (is_demo) "Explore a synthetic demonstration of review-weighted voting." else
      "Ben & Jerry’s vs Talenti: historical product ratings and a weighted vote simulation."),
    tags$span(class = if (is_demo) "mode demo" else "mode",
              if (is_demo) "SYNTHETIC DEMO DATA — invented products and counts"
              else "HISTORICAL COURSE DATA — not current sales or market share")
  ),
  sidebarLayout(
    sidebarPanel(width = 3,
      selectInput("brand", "Brand selection", choices = brand_choices, selected = "Both"),
      checkboxInput("showTop", "Only the 5 most-rated selected products", value = TRUE),
      sliderInput("n", "Number of simulated votes", min = 100, max = 10000,
                  value = 1000, step = 100, sep = ","),
      tags$hr(),
      tags$p(class = "caption", "The selected products are ranked by input rating count. ",
             "A simulated vote is sampled with replacement in proportion to that count. ",
             "Changing the slider changes the simulation size, not the input counts."),
      tags$p(class = "caption", "Fixed seed: 123 (for reproducible results).")
    ),
    mainPanel(width = 9,
      tags$div(class = "card",
        tags$h3("Simulated vote distribution"),
        tags$p(class = "metric-summary", textOutput("selectionSummary", inline = TRUE)),
        plotlyOutput("flavorPlot", height = "440px"),
        tags$p(class="caption", "Hover over a bar for the original count, average rating, probability, and simulated votes. ",
               "The chart shows a model of the chosen input counts, not additional customer observations. ",
               "When both brands are selected, the top-five filter is across both brands combined.")
      ),
      tags$div(class = "card",
        tags$h3(if (is_demo) "Synthetic inputs and simulated outcomes" else "Observed data and simulated outcomes"),
        tags$div(class = "table-responsive", tableOutput("summaryTable"))
      ),
      tags$div(class = "card",
        tags$h3("Reading the results"),
        tags$p(class = "caption", if (is_demo) "These product names, ratings and counts are invented only to demonstrate the app. " else "Rating count is a measure of recorded review activity, not unique buyers or sales. ",
               "The rating score is not used as a probability weight. ",
               "The original course app also highlighted two personal favorite flavors; this portfolio removes third-party product imagery.")
      )
    )
  )
)

server <- function(input, output, session) {
  selected <- reactive({
    req(input$brand, !is.null(input$showTop))
    select_products(catalog, input$brand, input$showTop)
  })
  simulation <- reactive({
    req(input$n)
    simulate_votes(selected(), input$n)
  })
  output$selectionSummary <- renderText({
    s <- simulation()
    paste0(nrow(s), " products | ", format(sum(s$rating_count), big.mark = ","),
           if (is_demo) " synthetic ratings in selection | " else " recorded ratings in selection | ", format(sum(s$simulated_votes), big.mark = ","),
           " simulated votes")
  })
  output$flavorPlot <- renderPlotly({
    s <- simulation()
    s$label <- paste(s$name, s$brand, sep = " — ")
    s$label <- factor(s$label, levels = rev(s$label))
    # Limit visible rows on the chart (only) for an all-products view.
    # The table still contains every selected item and model weights use all.
    chart <- head(s, 15)
    chart$label <- factor(as.character(chart$label), levels = rev(as.character(chart$label)))
    chart$hover <- paste0(chart$name, "<br>", chart$brand,
                        "<br>Average rating: ", sprintf("%.1f", chart$rating), "/5",
                        if (is_demo) "<br>Synthetic ratings: " else "<br>Recorded ratings: ", chart$rating_count,
                        "<br>Model probability: ", sprintf("%.1f%%", 100 * chart$weight),
                        "<br>Expected votes: ", sprintf("%.1f", chart$expected_votes),
                        "<br>Simulated votes: ", chart$simulated_votes)
    plot_ly(chart, x = ~simulated_votes, y = ~label, type = "bar",
            orientation = "h", color = ~brand, colors = palette,
            text = ~hover, hoverinfo = "text") |>
      layout(xaxis = list(title = "Simulated votes", rangemode = "tozero"),
             yaxis = list(title = "", automargin = TRUE,
                          categoryorder = "array",
                          categoryarray = levels(chart$label)),
             margin = list(l = 20, r = 10, t = 10, b = 50),
             legend = list(orientation = "h", x = 0, y = -0.15),
             showlegend = TRUE,
             title = list(text = if (nrow(s) > 15L)
               "Showing 15 highest-count products; full table below" else "",
               font = list(size = 12))) |>
      config(displayModeBar = FALSE, responsive = TRUE)
  })
  output$summaryTable <- renderTable({
    s <- simulation()
    result <- data.frame(Product = s$name, Brand = s$brand,
               Rating = sprintf("%.1f", s$rating),
               `Recorded ratings` = format(s$rating_count, big.mark = ","),
               `Model probability` = sprintf("%.1f%%", 100 * s$weight),
               `Expected votes` = sprintf("%.1f", s$expected_votes),
               `Simulated votes` = s$simulated_votes,
               check.names = FALSE)
    if (is_demo) names(result)[names(result) == "Recorded ratings"] <- "Synthetic ratings"
    result
  }, striped = TRUE, bordered = FALSE, spacing = "s")
}

shinyApp(ui = ui, server = server)
