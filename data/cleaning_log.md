# Cleaning log

Source: `games.csv` (155,369 rows × 46 cols)

| Step | Rows after | Removed |
|---|---:|---:|
| Raw file | 155,369 |  |
| Drop rows with unparseable release date | 155,369 | 0 |
| Drop rows with no name | 155,365 | 4 |
| Drop playtests | 147,220 | 8,145 |
| Drop soundtracks | 147,217 | 3 |
| Drop entries with no genre | 146,913 | 304 |
| Drop software and video entries (no game genre) | 145,129 | 1,784 |
| Drop duplicate AppIDs | 145,129 | 0 |
| Keep releases 2006–2026 | 145,101 | 28 |

Clean file: **145,101 games × 33 columns**
- Mature set (released 2014–2024): 89,012 games; hits (≥500 reviews): 8,745 (9.8%)
- Reviews reliable (released before 2025-04-01): 95,607 games
- Uses AI: 22,037 games (missing values set to False)
- Games with no tags: 62,742
- Genre rows: 419,790 (33 genres); tag rows: 1,178,970 (476 tags)

Derived fields: `price_tier`, `owners_low/high/mid` (from the range string), `reviews` = positive + negative, `pct_positive` (only when ≥10 reviews), `hit` (≥500 reviews), `mature`, `reviews_reliable`, `platform`, `n_languages` (parsed list), `lang_band`, `uses_ai`.