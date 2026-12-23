# ---------------------------------------------------------------------------
# Lost in the Flood: Who Gets Noticed on Steam?
# R Shiny dashboard
#
# Data:  Steam Games Dataset (FronkonGames, Kaggle; snapshot downloaded 2026-12-13),
#        cleaned by pipeline/prep_steam.py and compacted by pipeline/prep_app_data.R
#        -> app/data/steam_app.rds
# Story: Steam now gets 20,000+ games a year and the odds of being noticed have
#        collapsed. The games that break through are built for more players.
# Run:   shiny::runApp("app")
# ---------------------------------------------------------------------------

library(shiny)
library(bslib)
library(bsicons)
library(dplyr)
library(ggplot2)
library(ggiraph)
library(scales)

# ---- Data -----------------------------------------------------------------
d <- readRDS(if (file.exists("data/steam_app.rds")) "data/steam_app.rds" else "steam_app.rds")
games  <- d$games
genres <- d$genres
tag_df <- d$tags

MATURE  <- c(2014, 2024)   # review counts are reliable and games have had >= 2 years to collect them
YEARS   <- range(games$year)
TIERS   <- levels(games$price_tier)
GENRES  <- levels(genres$genre)
MIN_N   <- 50              # smallest group shown in a rate chart

# ---- Palette and chart theme ----------------------------------------------
# Steam store look (dark navy, Steam blue) with a red accent, matching the slide deck.
# Steam blue = focus, slate blue = rest of the series, amber = AI-disclosing games,
# accent red = below average (diverging with blue).
blue <- "#66C0F4"; blue_light <- "#3D6C8D"; orange <- "#E8A33D"; red <- "#F0475C"
accent_red <- "#C8102E"
page_bg <- "#1B2838"; card_bg <- "#213649"; deep <- "#171A21"; line_col <- "#2A475E"
ink <- "#FFFFFF"; ink2 <- "#C7D5E0"; muted <- "#8F98A0"; grid_col <- "#2E4A63"
# Chart font: Segoe UI on Windows; servers without it (e.g. shinyapps.io, Linux) get the first one installed
FONT <- local({
  have <- unique(systemfonts::system_fonts()$family)
  c(intersect(c("Segoe UI", "Liberation Sans", "DejaVu Sans", "Arial"), have), "sans")[1]
})

theme_dash <- function(base = 12, flip = FALSE) {
  t <- theme_minimal(base_size = base, base_family = FONT) +
    theme(
      panel.grid.minor = element_blank(),
      axis.text        = element_text(colour = ink2),
      axis.title       = element_text(colour = ink2, size = base - 1),
      plot.caption     = element_text(colour = muted, size = base - 3, hjust = 0),
      legend.position  = "none",
      plot.background  = element_rect(fill = card_bg, colour = NA),
      panel.background = element_rect(fill = card_bg, colour = NA),
      plot.margin      = margin(6, 12, 4, 4)
    )
  if (flip) t + theme(panel.grid.major.y = element_blank(),
                      panel.grid.major.x = element_line(colour = grid_col, linewidth = 0.3))
  else      t + theme(panel.grid.major.x = element_blank(),
                      panel.grid.major.y = element_line(colour = grid_col, linewidth = 0.3))
}

pct <- function(x, acc = 0.1) percent(x, accuracy = acc)

gi <- function(p, w = 6.4, h = 3.5) {
  girafe(ggobj = p, width_svg = w, height_svg = h, bg = card_bg, options = list(
    opts_tooltip(css = paste0("background:", deep, ";color:#fff;padding:6px 10px;border:1px solid ", blue, ";",
                              "border-radius:6px;font:13px 'Segoe UI',Arial,sans-serif;line-height:1.35;"),
                 opacity = 0.96, offx = 12, offy = 12),
    opts_hover(css = "opacity:0.75;cursor:pointer;"),
    opts_selection(type = "none"),
    opts_toolbar(saveaspng = FALSE),
    opts_sizing(rescale = TRUE)
  ))
}

# Rate table for one grouping variable (needs a `hit` column)
rate_by <- function(m, var) {
  m |> group_by({{ var }}) |>
    summarise(n = n(), hits = sum(hit), rate = mean(hit), .groups = "drop") |>
    filter(n >= MIN_N)
}

# Vertical bars of hit rate with an "all games" reference line; best group in full blue
rate_cols <- function(t, x, avg, xlab) {
  t <- t |> mutate(
    best = factor(rate == max(rate), levels = c(TRUE, FALSE)),
    tip  = sprintf("<b>%s</b><br>Hit rate: %s<br>%s hits out of %s games",
                   .data[[x]], pct(rate), comma(hits), comma(n)))
  ggplot(t, aes(.data[[x]], rate)) +
    geom_col_interactive(aes(fill = best, tooltip = tip, data_id = .data[[x]]), width = 0.62) +
    geom_hline(yintercept = avg, linetype = "22", colour = ink2, linewidth = 0.4) +
    geom_text(aes(label = pct(rate, 1)), vjust = -0.5, size = 3.6, colour = ink, family = FONT) +
    scale_fill_manual(values = c(`TRUE` = blue, `FALSE` = blue_light)) +
    scale_y_continuous(labels = percent, expand = expansion(mult = c(0, 0.18))) +
    labs(x = xlab, y = NULL) +
    theme_dash()
}

# ---- UI -------------------------------------------------------------------
chart_card <- function(title_id, sub, plot_id, height = "330px", icon = NULL) {
  card(full_screen = TRUE,
       card_header(div(class = "chart-title", textOutput(title_id, inline = TRUE)),
                   div(class = "chart-sub", if (!is.null(icon)) bs_icon(icon), sub)),
       card_body(girafeOutput(plot_id, height = height), padding = c(4, 8, 4, 8)))
}

intro <- function(icon, ...) div(class = "story-intro", bs_icon(icon, class = "intro-icon"), span(...))

kpi <- function(title, out, icon) value_box(span(bs_icon(icon, class = "kpi-icon"), title), out, max_height = "120px")

ui <- page_navbar(
  title = span(class = "brand",
               tags$img(src = "steam.png", alt = "Steam logo", class = "brand-steam"),
               span(class = "brand-text", "LOST IN THE FLOOD",
                    span(class = "brand-sub", "Who gets noticed on Steam?"))),
  window_title = "Lost in the Flood: Who Gets Noticed on Steam?",
  theme = bs_theme(version = 5, bg = page_bg, fg = ink2, primary = blue, secondary = line_col,
                   danger = red, "card-bg" = card_bg, "card-border-color" = line_col,
                   "navbar-bg" = deep, "link-color" = blue,
                   "input-bg" = deep, "input-border-color" = line_col,
                   base_font = font_collection("Segoe UI", "Helvetica Neue", "Arial", "sans-serif")),
  fillable = FALSE,
  header = tags$style(HTML("
    body{background:linear-gradient(180deg,#1B2838 0%,#171A21 100%) fixed}
    .navbar{border-bottom:1px solid #2A475E}
    .brand{display:flex;align-items:center;gap:12px}
    .brand-steam{height:34px;width:34px}
    .brand-text{font-weight:800;letter-spacing:.06em;color:#fff;font-size:1.05rem;line-height:1.1}
    .brand-sub{display:block;font-weight:400;letter-spacing:0;color:#66C0F4;font-size:.8rem}
    .navbar .nav-link{text-transform:uppercase;letter-spacing:.05em;font-size:.82rem;font-weight:600;color:#8F98A0}
    .navbar .nav-link.active,.navbar .nav-link:hover{color:#fff}
    .navbar .nav-link.active{box-shadow:inset 0 -3px 0 #66C0F4}
    .card{border-radius:8px}
    .card-header{background:transparent;border-bottom:1px solid #2A475E}
    .chart-title{font-weight:700;font-size:1rem;color:#fff;line-height:1.3}
    .chart-sub{color:#8F98A0;font-size:.78rem;margin-top:2px;text-transform:uppercase;letter-spacing:.04em}
    .chart-sub .bi{color:#66C0F4;margin-right:5px}
    .story-intro{display:flex;align-items:center;gap:10px;background:#171A21;border:1px solid #2A475E;
                 padding:10px 14px;margin:4px 0 14px;border-radius:8px;font-size:.95rem;color:#C7D5E0}
    .story-intro strong{color:#fff}
    .intro-icon{color:#C8102E;font-size:1.2rem;flex:none}
    .bslib-value-box{background:#213649 !important;border:1px solid #2A475E}
    .bslib-value-box .value-box-title{font-size:.78rem;color:#8F98A0;text-transform:uppercase;letter-spacing:.04em}
    .bslib-value-box .value-box-value{font-size:1.7rem;color:#66C0F4;font-weight:700}
    .kpi-icon{color:#66C0F4;margin-right:6px;font-size:1rem;vertical-align:-2px}
    .sidebar-title{text-transform:uppercase;letter-spacing:.06em;font-size:.85rem;color:#fff}
    .bslib-sidebar-layout>.sidebar{background:#171A21 !important;border-right:1px solid #2A475E}
    .form-label,.control-label{color:#C7D5E0;font-weight:600;font-size:.85rem}
    .selectize-input,.selectize-dropdown{background:#1B2838 !important;color:#C7D5E0 !important;border-color:#2A475E !important}
    .selectize-input input{color:#C7D5E0 !important}
    .btn-reset{background:#C8102E;border-color:#C8102E;color:#fff}
    .btn-reset:hover{background:#a50d26;border-color:#a50d26;color:#fff}
    .irs--shiny .irs-bar{background:#66C0F4;border-color:#66C0F4}
    .irs--shiny .irs-from,.irs--shiny .irs-to,.irs--shiny .irs-single{background:#66C0F4;color:#171A21}
    .irs--shiny .irs-line{background:#2A475E;border-color:#2A475E}
    .irs--shiny .irs-grid-text,.irs--shiny .irs-min,.irs--shiny .irs-max{color:#8F98A0;background:transparent}
    .form-check-input:checked{background-color:#66C0F4;border-color:#66C0F4}
    .footer-note{color:#8F98A0;font-size:.78rem;margin:8px 0 18px}
    .sidebar-note{color:#8F98A0;font-size:.8rem}
    .sidebar-note strong{color:#C7D5E0}
    #top_table table{font-size:.85rem;color:#C7D5E0}
    #top_table th{color:#fff;border-bottom-color:#66C0F4}
    .table{--bs-table-striped-bg:rgba(102,192,244,.06);--bs-table-hover-bg:rgba(102,192,244,.12);--bs-table-color:#C7D5E0;--bs-table-striped-color:#C7D5E0;--bs-table-hover-color:#fff}
    .about h1,.about h2,.about strong{color:#fff}
    /* chart text: the server's font may not exist in the viewer's browser, so name a stack */
    svg.ggiraph-svg text{font-family:'Segoe UI','Helvetica Neue',Arial,'DejaVu Sans',sans-serif !important}
  ")),
  sidebar = sidebar(
    width = 270,
    title = span(bs_icon("funnel"), " Filters"),
    sliderInput("years", "Release years", min = YEARS[1], max = YEARS[2],
                value = YEARS, step = 1, sep = ""),
    selectizeInput("genre", "Genres (any of)", choices = GENRES, multiple = TRUE,
                   options = list(placeholder = "All genres")),
    checkboxGroupInput("price", "Price tier", choices = TIERS, selected = TIERS),
    radioButtons("thr", "A \"hit\" means at least",
                 choices = c("100 reviews" = 100, "500 reviews" = 500, "1,000 reviews" = 1000),
                 selected = 500),
    actionButton("reset", "Reset filters", icon = icon("rotate-left"), class = "btn-sm btn-reset"),
    hr(),
    div(class = "sidebar-note",
        p(strong("Hit"), " = a game with enough reviews to show it found players."),
        p(HTML("Hit rates use games released <strong>2014–2024</strong>.")))
  ),

  # ---- Tab 1: the flood ----
  nav_panel(
    "1 · The flood", icon = bs_icon("water"),
    intro("water", strong("More games than ever, and most are never noticed.")),
    layout_column_wrap(
      width = 1/4, fill = FALSE,
      kpi("Games", textOutput("kpi_games"), "controller"),
      kpi("Reviews, typical game", textOutput("kpi_median"), "chat-square-text"),
      kpi("Reviews to the top 1%", textOutput("kpi_top1"), "trophy"),
      kpi("Hit rate", textOutput("kpi_hit"), "bullseye")
    ),
    layout_columns(
      col_widths = c(6, 6),
      chart_card("t_releases", "Games released per year", "p_releases", icon = "calendar3"),
      chart_card("t_hityear", "Hit rate by release year", "p_hityear", icon = "graph-down-arrow")
    ),
    layout_columns(
      col_widths = c(5, 7),
      chart_card("t_tail", "Share of all reviews", "p_tail", icon = "pie-chart"),
      chart_card("t_genre", "Hit rate by genre", "p_genre", "360px", icon = "joystick")
    )
  ),

  # ---- Tab 2: what breaks through ----
  nav_panel(
    "2 · What breaks through", icon = bs_icon("rocket-takeoff"),
    intro("rocket-takeoff", strong("Hits are built to reach more players."), " (Associations, not causes.)"),
    layout_columns(
      col_widths = c(4, 4, 4),
      chart_card("t_lang", "Hit rate by languages supported", "p_lang", "300px", icon = "translate"),
      chart_card("t_platform", "Hit rate by platforms", "p_platform", "300px", icon = "pc-display"),
      chart_card("t_price", "Hit rate by price", "p_price", "300px", icon = "tag")
    ),
    layout_columns(
      col_widths = c(6, 6),
      chart_card("t_tags", "Hit rate vs. average, by player tag", "p_tags", "420px", icon = "tags"),
      div(
        chart_card("t_ai_share", "Releases disclosing AI use", "p_ai_share", "190px", icon = "robot"),
        chart_card("t_ai_hit", "Hit rate, 2024 releases", "p_ai_hit", "150px", icon = "cpu")
      )
    )
  ),

  # ---- Tab 3: about the data ----
  nav_panel(
    "About the data", icon = bs_icon("info-circle"),
    layout_columns(
      col_widths = c(5, 7),
      card(card_header(div(class = "chart-title", bs_icon("database"), " Source and method")),
           div(class = "about", markdown("
**Data.** *Steam Games Dataset* by Fronkon Games, Kaggle, MIT license. Collected with the open-source Steam-Games-Scraper from the
Steam Store API and SteamSpy; snapshot downloaded 13 Dec 2026 (155,369 entries, 46 columns).

**Cleaning.** Removed playtests (8,145), soundtracks, entries with no genre, software and video entries
with no game genre (1,784), and releases before 2006. **145,101 games** remain.

**Definitions.**
- *Reviews* = positive + negative Steam user reviews. Used as the measure of attention, because Steam
  does not publish sales and owner counts are only given as wide ranges.
- *Hit* = a game with at least 500 reviews (change it in the sidebar). The pattern is the same at 100 and 1,000.
- *Hit rates* use games released **2014–2024** (89,012 games): review data for games released after
  early 2025 is largely missing from the snapshot, and newer games have had less time to collect reviews.
- *AI disclosure* is Steam's own flag, required for new games since January 2024.

**Limitations.** Reviews are a proxy for sales. The release date is the full-release date, so
Early Access games appear in the year they left Early Access. Delisted games are missing
(survivorship). About 17% of 2014–2024 games have no player tags. All results are associations, not causes.

**Disclaimer.** Independent analysis, not affiliated with or endorsed by Valve. Steam logo from
Wikimedia Commons; Steam is a trademark of Valve Corporation.
"))),
      card(card_header(div(class = "chart-title", bs_icon("star-fill"), " Most-reviewed games in your selection"),
                       div(class = "chart-sub", "Top 15 by number of reviews; changes with the filters")),
           tableOutput("top_table"))
    )
  ),
  nav_spacer(),
  nav_item(tags$a(bs_icon("database"), "Data (Kaggle)",
                  href = "https://www.kaggle.com/datasets/fronkongames/steam-games-dataset",
                  target = "_blank"))
)

# ---- Server ---------------------------------------------------------------
server <- function(input, output, session) {

  observeEvent(input$reset, {
    updateSliderInput(session, "years", value = YEARS)
    updateSelectizeInput(session, "genre", selected = character(0))
    updateCheckboxGroupInput(session, "price", selected = TIERS)
    updateRadioButtons(session, "thr", selected = 500)
  })

  thr <- reactive(as.numeric(input$thr))

  sel <- reactive({
    validate(need(length(input$price) > 0, "Pick at least one price tier."))
    g <- games |> filter(year >= input$years[1], year <= input$years[2], price_tier %in% input$price)
    if (length(input$genre)) g <- g |> filter(appid %in% genres$appid[genres$genre %in% input$genre])
    validate(need(nrow(g) > 0, "No games match these filters."))
    g
  })

  mat <- reactive({
    m <- sel() |> filter(year >= MATURE[1], year <= MATURE[2]) |> mutate(hit = reviews >= thr())
    validate(need(nrow(m) >= MIN_N,
                  "Hit-rate charts need games released 2014–2024. Widen the year range or other filters."))
    m
  })
  avg_hit <- reactive(mean(mat()$hit))
  thr_lab <- reactive(paste0(comma(thr()), "+ reviews"))

  # ---- KPIs ----
  output$kpi_games <- renderText(comma(nrow(sel())))
  output$kpi_median <- renderText(comma(median(mat()$reviews)))
  top1 <- reactive({
    r <- sort(mat()$reviews, decreasing = TRUE)
    sum(head(r, max(1, round(length(r) * 0.01)))) / sum(r)
  })
  output$kpi_top1 <- renderText(pct(top1(), 1))
  output$kpi_hit <- renderText(pct(avg_hit()))

  # ---- 1. Releases per year ----
  releases <- reactive(sel() |> count(year))
  output$t_releases <- renderText({
    r <- releases()
    last_full <- r |> filter(year <= 2025) |> slice_max(year, n = 1)
    base <- if (2017 %in% r$year) r |> filter(year == 2017) else r |> slice_min(year, n = 1)
    if (nrow(last_full) == 0 || last_full$year <= base$year) return("Games released per year")
    sprintf("Releases up %s× since %d", number(last_full$n / base$n, accuracy = 0.1), base$year)
  })
  output$p_releases <- renderGirafe({
    r <- releases() |> mutate(
      partial = factor(year == 2026, levels = c(FALSE, TRUE)),
      tip = sprintf("<b>%d</b><br>%s games released%s", year, comma(n),
                    ifelse(year == 2026, "<br><i>2026 runs to 12 Dec; recent entries are less complete</i>", "")))
    p <- ggplot(r, aes(year, n)) +
      geom_col_interactive(aes(fill = partial, tooltip = tip, data_id = year), width = 0.78) +
      scale_fill_manual(values = c(`FALSE` = blue, `TRUE` = blue_light)) +
      scale_y_continuous(labels = comma, expand = expansion(mult = c(0, 0.1))) +
      scale_x_continuous(breaks = pretty_breaks(6)) +
      labs(x = NULL, y = NULL,
           caption = "2026 incomplete (to 12 Dec).") +
      theme_dash()
    if (2017 >= min(r$year) && 2017 <= max(r$year)) {
      p <- p + geom_vline(xintercept = 2016.5, linetype = "22", colour = ink2, linewidth = 0.4) +
        annotate("text", x = 2016.2, y = max(r$n) * 0.92, hjust = 1, size = 3.2, colour = ink2,
                 family = FONT, lineheight = 0.95,
                 label = "2017: Steam Direct\nopens the store")
    }
    gi(p)
  })

  # ---- 2. Hit rate by release year ----
  hit_year <- reactive(mat() |> group_by(year) |>
                         summarise(n = n(), hits = sum(hit), rate = mean(hit), .groups = "drop"))
  output$t_hityear <- renderText({
    h <- hit_year()
    if (nrow(h) < 2) return("Hit rate by release year")
    sprintf("Hit rate fell from %s to %s", pct(first(h$rate), 1), pct(last(h$rate), 1))
  })
  output$p_hityear <- renderGirafe({
    h <- hit_year() |> mutate(tip = sprintf("<b>%d releases</b><br>Hit rate: %s<br>%s hits out of %s games",
                                            year, pct(rate), comma(hits), comma(n)))
    ends <- h |> filter(year %in% range(year))
    p <- ggplot(h, aes(year, rate)) +
      geom_line(colour = blue, linewidth = 0.9) +
      geom_point_interactive(aes(tooltip = tip, data_id = year), colour = blue, fill = card_bg,
                             shape = 21, size = 3, stroke = 1.4) +
      geom_text(data = ends, aes(label = pct(rate, 1)), vjust = -1.1, size = 3.6, colour = ink, family = FONT) +
      scale_y_continuous(labels = percent, limits = c(0, NA), expand = expansion(mult = c(0, 0.18))) +
      scale_x_continuous(breaks = pretty_breaks(6)) +
      labs(x = NULL, y = NULL) +
      theme_dash()
    gi(p)
  })

  # ---- 3. Long tail ----
  tail_tbl <- reactive({
    r <- sort(mat()$reviews, decreasing = TRUE); N <- length(r); tot <- sum(r)
    top <- function(k) { n <- max(1, round(N * k)); c(n = n, share = sum(head(r, n)) / tot) }
    b50 <- floor(N / 2)
    tibble(
      group = c("Top 0.1%", "Top 1%", "Top 10%", "Bottom 50%"),
      games = c(top(.001)["n"], top(.01)["n"], top(.1)["n"], b50),
      share = c(top(.001)["share"], top(.01)["share"], top(.1)["share"], sum(tail(r, b50)) / tot)
    ) |> mutate(group = factor(group, levels = rev(group)))
  })
  output$t_tail <- renderText(sprintf("Top 1%% of games get %s of reviews", pct(top1(), 1)))
  output$p_tail <- renderGirafe({
    t <- tail_tbl() |> mutate(
      focus = factor(group == "Top 1%", levels = c(TRUE, FALSE)),
      tip = sprintf("<b>%s of games</b> (%s games)<br>%s of all reviews", group, comma(games), pct(share)),
      lab = ifelse(share < 0.001, "<0.1%", pct(share, 0.1)))
    p <- ggplot(t, aes(share, group)) +
      geom_col_interactive(aes(fill = focus, tooltip = tip, data_id = group), width = 0.6) +
      geom_text(aes(label = lab), hjust = -0.15, size = 3.6, colour = ink, family = FONT) +
      scale_fill_manual(values = c(`TRUE` = blue, `FALSE` = blue_light)) +
      scale_x_continuous(labels = percent, limits = c(0, 1.12), breaks = seq(0, 1, .25)) +
      labs(x = NULL, y = NULL) +
      theme_dash(flip = TRUE)
    gi(p, w = 5, h = 3.5)
  })

  # ---- 4. Genre ----
  genre_tbl <- reactive(mat() |> inner_join(genres, by = "appid") |> rate_by(genre))
  output$t_genre <- renderText({
    g <- genre_tbl(); if (nrow(g) < 2) return("Hit rate by genre")
    b <- g |> slice_max(rate, n = 1); w <- g |> slice_min(rate, n = 1)
    sprintf("%s hits most (%s), %s least (%s)", b$genre, pct(b$rate, 1), w$genre, pct(w$rate, 1))
  })
  output$p_genre <- renderGirafe({
    g <- genre_tbl() |> mutate(
      above = factor(rate >= avg_hit(), levels = c(TRUE, FALSE)),
      genre = reorder(genre, rate),
      tip = sprintf("<b>%s</b><br>Hit rate: %s<br>%s hits out of %s games",
                    genre, pct(rate), comma(hits), comma(n)))
    p <- ggplot(g, aes(rate, genre)) +
      geom_col_interactive(aes(fill = above, tooltip = tip, data_id = genre), width = 0.66) +
      geom_vline(xintercept = avg_hit(), linetype = "22", colour = ink2, linewidth = 0.4) +
      annotate("text", x = avg_hit(), y = nrow(g) + 0.75, label = paste0(" all games ", pct(avg_hit())),
               hjust = 0, vjust = 0.5, size = 3.2, colour = ink2, family = FONT) +
      scale_y_discrete(expand = expansion(add = c(0.6, 1.1))) +
      geom_text(aes(label = pct(rate, 1)), hjust = -0.2, size = 3.4, colour = ink, family = FONT) +
      scale_fill_manual(values = c(`TRUE` = blue, `FALSE` = blue_light)) +
      scale_x_continuous(labels = percent, expand = expansion(mult = c(0, 0.15))) +
      labs(x = NULL, y = NULL) +
      theme_dash(flip = TRUE)
    gi(p, w = 7, h = 4)
  })

  # ---- 5. Languages ----
  lang_tbl <- reactive(rate_by(mat(), lang_band))
  output$t_lang <- renderText({
    t <- lang_tbl(); lo <- t |> filter(lang_band == "0-1")
    b <- t |> slice_max(rate, n = 1)
    if (nrow(lo) == 0 || lo$rate == 0) return("Hit rate by languages supported")
    sprintf("%s languages: %s× the hit rate", b$lang_band, number(b$rate / lo$rate, accuracy = 0.1))
  })
  output$p_lang <- renderGirafe(gi(rate_cols(lang_tbl(),
                                             "lang_band", avg_hit(), NULL), w = 4.6, h = 3.4))

  # ---- 6. Platforms ----
  plat_tbl <- reactive(rate_by(mat() |> filter(platform != "Other"), platform) |>
                         mutate(platform = recode(as.character(platform),
                                                  "Windows only" = "Windows\nonly",
                                                  "Win + one other" = "+ Mac or\nLinux",
                                                  "Win + Mac + Linux" = "+ Mac and\nLinux")) |>
                         mutate(platform = factor(platform, levels = c("Windows\nonly", "+ Mac or\nLinux", "+ Mac and\nLinux"))))
  output$t_platform <- renderText({
    t <- plat_tbl(); if (nrow(t) < 2) return("Hit rate by platform")
    sprintf("Mac + Linux too: %s× the hit rate", number(last(t$rate) / first(t$rate), accuracy = 0.1))
  })
  output$p_platform <- renderGirafe(gi(rate_cols(plat_tbl(), "platform", avg_hit(), NULL), w = 4.6, h = 3.4))

  # ---- 7. Price ----
  price_tbl <- reactive(rate_by(mat(), price_tier) |> mutate(price_tier = droplevels(price_tier)))
  output$t_price <- renderText({
    t <- price_tbl(); if (nrow(t) < 2) return("Hit rate by price tier")
    b <- t |> slice_max(rate, n = 1); w <- t |> slice_min(rate, n = 1)
    sprintf("%s hits most (%s), %s least (%s)", b$price_tier, pct(b$rate, 1), w$price_tier, pct(w$rate, 1))
  })
  output$p_price <- renderGirafe(gi(rate_cols(price_tbl(), "price_tier", avg_hit(), NULL),
                                    w = 4.6, h = 3.4))

  # ---- 8. Tags ----
  tag_tbl <- reactive({
    m <- mat() |> select(appid, hit)
    tg <- tag_df |> inner_join(m, by = "appid")
    base <- mean(m$hit[m$appid %in% tg$appid])
    t <- tg |> group_by(tag) |> summarise(n = n(), hits = sum(hit), rate = mean(hit), .groups = "drop") |>
      filter(n >= 100, hits >= 1) |> mutate(lift = rate / base)
    bind_rows(slice_max(t, lift, n = 10, with_ties = FALSE),
              slice_min(t, lift, n = 6, with_ties = FALSE)) |>
      distinct(tag, .keep_all = TRUE) |> mutate(base = base)
  })
  output$t_tags <- renderText({
    t <- tag_tbl() |> arrange(desc(lift)); if (nrow(t) < 3) return("Player tags and hit rate")
    sprintf("%s and %s games hit %s× more often", t$tag[1], t$tag[2], number(t$lift[2], 0.1))
  })
  output$p_tags <- renderGirafe({
    t <- tag_tbl() |> mutate(
      above = factor(lift >= 1, levels = c(TRUE, FALSE)),
      tag = reorder(as.character(tag), lift),
      tip = sprintf("<b>%s</b><br>Hit rate: %s (average tagged game: %s)<br>%s× the average<br>%s games",
                    tag, pct(rate), pct(base), number(lift, 0.01), comma(n)))
    p <- ggplot(t, aes(log2(lift), tag)) +
      geom_col_interactive(aes(fill = above, tooltip = tip, data_id = tag), width = 0.66) +
      geom_vline(xintercept = 0, colour = ink2, linewidth = 0.5) +
      geom_text(aes(label = paste0(number(lift, 0.1), "×"),
                    hjust = ifelse(lift >= 1, -0.15, 1.15)), size = 3.3, colour = ink, family = FONT) +
      scale_fill_manual(values = c(`TRUE` = blue, `FALSE` = red)) +
      scale_x_continuous(labels = function(x) paste0(number(2^x, 0.01), "×"),
                         breaks = log2(c(0.25, 0.5, 1, 2, 4)), expand = expansion(mult = 0.18)) +
      labs(x = "vs. average (log scale)", y = NULL) +
      theme_dash(flip = TRUE)
    gi(p, w = 6.6, h = 4.6)
  })

  # ---- 9. AI disclosure ----
  ai_share <- reactive(sel() |> filter(year >= 2020) |> group_by(year) |>
                         summarise(n = n(), ai = sum(uses_ai), share = mean(uses_ai), .groups = "drop"))
  output$t_ai_share <- renderText({
    a <- ai_share(); if (nrow(a) < 2) return("Games disclosing AI use")
    sprintf("%s of %d releases disclose AI", pct(last(a$share), 1), last(a$year))
  })
  output$p_ai_share <- renderGirafe({
    validate(need(nrow(ai_share()) > 0, "Select years from 2020 onward to see AI disclosure."))
    a <- ai_share() |> mutate(tip = sprintf("<b>%d</b><br>%s of %s releases (%s) disclose AI",
                                            year, comma(ai), comma(n), pct(share)))
    p <- ggplot(a, aes(year, share)) +
      geom_col_interactive(aes(tooltip = tip, data_id = year), fill = orange, width = 0.7) +
      geom_text(aes(label = pct(share, 1)), vjust = -0.4, size = 3.2, colour = ink, family = FONT) +
      scale_y_continuous(labels = percent, expand = expansion(mult = c(0, 0.2))) +
      scale_x_continuous(breaks = unique(a$year)) +
      labs(x = NULL, y = NULL) +
      theme_dash() + theme(axis.text.y = element_blank(), panel.grid.major.y = element_blank())
    gi(p, w = 6.4, h = 2.2)
  })

  ai_hit <- reactive({
    s <- sel() |> filter(year == 2024) |> mutate(hit = reviews >= thr())
    validate(need(nrow(s) >= MIN_N, "Include 2024 in the year range to compare AI-disclosing games."))
    s |> mutate(group = factor(ifelse(uses_ai, "Discloses AI", "No AI disclosed"),
                               levels = c("Discloses AI", "No AI disclosed"))) |>
      group_by(group) |> summarise(n = n(), hits = sum(hit), rate = mean(hit), .groups = "drop")
  })
  output$t_ai_hit <- renderText({
    a <- ai_hit(); if (nrow(a) < 2 || min(a$rate) == 0) return("Hit rate by AI disclosure")
    r <- a$rate[a$group == "Discloses AI"] / a$rate[a$group == "No AI disclosed"]
    sprintf("AI games hit %s as often", ifelse(abs(r - 0.5) < 0.1, "about half", paste0(number(r, 0.1), "×")))
  })
  output$p_ai_hit <- renderGirafe({
    a <- ai_hit() |> mutate(tip = sprintf("<b>%s</b> (2024 releases)<br>Hit rate: %s<br>%s hits out of %s games",
                                          group, pct(rate), comma(hits), comma(n)))
    p <- ggplot(a, aes(rate, group)) +
      geom_col_interactive(aes(fill = group, tooltip = tip, data_id = group), width = 0.6) +
      geom_text(aes(label = pct(rate)), hjust = -0.15, size = 3.4, colour = ink, family = FONT) +
      scale_fill_manual(values = c("No AI disclosed" = blue, "Discloses AI" = orange)) +
      scale_x_continuous(labels = percent, expand = expansion(mult = c(0, 0.25))) +
      labs(x = NULL, y = NULL) +
      theme_dash(flip = TRUE) + theme(axis.text.x = element_blank(), panel.grid.major.x = element_blank())
    gi(p, w = 6.4, h = 1.5)
  })

  # ---- Table ----
  output$top_table <- renderTable({
    sel() |> slice_max(reviews, n = 15, with_ties = FALSE) |>
      transmute(Game = name, Year = as.integer(year),
                Price = ifelse(price == 0, "Free", dollar(price)),
                Reviews = comma(reviews),
                `% positive` = ifelse(is.na(pct_positive), "–", paste0(round(pct_positive), "%")),
                Developer = substr(developer, 1, 28))
  }, striped = TRUE, hover = TRUE, spacing = "s", width = "100%", align = "llrrrl")
}

shinyApp(ui, server)
