# Data input notes

The historical version expects authorized local copies of:

- `bj_products.csv` (57 products); SHA-256 `537c6d2ff665efbcca237bdd203fa5719206fb4de76000f567b8139c5785dc5a`
- `talenti_products.csv` (45 products); SHA-256 `b15b828ae58e6ad545904c5d7000b11ae245e42371118dbcb50e357824a58e09`

The data was originally downloaded for an ASU DAT 301 lab. Its file names and fields match Tyson Pond's [Kaggle Ice Cream Dataset](https://www.kaggle.com/datasets/tysonpo/ice-cream-dataset) and the [collector's project](https://github.com/tysonpond/ice-cream-data-dashboard). The exact file version and redistribution permissions have not been confirmed. The historical input is therefore local-only and not redistributed. No review-text CSVs are needed or copied into the portfolio.

Required fields in each CSV:

| Column | Meaning |
|---|---|
| `key` | Product identifier, unique within brand |
| `name` | Product name |
| `rating` | Reported average product rating, numeric 1–5 |
| `rating_count` | Reported number of ratings, a nonnegative integer |

The input also contains product descriptions, ingredient lists and other text; the app selects only the four required fields and derives the brand from the file name. The exact raw files are excluded by Git and Shiny deployment ignore rules. Original course files and commercial images are also local-only.

When no historical files are present, the app uses an explicitly synthetic catalog defined in `R/analysis.R`. Synthetic product names, ratings, and counts are invented for the purpose of demonstrating the interface and simulation. They are not associated with actual brands.
