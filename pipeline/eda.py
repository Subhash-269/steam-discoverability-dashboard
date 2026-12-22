"""EDA for the Steam Games Dataset (fronkongames/steam-games-dataset).

Usage: python pipeline/eda.py <path to games.csv> <output markdown path>
Prints and writes a markdown summary of the numbers behind the dashboard story.
"""
import sys
import numpy as np
import pandas as pd

src, out = sys.argv[1], sys.argv[2]
lines = []


def h(t):
    lines.append(f"\n## {t}\n")


def p(t=""):
    lines.append(str(t))


def tbl(df):
    lines.append(df.to_markdown())
    lines.append("")


df = pd.read_csv(src, low_memory=False)
p(f"# Steam EDA\n\nSource: `{src}`  \nRaw shape: **{df.shape[0]:,} rows × {df.shape[1]} cols**")

# ---------- Derived fields ----------
df["release"] = pd.to_datetime(df["Release date"], errors="coerce", format="mixed")
df["year"] = df.release.dt.year
df["month"] = df.release.dt.month
df["reviews"] = df.Positive + df.Negative
df["pct_pos"] = np.where(df.reviews >= 10, df.Positive / df.reviews.replace(0, np.nan) * 100, np.nan)
own = df["Estimated owners"].str.split(" - ", expand=True).astype(float)
df["own_lo"], df["own_hi"] = own[0], own[1]
df["own_mid"] = (own[0] + own[1]) / 2
df["is_free"] = df.Price == 0
df["price_tier"] = pd.cut(df.Price, [-0.01, 0, 4.99, 14.99, 29.99, 1e6],
                          labels=["Free", "<$5", "$5–15", "$15–30", "$30+"])
df["n_lang"] = df["Supported languages"].fillna("[]").str.count("'") // 2
df["platform"] = np.select(
    [df.Windows & df.Mac & df.Linux, df.Windows & (df.Mac | df.Linux), df.Windows],
    ["Win+Mac+Linux", "Win + one other", "Windows only"], "Other")
name = df.Name.fillna("")

# ---------- Scope / cleaning checks ----------
h("1. Scope and data-quality checks")
checks = {
    "Missing name": df.Name.isna().sum(),
    "Name contains 'Playtest'": name.str.contains("playtest", case=False).sum(),
    "Name contains 'Demo'": name.str.contains(r"\bdemo\b", case=False).sum(),
    "Name contains 'Soundtrack'": name.str.contains("soundtrack", case=False).sum(),
    "No genres": df.Genres.isna().sum(),
    "No developer": df.Developers.isna().sum(),
    "Owners '0 - 0'": (df["Estimated owners"] == "0 - 0").sum(),
    "Release date in the future (> 2026-12-13)": (df.release > "2026-12-13").sum(),
    "Released before 2006": (df.year < 2006).sum(),
    "Zero reviews": (df.reviews == 0).sum(),
    "Price > $100": (df.Price > 100).sum(),
    "Uses AI missing": df["Uses AI"].isna().sum(),
}
tbl(pd.Series(checks, name="count").to_frame())
p("Owners '0 - 0' by whether the game has any reviews:")
tbl(pd.crosstab(df["Estimated owners"] == "0 - 0", df.reviews > 0))

# Working scope: drop playtests/soundtracks/no-genre entries, keep 2006–2026
scope = df[~name.str.contains("playtest|soundtrack", case=False)
           & df.Genres.notna() & df.year.between(2006, 2026)].copy()
p(f"**Working scope** (no playtests/soundtracks, has genre, released 2006–2026): **{len(scope):,} games**")
s = scope

# ---------- The flood ----------
h("2. The flood: releases per year")
yr = s.groupby("year").agg(games=("AppID", "size"),
                           pct_lt10=("reviews", lambda x: (x < 10).mean() * 100),
                           pct_500=("reviews", lambda x: (x >= 500).mean() * 100),
                           median_reviews=("reviews", "median"),
                           median_price=("Price", "median"),
                           median_pct_pos=("pct_pos", "median"),
                           pct_ai=("Uses AI", lambda x: x.fillna(False).astype(bool).mean() * 100))
tbl(yr.round(1))

# ---------- Long tail ----------
h("3. The long tail: concentration of attention")
r = s.reviews.sort_values(ascending=False).to_numpy()
tot = r.sum()
conc = {f"Top {k}% of games": r[: max(1, int(len(r) * k / 100))].sum() / tot * 100 for k in (0.1, 1, 5, 10, 20)}
tbl(pd.Series(conc, name="% of all reviews").round(1).to_frame())
o = s.own_mid.sort_values(ascending=False).to_numpy()
conc_o = {f"Top {k}% of games": o[: max(1, int(len(o) * k / 100))].sum() / o.sum() * 100 for k in (1, 10)}
tbl(pd.Series(conc_o, name="% of estimated owners (midpoint)").round(1).to_frame())
q = s.reviews.quantile([.25, .5, .75, .9, .95, .99]).rename("reviews")
tbl(q.to_frame())
p(f"Games with 0 reviews: {(s.reviews==0).mean()*100:.1f}% · <10: {(s.reviews<10).mean()*100:.1f}% · "
  f"≥100: {(s.reviews>=100).mean()*100:.1f}% · ≥500: {(s.reviews>=500).mean()*100:.1f}% · "
  f"≥1,000: {(s.reviews>=1000).mean()*100:.1f}% · ≥10,000: {(s.reviews>=10000).mean()*100:.2f}%")

# ---------- Threshold choice ----------
h("4. Choosing the 'reached an audience' threshold")
p("Recent games have had less time to collect reviews, so hit rates are compared on games released **2014–2024** "
  "(at least ~2 years on sale).")
mature = s[s.year.between(2014, 2024)].copy()
p(f"Mature set: {len(mature):,} games")
thr = pd.DataFrame({t: mature.groupby("year").reviews.apply(lambda x: (x >= t).mean() * 100)
                    for t in (100, 500, 1000)}).round(1)
thr.columns = [f"≥{c} reviews %" for c in thr.columns]
tbl(thr)
p("Owner band ≥ 50,000 (lower bound) vs ≥500 reviews agreement:")
tbl(pd.crosstab(mature.reviews >= 500, mature.own_lo >= 50000, normalize="all").round(3) * 100)

HIT = 500
mature["hit"] = mature.reviews >= HIT
p(f"\n**Chosen: hit = ≥{HIT} reviews.** Hit rate in mature set: **{mature.hit.mean()*100:.1f}%**")


def rate(g, by, min_n=200):
    t = g.groupby(by, observed=True).agg(games=("AppID", "size"), hit_rate=("hit", "mean"),
                                         median_pct_pos=("pct_pos", "median"),
                                         median_reviews=("reviews", "median"))
    t["hit_rate"] *= 100
    return t[t.games >= min_n].round(1)


# ---------- Genres ----------
h("5. Genres: supply vs. odds (mature set, games can have several genres)")
gl = mature.assign(genre=mature.Genres.str.split(",")).explode("genre")
gl.genre = gl.genre.str.strip()
tbl(rate(gl, "genre").sort_values("hit_rate", ascending=False))
p("Genre share of releases, 2016 vs 2020 vs 2025 (all scope):")
sg = s.assign(genre=s.Genres.str.split(",")).explode("genre")
sg.genre = sg.genre.str.strip()
share = (sg[sg.year.isin([2016, 2020, 2025])].groupby(["genre", "year"]).AppID.size()
         / s[s.year.isin([2016, 2020, 2025])].groupby("year").AppID.size() * 100).unstack().round(1)
tbl(share.sort_values(2025, ascending=False).head(15))

# ---------- Price ----------
h("6. Price tier (mature set)")
tbl(rate(mature, "price_tier"))
p(f"Median price of paid games, all scope: ${s.loc[~s.is_free,'Price'].median():.2f}")

# ---------- Timing ----------
h("7. Release month (mature set)")
tbl(rate(mature, "month"))

# ---------- Reach ----------
h("8. Platform and language support (mature set)")
tbl(rate(mature, "platform"))
mature["lang_band"] = pd.cut(mature.n_lang, [-1, 1, 3, 7, 15, 200], labels=["0–1", "2–3", "4–7", "8–15", "16+"])
tbl(rate(mature, "lang_band"))

# ---------- Tags ----------
h("9. Tags over-represented among hits (mature set, tags on ≥ 500 games)")
tg = mature[mature.Tags.notna()].assign(tag=mature.Tags.str.split(",")).explode("tag")
tg.tag = tg.tag.str.strip()
tr = rate(tg, "tag", min_n=500)
tr["lift"] = (tr.hit_rate / (mature.hit.mean() * 100)).round(2)
tbl(tr.sort_values("lift", ascending=False).head(15))
tbl(tr.sort_values("lift").head(10))

# ---------- AI ----------
h("10. Games that disclose AI use")
s["ai"] = s["Uses AI"].fillna(False).astype(bool)
tbl(s.groupby("year").ai.agg(["sum", "mean"]).tail(6).assign(mean=lambda d: (d["mean"] * 100).round(1)))
recent = s[s.year.between(2023, 2026)]
ai = recent.groupby("ai").agg(games=("AppID", "size"),
                              median_reviews=("reviews", "median"),
                              pct_500=("reviews", lambda x: (x >= 500).mean() * 100),
                              median_pct_pos=("pct_pos", "median"),
                              median_price=("Price", "median")).round(1)
p("2023–2026 releases, AI vs not:")
tbl(ai)

# ---------- Developers ----------
h("11. Developers")
dev = s.groupby("Developers").agg(games=("AppID", "size"), reviews=("reviews", "sum"))
dev = dev.sort_values("reviews", ascending=False)
p(f"Distinct developers: {len(dev):,}. Developers with exactly 1 game: {(dev.games==1).mean()*100:.1f}%. "
  f"Top 20 developers hold {dev.reviews.head(20).sum()/dev.reviews.sum()*100:.1f}% of all reviews.")
tbl(dev.head(10))

# ---------- Free vs paid ----------
h("12. Free vs paid (mature set)")
tbl(rate(mature, "is_free"))

# ---------- Review score vs reviews ----------
h("13. Review score of hits vs others (mature set, ≥10 reviews)")
tbl(mature[mature.reviews >= 10].groupby("hit").pct_pos.describe().round(1))

open(out, "w", encoding="utf-8").write("\n".join(lines))
print(f"wrote {out}")
