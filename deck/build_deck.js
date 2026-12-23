// Slide deck for "Lost in the Flood: Who Gets Noticed on Steam?"
// Steam store look (dark navy, Steam blue) with red as the accent.
// Run from this folder:  npm install && node build_deck.js   (DASH_URL sets the live-dashboard link on the last slide; empty hides it)
const path = require("path");
const pptxgen = require("pptxgenjs");
const { applyTheme } = require("./theme.js");
const D = require("./deck_data.json");

const OUT = process.env.DECK_OUT || path.join(__dirname, "..", "docs", "deck.pptx");
const SHOT = path.join(__dirname, "..", "docs", "screenshots", "page1_flood.png");
const DASH_URL = process.env.DASH_URL ?? "neelraj.shinyapps.io/steam-discoverability-dashboard";
// Steam logo from Wikimedia Commons
const LOGO_STEAM = path.join(__dirname, "logos", "steam.png");

// ---- Theme -----------------------------------------------------------------
const THEME = {
  name: "Steam Flood",
  headFontFace: "Segoe UI",
  bodyFontFace: "Segoe UI",
  colors: {
    dk1: "171A21",     // Steam header black
    lt1: "FFFFFF",
    dk2: "1B2838",     // Steam store navy (slide background)
    lt2: "C7D5E0",     // Steam body text
    accent1: "66C0F4", // Steam blue: the focus / best group
    accent2: "C8102E", // red: accent, "falling" and "below average"
    accent3: "3D6C8D", // mid blue: rest of the series
    accent4: "E8A33D", // amber: AI-disclosing games
    accent5: "2A475E", // panel / capsule
    accent6: "8F98A0", // muted text
    hlink: "66C0F4", folHlink: "8F98A0",
  },
};
const X = THEME.colors;
const W = 13.333, H = 7.5, MX = 0.6;
const CHART_FONT = "Segoe UI";
const RED_TEXT = "F0475C"; // lighter red, readable as text on navy

const pres = new pptxgen();
pres.layout = "LAYOUT_WIDE";
pres.author = "Venkat Neelraj Nitta";
pres.title = "Lost in the Flood: Who Gets Noticed on Steam?";
pres.theme = { headFontFace: THEME.headFontFace, bodyFontFace: THEME.bodyFontFace };
const C = pres.SchemeColor;

// ---- Layouts -----------------------------------------------------------------
pres.defineSlideMaster({
  title: "COVER",
  background: { color: X.dk1 },
  objects: [
    { placeholder: { options: { name: "title", type: "title", x: MX, y: 2.2, w: 9.5, h: 1.5, fontSize: 60, bold: true, color: C.background1, valign: "bottom", align: "left", margin: 0, charSpacing: 2 }, text: "" } },
    { placeholder: { options: { name: "body", type: "body", x: MX, y: 3.8, w: 9.5, h: 0.8, fontSize: 26, color: C.accent1, valign: "top", align: "left", margin: 0 }, text: "" } },
  ],
});
pres.defineSlideMaster({
  title: "CONTENT",
  background: { color: X.dk2 },
  objects: [
    { placeholder: { options: { name: "title", type: "title", x: MX, y: 0.62, w: W - 2 * MX, h: 0.8, fontSize: 32, bold: true, color: C.background1, valign: "middle", align: "left", margin: 0 }, text: "" } },
    { text: { text: "LOST IN THE FLOOD  ·  WHO GETS NOTICED ON STEAM?", options: { x: MX, y: 7.0, w: 8, h: 0.3, fontSize: 10, color: X.accent6, charSpacing: 1, margin: 0, valign: "middle" } } },
  ],
  slideNumber: { x: W - MX - 0.6, y: 7.0, w: 0.6, h: 0.3, fontSize: 10, color: X.accent6, align: "right" },
});

// ---- Helpers ---------------------------------------------------------------------
const SLIDES = [];
// Timeline bar: the talk's sections, with progress filled up to the current slide
const SECTIONS = [
  { name: "Intro", from: 1, to: 4 },
  { name: "The flood", from: 5, to: 7 },
  { name: "What breaks through", from: 8, to: 10 },
  { name: "Dashboard", from: 11, to: 11 },
  { name: "Takeaways", from: 12, to: 14 },
];
function timeline(s, idx, total) {
  const x0 = MX, w = W - 2 * MX, y = 0.42, h = 0.06;
  const xAt = (slideNo) => x0 + w * (slideNo - 1) / total;   // left edge of a slide's slot
  s.addShape(pres.shapes.RECTANGLE, { x: x0, y, w, h, fill: { color: C.accent5 }, line: { type: "none" }, objectName: "timeline_track" });
  s.addShape(pres.shapes.RECTANGLE, { x: x0, y, w: w * idx / total, h, fill: { color: C.accent1 }, line: { type: "none" }, objectName: "timeline_progress" });
  s.addShape(pres.shapes.OVAL, { x: x0 + w * idx / total - 0.08, y: y + h / 2 - 0.08, w: 0.16, h: 0.16, fill: { color: C.accent1 }, line: { color: C.background1, width: 1.5 }, objectName: "timeline_marker" });
  SECTIONS.forEach((sec) => {
    const sx = xAt(sec.from), sw = xAt(sec.to + 1) - sx;
    const current = idx >= sec.from && idx <= sec.to;
    const done = idx > sec.to;
    if (sec.from > 1) s.addShape(pres.shapes.RECTANGLE, { x: sx - 0.01, y: y - 0.05, w: 0.02, h: h + 0.1, fill: { color: C.background2 }, line: { type: "none" }, objectName: id("timeline_tick") });
    s.addText(sec.name.toUpperCase(), {
      x: sx, y: 0.1, w: sw, h: 0.26, fontSize: 9, bold: current, charSpacing: 1, margin: 0, valign: "middle",
      color: current ? C.background1 : done ? C.accent1 : C.accent6, isTextBox: true, objectName: id("timeline_label"),
    });
  });
}

let n = 0;
const id = (p) => `${p}_${++n}`;

function content(title, notes) {
  const s = pres.addSlide({ masterName: "CONTENT" });
  SLIDES.push(s);
  s.addText(title, { placeholder: "title" });
  if (notes) s.addNotes(notes);
  return s;
}

// Steam-style tag chip: rounded pill, small uppercase text
// Steam icon, top right of cover and closing slides
function logos(s) {
  const h = 0.8;
  s.addImage({ path: LOGO_STEAM, x: W - MX - h, y: 0.85, w: h, h: h, objectName: "logo_steam", altText: "Steam logo" });
}

function chip(s, text, x, y, opts = {}) {
  const w = opts.w || Math.max(1.2, 0.13 * text.length + 0.5);
  s.addShape(pres.shapes.ROUNDED_RECTANGLE, {
    x, y, w, h: 0.42, rectRadius: 0.21,
    fill: { color: opts.fill || C.accent5 }, line: { type: "none" },
    objectName: id("chip"),
  });
  s.addText(text, {
    x, y, w, h: 0.42, fontSize: opts.size || 12, bold: true, color: opts.color || C.background2,
    align: "center", valign: "middle", margin: 0, charSpacing: 1, isTextBox: true, objectName: id("chip_text"),
  });
  return w;
}

// Capsule panel (Steam library card look)
function panel(s, x, y, w, h, fill) {
  s.addShape(pres.shapes.ROUNDED_RECTANGLE, {
    x, y, w, h, rectRadius: 0.12, fill: { color: fill || C.accent5 }, line: { type: "none" },
    objectName: id("panel"),
  });
}

function stat(s, value, label, x, y, w, opts = {}) {
  s.addText(value, {
    x, y, w, h: opts.vh || 1.1, fontSize: opts.size || 54, bold: true, color: opts.color || C.accent1,
    margin: 0, valign: "bottom", isTextBox: true, objectName: id("stat"),
  });
  s.addText(label, {
    x, y: y + (opts.vh || 1.1) + 0.05, w, h: opts.lh || 0.6, fontSize: opts.lsize || 16, color: C.background2,
    margin: 0, valign: "top", isTextBox: true, objectName: id("stat_label"),
  });
}

// Shared chart styling (hex only, per pptxgenjs)
function chartBase(extra = {}) {
  return Object.assign({
    showLegend: false,
    catAxisLabelColor: X.lt2, valAxisLabelColor: X.accent6,
    catAxisLabelFontFace: CHART_FONT, valAxisLabelFontFace: CHART_FONT,
    catAxisLabelFontSize: 12, valAxisLabelFontSize: 11,
    catAxisLineShow: false, valAxisLineShow: false,
    valGridLine: { color: X.accent5, size: 0.75 },
    catGridLine: { style: "none" },
    showValue: true, dataLabelColor: X.lt1, dataLabelFontFace: CHART_FONT, dataLabelFontSize: 12, dataLabelFontBold: true,
    plotArea: { fill: { color: X.dk2 } },
  }, extra);
}

const colorsFor = (vals, best, base = X.accent3, hi = X.accent1) => vals.map((v) => (v === best ? hi : base));

// ---- 1. Cover ----------------------------------------------------------------------
{
  const s = pres.addSlide({ masterName: "COVER" });
  SLIDES.push(s);
  s.addText("LOST IN THE FLOOD", { placeholder: "title" });
  s.addText("Who gets noticed on Steam?", { placeholder: "body" });
  let x = MX;
  x += chip(s, "145,101 GAMES", x, 4.9) + 0.2;
  x += chip(s, "2006–2026", x, 4.9) + 0.2;
  chip(s, "R SHINY DASHBOARD", x, 4.9);
  s.addText([
    { text: "Venkat Neelraj Nitta", options: { bold: true, color: X.lt1, breakLine: true } },
    { text: "December 2026", options: { color: X.lt2 } },
  ], { x: MX, y: 6.0, w: 8, h: 0.8, fontSize: 16, margin: 0, valign: "top", isTextBox: true, objectName: "cover_author" });
  logos(s);
  s.addNotes("Hi, I'm Venkat. This is an R Shiny dashboard about Steam, the biggest PC game store. The question is simple: when tens of thousands of games come out every year, which ones actually get noticed?");
}

// ---- 2. Hook --------------------------------------------------------------------------
{
  const s = content("", "In 2025 alone, more than twenty-one thousand games were released on Steam. That's about fifty-eight new games every day. And as we'll see, most of them were never really noticed by players.");
  s.addText("21,351", { x: MX, y: 1.6, w: 12, h: 2.4, fontSize: 150, bold: true, color: C.accent1, margin: 0, valign: "bottom", isTextBox: true, objectName: "hook_num" });
  s.addText("games released on Steam in 2025", { x: MX, y: 4.1, w: 12, h: 0.6, fontSize: 28, color: C.background1, margin: 0, isTextBox: true, objectName: "hook_label" });
  s.addText("Most were never noticed.", { x: MX, y: 4.9, w: 12, h: 0.6, fontSize: 28, italic: true, color: RED_TEXT, bold: true, margin: 0, isTextBox: true, objectName: "hook_kicker" });
}

// ---- 3. The data ------------------------------------------------------------------------
{
  const s = content("The data", "The data comes from the Steam Games Dataset on Kaggle, scraped from the Steam Store and SteamSpy. After removing playtests, software and soundtracks, I kept 145,101 games. Steam doesn't publish sales, so I use reviews to measure attention. A hit is a game with at least 500 reviews. Reviews for games released after early 2025 are mostly missing, so all hit rates use games from 2014 to 2024.");
  const cards = [
    ["145,101", "games after cleaning\n(155,369 raw, 46 columns)"],
    ["500+", "reviews = a \"hit\"\n(reviews stand in for sales)"],
    ["2014–24", "years used for hit rates\n(newer review data incomplete)"],
  ];
  const cw = 3.85, gap = 0.3;
  cards.forEach(([v, l], i) => {
    const x = MX + i * (cw + gap);
    panel(s, x, 1.7, cw, 3.2);
    stat(s, v, l, x + 0.35, 2.0, cw - 0.7, { size: 48, lsize: 16, lh: 1.2 });
  });
  s.addText("Source: Steam Games Dataset, Fronkon Games (Kaggle, MIT license), snapshot 13 Dec 2026", { x: MX, y: 5.4, w: 12, h: 0.4, fontSize: 13, color: C.accent6, margin: 0, isTextBox: true, objectName: "data_source" });
}

// ---- 4. Audience -----------------------------------------------------------------------------
{
  const s = content("Who it's for", "The dashboard is built for three groups. First, indie developers, who have to choose a genre, platforms and price before they know if anyone will play. Seventy-eight percent of developers on Steam have released only one game. Second, publishers and investors, who need the odds by genre. And third, gamers and journalists who want to know why the store feels so crowded.");
  const rows = [
    ["01", "Indie developers", "What should I build, and for whom?"],
    ["02", "Publishers & investors", "Where are the odds best?"],
    ["03", "Gamers & journalists", "Why is the store so crowded?"],
  ];
  const cw = 3.85, gap = 0.3;
  rows.forEach(([num, who, q], i) => {
    const x = MX + i * (cw + gap);
    panel(s, x, 1.7, cw, 3.6);
    s.addText(num, { x: x + 0.35, y: 1.95, w: 2, h: 0.9, fontSize: 44, bold: true, color: i === 0 ? C.accent1 : C.accent3, margin: 0, isTextBox: true, objectName: id("aud_num") });
    s.addText(who, { x: x + 0.35, y: 2.95, w: cw - 0.7, h: 0.6, fontSize: 22, bold: true, color: C.background1, margin: 0, isTextBox: true, objectName: id("aud_who") });
    s.addText(q, { x: x + 0.35, y: 3.65, w: cw - 0.7, h: 1.2, fontSize: 18, italic: true, color: C.background2, margin: 0, valign: "top", isTextBox: true, objectName: id("aud_q") });
  });
  chip(s, "78% OF DEVELOPERS HAVE RELEASED ONLY ONE GAME", MX, 5.75, { w: 6.2 });
}

// ---- 5. Releases per year -------------------------------------------------------------------
{
  const s = content("Releases up 3.7× since 2017", "Here's the flood. Until about 2013, Steam added a few hundred games a year. In 2017, Steam Direct replaced the community vote with a one-hundred-dollar fee, and releases took off: from about fifty-seven hundred in 2017 to over twenty-one thousand in 2025.");
  const yrs = Object.keys(D.releases).filter((y) => +y <= 2025);
  const vals = yrs.map((y) => D.releases[y]);
  s.addChart(pres.charts.BAR, [{ name: "Games released", labels: yrs.map((y) => (+y % 2 === 1 ? y : "")), values: vals }], chartBase({
    x: MX, y: 1.5, w: 12.1, h: 5.2, barDir: "col", barGapWidthPct: 35,
    chartColors: yrs.map((y) => (+y >= 2017 ? X.accent1 : X.accent3)),
    showValue: false, valAxisLabelFormatCode: "#,##0", valAxisMaxVal: 24000, valAxisMinVal: 0, valAxisMajorUnit: 5000,
    objectName: "chart_releases",
  }));
  s.addText("2017: Steam Direct\n$100 fee replaces the vote", { x: 5.0, y: 1.7, w: 3.6, h: 0.8, fontSize: 14, color: C.accent1, bold: true, margin: 0, isTextBox: true, objectName: "rel_note" });
}

// ---- 6. Hit rate falling ----------------------------------------------------------------------
{
  const s = content("Hit rate fell from 39% to 5%", "More games didn't mean more winners. Of games released in 2014, thirty-nine percent reached five hundred reviews. For 2024 releases, it's about five percent. The odds of being noticed dropped by more than seven times in ten years.");
  const yrs = Object.keys(D.hit_year);
  s.addChart(pres.charts.LINE, [{ name: "Hit rate", labels: yrs, values: yrs.map((y) => D.hit_year[y] / 100) }], chartBase({
    x: MX, y: 1.5, w: 8.4, h: 5.2, chartColors: [X.accent1], lineSize: 3, lineDataSymbol: "circle", lineDataSymbolSize: 9,
    lineDataSymbolLineColor: X.accent1, lineDash: "solid",
    valAxisLabelFormatCode: "0%", dataLabelFormatCode: "0%", dataLabelPosition: "t", valAxisMaxVal: 0.45, valAxisMinVal: 0,
    objectName: "chart_hityear",
  }));
  panel(s, 9.4, 1.9, 3.33, 4.4);
  stat(s, "39%", "of 2014 releases\nbecame hits", 9.75, 2.1, 2.7, { size: 48, lh: 0.8 });
  stat(s, "5%", "of 2024 releases", 9.75, 4.1, 2.7, { size: 48, color: RED_TEXT, lh: 0.8 });
}

// ---- 7. Long tail -----------------------------------------------------------------------------
{
  const s = content("Top 1% of games get 76% of reviews", "Attention is extremely concentrated. The top one percent of games collect seventy-six percent of all reviews. The bottom half of games share just zero point one percent. The typical game has only fourteen reviews.");
  stat(s, "76%", "of all reviews go to\nthe top 1% of games", MX, 1.8, 4.2, { size: 110, vh: 1.9, lsize: 20, lh: 1.0 });
  stat(s, "14", "reviews for the typical game", MX, 4.9, 4.2, { size: 54, vh: 0.9, lsize: 18 });
  const labs = ["Top 0.1%", "Top 1%", "Top 10%", "Bottom 50%"];
  const vals = labs.map((l) => D.tail[l] / 100);
  s.addChart(pres.charts.BAR, [{ name: "Share of reviews", labels: labs, values: vals }], chartBase({
    x: 5.4, y: 1.6, w: 7.3, h: 5.0, barDir: "bar", barGapWidthPct: 45, catAxisOrientation: "maxMin",
    chartColors: labs.map((l) => (l === "Top 1%" ? X.accent1 : X.accent3)),
    valAxisHidden: true, valGridLine: { style: "none" }, valAxisMaxVal: 1.1, valAxisMinVal: 0,
    dataLabelFormatCode: "0.0%", dataLabelPosition: "outEnd", catAxisLabelFontSize: 14,
    objectName: "chart_tail",
  }));
}

// ---- 8. What breaks through: reach ------------------------------------------------------------
{
  const s = content("Hits are built to reach more players", "So what do the games that break through have in common? First, reach. Games in eight to fifteen languages are hits seven point six times as often as single-language games. Games on Windows, Mac and Linux, twice as often as Windows-only. And price: games at fifteen to thirty dollars do best, while games under five dollars do worst.");
  const groups = [
    { head: "7.6×", sub: "8–15 languages vs. 1", labels: ["0-1", "2-3", "4-7", "8-15", "16+"], src: D.lang },
    { head: "2.1×", sub: "Win + Mac + Linux vs. Windows only", labels: ["Windows only", "Win + one other", "Win + Mac + Linux"], src: D.platform, show: ["Win only", "+1 OS", "All 3"] },
    { head: "27%", sub: "hit rate at $15–30", labels: ["Free", "Under $5", "$5-15", "$15-30", "$30+"], src: D.price, show: ["Free", "<$5", "$5-15", "$15-30", "$30+"] },
  ];
  const cw = 3.85, gap = 0.3;
  groups.forEach((g, i) => {
    const x = MX + i * (cw + gap);
    panel(s, x, 1.55, cw, 5.15);
    s.addText(g.head, { x: x + 0.3, y: 1.7, w: cw - 0.6, h: 0.9, fontSize: 44, bold: true, color: C.accent1, margin: 0, isTextBox: true, objectName: id("reach_head") });
    s.addText(g.sub, { x: x + 0.3, y: 2.6, w: cw - 0.6, h: 0.45, fontSize: 14, color: C.background2, margin: 0, isTextBox: true, objectName: id("reach_sub") });
    const vals = g.labels.map((l) => g.src[l] / 100);
    const best = Math.max(...vals);
    s.addChart(pres.charts.BAR, [{ name: "Hit rate", labels: g.show || g.labels, values: vals }], chartBase({
      x: x + 0.15, y: 3.15, w: cw - 0.3, h: 3.4, barDir: "col", barGapWidthPct: 40,
      chartColors: colorsFor(vals, best), plotArea: { fill: { color: X.accent5 } },
      valAxisHidden: true, valGridLine: { style: "none" }, valAxisMinVal: 0, valAxisMaxVal: 0.38,
      dataLabelFormatCode: "0%", dataLabelPosition: "outEnd", catAxisLabelFontSize: 11, dataLabelFontSize: 11,
      objectName: id("chart_reach"),
    }));
  });
}

// ---- 9. Genres and tags -----------------------------------------------------------------------
{
  const s = content("Multiplayer and replayable games break through", "By genre, massively multiplayer games have the best odds at twenty percent, and RPGs fourteen percent. Casual games have the lowest, six percent, even though casual's share of new releases has grown the most. Player tags tell the same story: moddable, co-op and open-world games are hits three to four times more often than average. Short puzzle formats like Match 3 and Solitaire are far below.");
  const gk = Object.keys(D.genre); // ascending
  const vals = gk.map((g) => D.genre[g] / 100);
  s.addChart(pres.charts.BAR, [{ name: "Hit rate", labels: gk.map((g) => (g === "Massively Multiplayer" ? "MMO" : g)), values: vals }], chartBase({
    x: MX, y: 1.5, w: 6.9, h: 5.25, barDir: "bar", barGapWidthPct: 35,
    chartColors: gk.map((g) => (g === "Massively Multiplayer" ? X.accent1 : g === "Casual" ? X.accent2 : X.accent3)),
    valAxisHidden: true, valGridLine: { style: "none" }, valAxisMinVal: 0, valAxisMaxVal: 0.24,
    dataLabelFormatCode: "0%", dataLabelPosition: "outEnd", catAxisLabelFontSize: 13,
    objectName: "chart_genre",
  }));
  const x0 = 7.9;
  s.addText("ABOVE AVERAGE", { x: x0, y: 1.75, w: 4.8, h: 0.4, fontSize: 13, bold: true, color: C.accent1, charSpacing: 2, margin: 0, isTextBox: true, objectName: "tags_above_h" });
  [["MODDABLE  3.7×", 2.25], ["ONLINE CO-OP  3.0×", 2.8], ["OPEN WORLD SURVIVAL CRAFT  3.1×", 3.35]].forEach(([t, y]) => chip(s, t, x0, y, { w: 4.8, color: X.lt1 }));
  s.addText("BELOW AVERAGE", { x: x0, y: 4.25, w: 4.8, h: 0.4, fontSize: 13, bold: true, color: RED_TEXT, charSpacing: 2, margin: 0, isTextBox: true, objectName: "tags_below_h" });
  [["MATCH 3  0.3×", 4.75], ["SOLITAIRE  0.3×", 5.3], ["RUNNER  0.4×", 5.85]].forEach(([t, y]) => chip(s, t, x0, y, { w: 4.8 }));
}

// ---- 10. AI -------------------------------------------------------------------------------------
{
  const s = content("AI games are the fastest-growing part of the flood", "One more trend. Since 2024, Steam has asked developers to disclose AI-generated content. The share of releases that disclose AI went from under two percent in 2023 to forty-four percent in 2026. And among 2024 releases, AI-disclosing games became hits about half as often: two point nine percent versus five point six.");
  const yrs = Object.keys(D.ai_share);
  s.addChart(pres.charts.BAR, [{ name: "Share disclosing AI", labels: yrs, values: yrs.map((y) => D.ai_share[y] / 100) }], chartBase({
    x: MX, y: 1.5, w: 7.6, h: 5.2, barDir: "col", barGapWidthPct: 35, chartColors: [X.accent4],
    valAxisHidden: true, valGridLine: { style: "none" }, valAxisMinVal: 0, valAxisMaxVal: 0.5,
    dataLabelFormatCode: "0%", dataLabelPosition: "outEnd",
    objectName: "chart_ai_share",
  }));
  panel(s, 8.6, 1.9, 4.13, 4.4);
  s.addText("2024 RELEASES · HIT RATE", { x: 8.95, y: 2.1, w: 3.6, h: 0.4, fontSize: 12, bold: true, color: C.background2, charSpacing: 2, margin: 0, isTextBox: true, objectName: "ai_hit_h" });
  stat(s, `${D.ai_hit.False}%`, "no AI disclosed", 8.95, 2.5, 3.5, { size: 48, lh: 0.5 });
  stat(s, `${D.ai_hit.True}%`, "AI disclosed: about half", 8.95, 4.2, 3.5, { size: 48, color: C.accent4, lh: 0.5 });
}

// ---- 11. Live demo ------------------------------------------------------------------------------
{
  const s = content("Inside the dashboard", "Let me switch to the dashboard. [Demo: change the genre filter to RPG, move the hit threshold to 100 reviews, and hover over a bar to show the tooltip. Point out that the chart titles update with the filters.]");
  s.addImage({ path: SHOT, x: MX, y: 1.45, w: 6.6, h: 6.6 * 1185 / 1440 > 5.3 ? 5.3 : 6.6 * 1185 / 1440, sizing: { type: "contain", w: 6.6, h: 5.3 }, objectName: "demo_shot", altText: "Screenshot of the dashboard's first tab" });
  const x0 = 7.7;
  [["01", "Filter by year, genre and price"], ["02", "Change what counts as a hit"], ["03", "Hover for exact counts"], ["04", "Titles update with every filter"]].forEach(([num, t], i) => {
    const y = 1.6 + i * 1.25;
    panel(s, x0, y, 5.03, 1.0);
    s.addText(num, { x: x0 + 0.25, y, w: 0.8, h: 1.0, fontSize: 24, bold: true, color: C.accent1, margin: 0, valign: "middle", isTextBox: true, objectName: id("demo_num") });
    s.addText(t, { x: x0 + 1.05, y, w: 3.8, h: 1.0, fontSize: 18, color: C.background1, margin: 0, valign: "middle", isTextBox: true, objectName: id("demo_text") });
  });
}

// ---- 12. Takeaways -------------------------------------------------------------------------------
{
  const s = content("What this means for indie developers", "So what should a small developer take from this? Plan for reach from the start: translation and Mac and Linux builds. Build reasons to play together and come back, like co-op and mod support. And don't race to the bottom on price: the under-five-dollar casual market is the most crowded and has the lowest odds.");
  const rows = [
    ["Plan for reach", "8+ languages · Mac and Linux builds"],
    ["Build for playing together", "Co-op, multiplayer, mod support"],
    ["Avoid the bargain bin", "Under-$5 casual games have the lowest odds"],
  ];
  rows.forEach(([h, t], i) => {
    const y = 1.6 + i * 1.6;
    panel(s, MX, y, 12.13, 1.35);
    s.addText(String(i + 1), { x: MX + 0.3, y, w: 0.8, h: 1.35, fontSize: 40, bold: true, color: C.accent1, margin: 0, valign: "middle", isTextBox: true, objectName: id("take_num") });
    s.addText(h, { x: MX + 1.3, y, w: 5.0, h: 1.35, fontSize: 24, bold: true, color: C.background1, margin: 0, valign: "middle", isTextBox: true, objectName: id("take_h") });
    s.addText(t, { x: MX + 6.4, y, w: 5.5, h: 1.35, fontSize: 18, color: C.background2, margin: 0, valign: "middle", isTextBox: true, objectName: id("take_t") });
  });
}

// ---- 13. Limitations --------------------------------------------------------------------------------
{
  const s = content("Read with care", "A few limits. Reviews stand in for sales, because Steam doesn't publish sales. Review data after early 2025 is mostly missing. Delisted games aren't in the data. And most importantly, these are associations, not causes: bigger studios translate, port and charge more all at once.");
  const items = [
    ["REVIEWS ≈ SALES", "Steam publishes no sales"],
    ["2025+ REVIEWS MISSING", "Hit rates stop at 2024"],
    ["DELISTED GAMES MISSING", "Survivors only"],
    ["ASSOCIATION, NOT CAUSE", "Big studios do it all at once"],
  ];
  items.forEach(([h, t], i) => {
    const col = i % 2, row = Math.floor(i / 2);
    const x = MX + col * 6.2, y = 1.7 + row * 2.4;
    panel(s, x, y, 5.93, 2.0);
    s.addText(h, { x: x + 0.35, y: y + 0.35, w: 5.3, h: 0.6, fontSize: 22, bold: true, color: i === 3 ? RED_TEXT : C.accent1, charSpacing: 1, margin: 0, isTextBox: true, objectName: id("lim_h") });
    s.addText(t, { x: x + 0.35, y: y + 1.0, w: 5.3, h: 0.6, fontSize: 18, color: C.background2, margin: 0, isTextBox: true, objectName: id("lim_t") });
  });
}

// ---- 14. Close -------------------------------------------------------------------------------------
{
  const s = pres.addSlide({ masterName: "COVER" });
  SLIDES.push(s);
  s.addText("THANK YOU", { placeholder: "title" });
  s.addText(DASH_URL ? "Explore the dashboard yourself" : "Who gets noticed on Steam?", { placeholder: "body" });
  if (DASH_URL) chip(s, DASH_URL, MX, 4.9, { w: 7.2, size: 14, fill: X.accent1, color: X.dk1 });
  s.addText([
    { text: "Venkat Neelraj Nitta", options: { bold: true, color: X.lt1, breakLine: true } },
    { text: "Data: Steam Games Dataset, Fronkon Games (Kaggle)", options: { color: X.lt2 } },
  ], { x: MX, y: 6.0, w: 8, h: 0.8, fontSize: 16, margin: 0, valign: "top", isTextBox: true, objectName: "close_author" });
  logos(s);
  s.addNotes("To sum up: Steam is flooded, the odds of being noticed have fallen from thirty-nine to five percent, and the games that break through are built to reach more players. The dashboard is online if you'd like to explore it. Thank you.");
}

SLIDES.forEach((s, i) => timeline(s, i + 1, SLIDES.length));

(async () => {
  await pres.writeFile({ fileName: OUT });
  await applyTheme(OUT, THEME);
  console.log("wrote", OUT);
})();
