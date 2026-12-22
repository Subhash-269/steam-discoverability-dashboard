"""Clean the Steam Games Dataset (fronkongames/steam-games-dataset) for the dashboard.

Usage: python pipeline/prep_steam.py <raw games.csv> <output data dir>

Outputs (in <output data dir>):
  steam_games_clean.csv   one row per game in scope
  steam_genres_long.csv   appid, genre      (one row per game x genre)
  steam_tags_long.csv     appid, tag        (one row per game x tag)
  cleaning_log.md         row counts at each step, for the report
"""
import ast
import os
import sys

import numpy as np
import pandas as pd

pd.set_option("future.no_silent_downcasting", True)

src, outdir = sys.argv[1], sys.argv[2]
os.makedirs(outdir, exist_ok=True)

HIT_REVIEWS = 500          # "reached an audience"
MATURE = (2014, 2024)      # years with reliable review data and >= ~2 years on sale
RELIABLE_BEFORE = "2025-04-01"  # review counts look incomplete after this date

log = []


def step(msg, d):
    log.append((msg, len(d)))
    return d


raw = pd.read_csv(src, low_memory=False)
df = step("Raw file", raw)

# 1. Parse dates
df = df.assign(release_date=pd.to_datetime(df["Release date"], errors="coerce", format="mixed"))
df = step("Drop rows with unparseable release date", df[df.release_date.notna()])

# 2. Remove non-game / incomplete entries
name = df.Name.fillna("")
df = step("Drop rows with no name", df[df.Name.notna()])
name = df.Name
df = step("Drop playtests", df[~name.str.contains("playtest", case=False)])
df = step("Drop soundtracks", df[~df.Name.str.contains("soundtrack", case=False)])
df = step("Drop entries with no genre", df[df.Genres.notna()])
# Software (Utilities, Photo Editing, Accounting, ...) and videos: keep only entries
# that carry at least one game genre
GAME_GENRES = {"Action", "Adventure", "Casual", "Indie", "RPG", "Simulation", "Strategy",
               "Sports", "Racing", "Massively Multiplayer", "Violent", "Gore"}
is_game = df.Genres.str.split(",").map(lambda g: bool(GAME_GENRES & {x.strip() for x in g}))
df = step("Drop software and video entries (no game genre)", df[is_game])
df = step("Drop duplicate AppIDs", df.drop_duplicates("AppID"))

# 3. Time window
df = df.assign(year=df.release_date.dt.year, month=df.release_date.dt.month)
df = step("Keep releases 2006–2026", df[df.year.between(2006, 2026)])

# 4. Derived fields
own = df["Estimated owners"].str.split(" - ", expand=True).astype(float)
reviews = df.Positive + df.Negative


def n_languages(s):
    try:
        v = ast.literal_eval(s)
        return len(v) if isinstance(v, list) else 0
    except (ValueError, SyntaxError):
        return 0


n_lang = df["Supported languages"].fillna("[]").map(n_languages)
platform = np.select(
    [df.Windows & df.Mac & df.Linux, df.Windows & (df.Mac | df.Linux), df.Windows],
    ["Win + Mac + Linux", "Win + one other", "Windows only"], "Other")

clean = pd.DataFrame({
    "appid": df.AppID,
    "name": df.Name.str.strip(),
    "release_date": df.release_date.dt.date,
    "year": df.year,
    "month": df.month,
    "price": df.Price.round(2),
    "price_tier": pd.cut(df.Price, [-0.01, 0, 4.99, 14.99, 29.99, 1e6],
                         labels=["Free", "Under $5", "$5-15", "$15-30", "$30+"]),
    "is_free": df.Price == 0,
    "owners_band": df["Estimated owners"],
    "owners_low": own[0].astype("int64"),
    "owners_high": own[1].astype("int64"),
    "owners_mid": ((own[0] + own[1]) / 2).astype("int64"),
    "positive": df.Positive,
    "negative": df.Negative,
    "reviews": reviews,
    "pct_positive": np.where(reviews >= 10, (df.Positive / reviews.where(reviews > 0) * 100).round(1), np.nan),
    "hit": reviews >= HIT_REVIEWS,
    "mature": df.year.between(*MATURE),
    "reviews_reliable": df.release_date < RELIABLE_BEFORE,
    "peak_ccu": df["Peak CCU"],
    "median_playtime_min": df["Median playtime forever"],
    "achievements": df.Achievements,
    "required_age": df["Required age"],
    "windows": df.Windows, "mac": df.Mac, "linux": df.Linux,
    "platform": platform,
    "n_languages": n_lang,
    "lang_band": pd.cut(n_lang, [-1, 1, 3, 7, 15, 1000], labels=["0-1", "2-3", "4-7", "8-15", "16+"]),
    "uses_ai": df["Uses AI"].fillna(False).astype(bool),
    "genres": df.Genres,
    "developer": df.Developers.fillna("Unknown"),
    "publisher": df.Publishers.fillna("Unknown"),
})
clean = clean.sort_values(["release_date", "appid"]).reset_index(drop=True)
clean.to_csv(os.path.join(outdir, "steam_games_clean.csv"), index=False)


# 5. Long tables
def long(col, out_name, label):
    t = (df[["AppID", col]].dropna().assign(v=lambda d: d[col].str.split(","))
         .explode("v").assign(v=lambda d: d.v.str.strip()))
    t = t[t.v != ""].drop_duplicates(["AppID", "v"])
    t = t.rename(columns={"AppID": "appid", "v": label})[["appid", label]]
    t.to_csv(os.path.join(outdir, out_name), index=False)
    return t


genres = long("Genres", "steam_genres_long.csv", "genre")
tags = long("Tags", "steam_tags_long.csv", "tag")

# 6. Log
lines = ["# Cleaning log", "",
         f"Source: `{os.path.basename(src)}` ({raw.shape[0]:,} rows × {raw.shape[1]} cols)", "",
         "| Step | Rows after | Removed |", "|---|---:|---:|"]
prev = None
for msg, n in log:
    lines.append(f"| {msg} | {n:,} | {'' if prev is None else f'{prev - n:,}'} |")
    prev = n
lines += ["",
          f"Clean file: **{len(clean):,} games × {clean.shape[1]} columns**",
          f"- Mature set (released {MATURE[0]}–{MATURE[1]}): {clean.mature.sum():,} games; "
          f"hits (≥{HIT_REVIEWS} reviews): {clean[clean.mature].hit.sum():,} "
          f"({clean[clean.mature].hit.mean()*100:.1f}%)",
          f"- Reviews reliable (released before {RELIABLE_BEFORE}): {clean.reviews_reliable.sum():,} games",
          f"- Uses AI: {clean.uses_ai.sum():,} games (missing values set to False)",
          f"- Games with no tags: {clean.appid.isin(tags.appid).__invert__().sum():,}",
          f"- Genre rows: {len(genres):,} ({genres.genre.nunique()} genres); "
          f"tag rows: {len(tags):,} ({tags.tag.nunique()} tags)",
          "",
          "Derived fields: `price_tier`, `owners_low/high/mid` (from the range string), `reviews` = positive + negative, "
          "`pct_positive` (only when ≥10 reviews), `hit` (≥500 reviews), `mature`, `reviews_reliable`, "
          "`platform`, `n_languages` (parsed list), `lang_band`, `uses_ai`."]
open(os.path.join(outdir, "cleaning_log.md"), "w", encoding="utf-8").write("\n".join(lines))
print("done")
