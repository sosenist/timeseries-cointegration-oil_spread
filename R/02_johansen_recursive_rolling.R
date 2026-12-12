# 02_johansen_recursive_rolling.R
# Rozdział 3 pracy: test śladu Johansena w oknie rozszerzającym się
# (Wykres 10) i rolowanym (Wykresy 11-14).
#
# Specyfikacja: VECM z trendem w relacji kointegrującej (ecdet = "trend"),
# rząd opóźnień K z kryterium AIC (minimum 2). Raportowana statystyka
# dotyczy H0: r = 0. Wartość krytyczna 5% dla tej specyfikacji to 25.32.
#
# Wymaga: data/oil_weekly.csv (uruchom najpierw 00_data.R)

library(xts)
library(urca)
library(vars)
library(ggplot2)

dir.create("figures", showWarnings = FALSE)

oil <- read.csv("data/oil_weekly.csv")
oil <- xts(oil[, c("brent", "wti")], order.by = as.Date(oil$date))
n_obs <- nrow(oil)

# ---- Jedno wywołanie testu Johansena ---------------------------------------

johansen_trace <- function(window_data, lag_max = 10) {
  x <- coredata(window_data)
  tryCatch({
    k_aic <- VARselect(x, lag.max = lag_max, type = "trend")$selection[["AIC(n)"]]
    K <- max(2, k_aic)
    jo <- ca.jo(x, K = K, type = "trace", ecdet = "trend", spec = "longrun")
    # teststat i cval są ułożone od r <= 1 do r = 0; bierzemy wiersz r = 0
    c(stat = unname(jo@teststat[2]),
      cv5  = unname(jo@cval[2, "5pct"]),
      K    = K)
  }, error = function(e) {
    warning("Okno do ", format(index(window_data)[nrow(window_data)]),
            ": ", conditionMessage(e))
    c(stat = NA_real_, cv5 = NA_real_, K = NA_real_)
  })
}

# ---- Okno rozszerzające się (Wykres 10) ------------------------------------

recursive_test <- function(data, start_point = 100, step = 52) {
  ends <- seq(start_point + step, nrow(data), by = step)
  res <- t(sapply(ends, function(e) johansen_trace(data[1:e, ])))
  data.frame(data = index(data)[ends], res)
}

# ---- Okno rolowane (Wykresy 11-14) -----------------------------------------

rolling_test <- function(data, window, step) {
  starts <- seq(1, nrow(data) - window + 1, by = step)
  res <- t(sapply(starts, function(s) johansen_trace(data[s:(s + window - 1), ])))
  data.frame(data = index(data)[starts + window - 1], res)
}

# ---- Wykres -----------------------------------------------------------------

plot_trace <- function(res, title, file) {
  p <- ggplot(res, aes(x = data)) +
    geom_line(aes(y = stat, colour = "statystyka testu śladu")) +
    geom_line(aes(y = cv5,  colour = "wartość krytyczna 5%"), linetype = "dashed") +
    scale_colour_manual(name = NULL,
                        values = c("statystyka testu śladu" = "#1f77b4",
                                   "wartość krytyczna 5%"   = "#d62728")) +
    labs(title = title, x = NULL, y = "statystyka śladu (H0: r = 0)") +
    theme_minimal() +
    theme(legend.position = "top")
  ggsave(file, p, width = 9, height = 5, dpi = 150)
  p
}

# ---- Uruchomienie: parametry jak w pracy -----------------------------------

rec <- recursive_test(oil, start_point = 100, step = 52)
plot_trace(rec, "Okno rozszerzające się: start 100 tyg., krok 52 tyg.",
           "figures/johansen_recursive.png")

configs <- list(
  list(window = 260,  step = 10, file = "figures/johansen_rolling_260w_10w.png"),
  list(window = 520,  step = 10, file = "figures/johansen_rolling_520w_10w.png"),
  list(window = 1040, step = 10, file = "figures/johansen_rolling_1040w_10w.png"),
  list(window = 520,  step = 26, file = "figures/johansen_rolling_520w_26w.png")
)

rolling_results <- lapply(configs, function(cfg) {
  res <- rolling_test(oil, cfg$window, cfg$step)
  plot_trace(res,
             sprintf("Okno rolowane: %d tyg., krok %d tyg.", cfg$window, cfg$step),
             cfg$file)
  res
})
names(rolling_results) <- sapply(configs, function(cfg)
  sprintf("w%d_s%d", cfg$window, cfg$step))

dir.create("results", showWarnings = FALSE)
write.csv(rec, "results/johansen_recursive.csv", row.names = FALSE)
for (nm in names(rolling_results)) {
  write.csv(rolling_results[[nm]],
            sprintf("results/johansen_rolling_%s.csv", nm), row.names = FALSE)
}
