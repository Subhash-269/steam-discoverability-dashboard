# Lost in the Flood: Who Gets Noticed on Steam?

An interactive R Shiny dashboard on **145,101 Steam games (2006–2026)**. It asks one question: when more than 20,000 games come out on Steam each year, which ones actually find players?

**[Open the live dashboard →](https://neelraj.shinyapps.io/steam-discoverability-dashboard/)** (free hosting: the app may take 10–20 seconds to wake up)

![The flood tab: releases per year, hit rate by year, concentration of reviews, hit rate by genre](docs/screenshots/page1_flood.png)

## Key findings

| | |
|---|---|
| **The flood** | Releases grew 3.7× after Steam Direct opened the store in 2017, from 5,720 to 21,351 games in 2025. |
| **The long tail** | The top 1% of games hold 76% of all user reviews. The typical game released 2014–2024 has 14 reviews. |
| **Falling odds** | The share of new games that became hits (500+ reviews) fell from 39% of 2014 releases to 5% of 2024 releases. |
| **Reach** | Games in 8–15 languages are hits 7.6× as often as single-language games. Games on Windows, Mac and Linux are hits 2.1× as often as Windows-only games. |
| **Price** | Games at $15–30 have the highest hit rate (27%). Games under $5 have the lowest (7%). |
| **Genre and tags** | Massively multiplayer (20%) and RPG (14%) lead. Casual is lowest (6%), even though it is the fastest-growing genre. Moddable, co-op and open-world survival games are hits 3–4× as often as average. |
| **AI disclosure** | 44% of 2026 releases disclose generative-AI use, up from 2% in 2023. Among 2024 releases, AI-disclosing games became hits about half as often (2.9% vs. 5.6%). |

These are associations, not causes. Larger studios translate, port and charge more all at once.

## The dashboard

Three tabs, four filters (release years, genre, price tier, and the review threshold that defines a "hit"), 4 KPI cards and 10 interactive charts. Chart titles state the finding and update with the filters, and hovering shows exact counts.

| Tab | What it shows |
|---|---|
| **1 · The flood** | Releases per year, hit rate by release year, share of reviews held by the top games, hit rate by genre |
| **2 · What breaks through** | Hit rate by languages, platforms and price; player tags above and below average; AI disclosure trend and hit rate |
| **About the data** | Source, cleaning steps, definitions, limitations, and the most-reviewed games in the current selection |

![What breaks through tab](docs/screenshots/page2_breaks_through.png)

## Run it locally

Requires R 4.3 or later.

```r
install.packages(c("shiny", "bslib", "bsicons", "dplyr", "ggplot2", "ggiraph", "scales"))
shiny::runApp("app")
```

The app reads `app/data/steam_app.rds` (4.8 MB), which is included, so it runs straight after cloning.

## Rebuild the data from scratch

The raw dataset (about 530 MB as CSV) is not stored in this repo. To rebuild:

1. Download `games.csv` from the [Steam Games Dataset on Kaggle](https://www.kaggle.com/datasets/fronkongames/steam-games-dataset) into `data/raw/`.
2. Clean it (Python 3.10+, pandas, numpy):
   ```bash
   python pipeline/prep_steam.py data/raw/games.csv data
   ```
   This writes `steam_games_clean.csv`, `steam_genres_long.csv`, `steam_tags_long.csv` and [`cleaning_log.md`](data/cleaning_log.md).
3. Build the compact app file (R, with `dplyr` and `readr`):
   ```bash
   Rscript pipeline/prep_app_data.R
   ```
4. Optional: `python pipeline/eda.py data/raw/games.csv eda_output.md` prints the exploratory numbers behind the story.

The Kaggle dataset is updated over time, so a fresh download will give slightly different numbers. The figures here come from the snapshot downloaded on 13 December 2026 (155,369 entries, 46 columns).

## Method in brief

- **Cleaning:** removed playtests (8,145), soundtracks, entries with no genre, software and video tools (1,784), and releases before 2006, leaving 145,101 games. Full step counts are in [data/cleaning_log.md](data/cleaning_log.md).
- **Attention = user reviews.** Steam does not publish sales, and owner counts come only as wide ranges, so reviews (positive + negative) are the measure of attention.
- **Hit = 500+ reviews.** The pattern is the same at 100 and 1,000, and the threshold can be changed in the dashboard.
- **Hit rates use 2014–2024 releases** (89,012 games). Review counts are largely missing for games released after early 2025, and newer games have had less time to collect reviews.

**Limitations:** reviews are a proxy for sales; the release date is the full-release date, so Early Access games appear late; delisted games are missing; about 17% of 2014–2024 games have no player tags.

## Write-up and slides

- [Report (PDF)](docs/report.pdf): dataset, audiences, key questions, and the reasoning behind each chart. LaTeX source in [report/](report/).
- [Slide deck (PDF)](docs/deck.pdf): a 14-slide walkthrough of the story. Built with [deck/build_deck.js](deck/build_deck.js) (`cd deck && npm install && npm run build`).

## Repository layout

```
app/        Shiny dashboard (app.R), compact data file, Steam logo
pipeline/   prep_steam.py (cleaning), eda.py (exploration), prep_app_data.R (app data)
data/       cleaning log; raw and cleaned CSVs are rebuilt locally and git-ignored
docs/       report and deck PDFs, dashboard screenshots
report/     LaTeX source of the report
deck/       pptxgenjs script that builds the slide deck
```

## Data and credits

- Data: *Steam Games Dataset* by Fronkon Games, [Kaggle](https://www.kaggle.com/datasets/fronkongames/steam-games-dataset), MIT license. Collected from the Steam Store API and SteamSpy.
- Steam logo from Wikimedia Commons. Steam is a trademark of Valve Corporation. This is an independent analysis, not affiliated with or endorsed by Valve.

## License

Code is released under the [MIT License](LICENSE).
