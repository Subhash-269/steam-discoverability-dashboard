# Build the compact data file the Shiny app loads (app/data/steam_app.rds)
# from the cleaned CSVs made by pipeline/prep_steam.py.
# Run from the repo root:  Rscript pipeline/prep_app_data.R

suppressPackageStartupMessages({ library(dplyr); library(readr) })

games <- read_csv("data/steam_games_clean.csv", show_col_types = FALSE) |>
  transmute(
    appid, name, year, price,
    price_tier = factor(price_tier, levels = c("Free", "Under $5", "$5-15", "$15-30", "$30+")),
    reviews, pct_positive, owners_mid,
    platform   = factor(platform, levels = c("Windows only", "Win + one other", "Win + Mac + Linux", "Other")),
    n_languages,
    lang_band  = factor(lang_band, levels = c("0-1", "2-3", "4-7", "8-15", "16+")),
    uses_ai, developer
  )

# Genres shown in the app: game genres plus the two business-model labels
show_genres <- c("Action", "Adventure", "Casual", "Indie", "RPG", "Simulation", "Strategy",
                 "Sports", "Racing", "Massively Multiplayer", "Free To Play", "Early Access")
genres <- read_csv("data/steam_genres_long.csv", show_col_types = FALSE) |>
  filter(genre %in% show_genres, appid %in% games$appid) |>
  mutate(genre = factor(genre, levels = show_genres))

# Tags: only games released 2014-2024 (the set used for hit rates), tags on >= 300
# of those games, adult-content tags left out for a general audience
mature_ids <- games$appid[games$year >= 2014 & games$year <= 2024]
adult <- c("Sexual Content", "Nudity", "Hentai", "NSFW", "Mature")
tags <- read_csv("data/steam_tags_long.csv", show_col_types = FALSE) |>
  filter(appid %in% mature_ids, !tag %in% adult)
keep_tags <- tags |> count(tag) |> filter(n >= 300) |> pull(tag)
tags <- tags |> filter(tag %in% keep_tags) |> mutate(tag = factor(tag))

cat("games:", nrow(games), " genres rows:", nrow(genres), " tag rows:", nrow(tags),
    " tags kept:", length(keep_tags), "\n")
cat("mature games with any tag:", mean(mature_ids %in% tags$appid), "\n")

dir.create("app/data", showWarnings = FALSE)
saveRDS(list(games = games, genres = genres, tags = tags, built = Sys.Date()),
        "app/data/steam_app.rds", compress = "xz")
cat("size MB:", round(file.size("app/data/steam_app.rds") / 1e6, 1), "\n")
