# Flavor Faceoff: Ice Cream Ratings & Vote Simulation

**Shannon Storts · Interactive data analysis · R, Shiny, Plotly**

Which ice cream flavors received the most ratings, and what would a hypothetical vote distribution look like if we sampled products in proportion to their historical rating counts?

**[View the original 2025 Shiny app →](https://sos222.shinyapps.io/topbrand_icecream_analysis/)**  
The original public deployment was verified live on December 30, 2026. That link is the original coursework, not this portfolio adaptation.

This project began as my independent DAT 301 Lab 3 coursework at Arizona State University in April 2025. I created a Shiny app comparing Ben & Jerry’s and Talenti, featuring a brand selector, top-five filter, simulation-size slider, interactive Plotly bar chart, and product table. This later AI-assisted portfolio refinement keeps the underlying weighted simulation, adds catalog validation, clear separation of observed data and simulated results, reproducible tests, and a synthetic demonstration that runs without the historical CSV files.

## Historical findings

The two historical product tables contain 102 products and 12,028 recorded ratings. These counts reflect the archived dataset, not current sales or market share.

| Brand | Products | Recorded ratings | Mean product rating | Count-weighted rating* |
|---|---:|---:|---:|---:|
| Ben & Jerry’s | 57 | 7,954 | 4.33 / 5 | 4.31 / 5 |
| Talenti | 45 | 4,074 | 4.36 / 5 | 4.33 / 5 |

\*The count-weighted mean uses each product's published, rounded rating multiplied by its rating count. It is an approximation, not a recalculated average of individual review scores.

### Most-rated products

![The five highest recorded rating counts per brand, displayed on the same horizontal scale.](figures/top-five-by-brand.png)

- Ben & Jerry’s: Chocolate Chip Cookie Dough, 983 ratings (4.6/5).
- Talenti: Caramel Cookie Crunch Gelato, 334 ratings (4.2/5).

These happen to be the two personal favorites featured in the original app. They are the most-rated products within their respective brands in this dataset, **not** necessarily the highest-rated flavors, best sellers or most-preferred products overall.

### A reproducible simulation

![Expected and simulated vote totals for a sample of 1,000 hypothetical votes among five historical Ben and Jerry's products.](figures/simulated-votes-example.png)

For the five most-rated Ben & Jerry’s products, the original 1,000-vote simulation produces exactly 307, 290, 197, 120 and 86 votes, respectively, in descending rating-count order (fixed seed 123). The refactored version reproduces those same counts. See the [aggregate analysis output](outputs/historical-summary.txt).

## How the app works

1. Load and validate the product identifiers, names, average ratings and counts.
2. Select one brand or both brands. The optional top-five filter retains products with the largest rating counts **across the selected products**, not separately by brand.
3. For each selected product, compute its model probability as its rating count divided by the sum of the selected products' rating counts.
4. Sample the requested 100–10,000 hypothetical votes with replacement using those probabilities and a fixed random seed (123). Expected votes equal the selected sample size times the model probability.
5. Show the result in an interactive bar chart and table, separating the average rating, input rating count, model probability, expected votes and simulated votes.

Product identity is handled using brand and key rather than joining solely on flavor name. In the full-catalog view, the chart displays at most the 15 highest-count products for readability; **the simulation and table include every selected product**.

The model illustrates weighted random sampling. It does not estimate market demand or independently predict sales or popularity: its expected outcome follows the historical counts by design. Changing the slider changes sample size and sampling variability, not the original ratings.

## Run locally

Prerequisites: R, Shiny, Plotly, and ggplot2. Verified with R 4.5.2, Shiny 1.12.0, Plotly 4.11.0 and ggplot2 4.0.1. To install missing packages separately in R, use `install.packages(c("shiny", "plotly", "ggplot2"))`.

From the project root:

```bash
Rscript -e 'shiny::runApp(".", host="127.0.0.1", launch.browser=TRUE)'
```

- With both authorized historical CSVs in `data/`, the app loads the original Ben & Jerry’s and Talenti product catalog.
- Without those CSVs, the app automatically uses **clearly labeled synthetic demo products, ratings and counts** from two fictitious brands. The demo is runnable without access to the original dataset.
- To force synthetic mode even on a machine with the historical files, set the mode in R:

```r
Sys.setenv(FLAVOR_DATA_MODE = "demo")
shiny::runApp(".", host = "127.0.0.1", launch.browser = TRUE)
```

## Reproduce the charts and run tests

With authorized historical product CSVs in `data/`:

```bash
Rscript analysis/create_figures.R data figures outputs
```

Run the automated tests in either mode:

```bash
Rscript tests/test_app.R
```

The tests cover input validation, deterministic sampling, vote-total and probability conservation, individual brand and top-five filters, slider values, and the actual Shiny plot and table. The historical checks run only when both local datasets are present. The new app was also opened in Chrome on a local loopback server; the brand dropdown, filter, and slider were visually and interactively verified.

## Data attribution & limitations

The original course files match the product schema and brand-specific file names of the [Ice Cream Dataset by Tyson Pond on Kaggle](https://www.kaggle.com/datasets/tysonpo/ice-cream-dataset). The associated [collector's project](https://github.com/tysonpond/ice-cream-data-dashboard) describes a historical collection of four ice cream brands. This portfolio uses only two authorized local product tables from the course; I did not collect or scrape the original reviews. The exact archived dataset version and redistribution rights have not been verified.

For that reason, raw product data, review text and user information are not included in the publish-ready files. The original third-party product images and coursework copy are likewise excluded. [Data notes](data/README.md) identify the input schema and file hashes. Source material is historical, not representative of all customers or present-day offerings, and recorded counts can vary with product age, site traffic, review behavior and missing data. No independent sales or survey data are available, so the analysis is descriptive rather than a measure of brand preference.

## Project structure

```text
app.R                         Shiny UI and reactive server
R/analysis.R                  Validated data loading and weighted sampling
analysis/create_figures.R      Reproducible historical visualizations
tests/test_app.R               Model and Shiny-reactivity tests
data/README.md                 Input schema and attribution
figures/                       Two historical analytical figures
outputs/historical-summary.txt Aggregate results and example simulation
.gitignore / .rscignore        Exclude private source assets and raw inputs
```

The original course materials remain unchanged in the education archive. The separate local-only `original_coursework/` directory contains a preserved copy of the original app and its required assets. The app and analysis here are a later portfolio adaptation, not a new claim about the original course submission.
