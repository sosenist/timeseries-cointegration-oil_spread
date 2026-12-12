# 01_descriptive_and_unit_roots.R
# Rozdział 2 pracy: statystyki opisowe przyrostów (Tabela 2),
# wykres spreadu (Wykres 3) i testy stacjonarności (Tabela 3).
#
# Wymaga: data/oil_weekly.csv (uruchom najpierw 00_data.R)

library(xts)
library(urca)
library(tseries)   # jarque.bera.test

dir.create("figures", showWarnings = FALSE)

oil <- read.csv("data/oil_weekly.csv")
oil <- xts(oil[, c("brent", "wti")], order.by = as.Date(oil$date))

# ---- Statystyki opisowe przyrostów (Tabela 2) ------------------------------

d_oil <- na.omit(diff(oil))

skewness <- function(x) mean((x - mean(x))^3) / sd(x)^3
kurtosis_excess <- function(x) mean((x - mean(x))^4) / sd(x)^4 - 3

describe <- function(x) {
  x <- as.numeric(x)
  c(srednia      = mean(x),
    maksimum     = max(x),
    minimum      = min(x),
    mediana      = median(x),
    kwantyl_1    = unname(quantile(x, 0.25)),
    kwantyl_3    = unname(quantile(x, 0.75)),
    skosnosc     = skewness(x),
    kurtoza_nadw = kurtosis_excess(x),
    JB           = unname(jarque.bera.test(x)$statistic),
    n            = length(x))
}

tab2 <- round(sapply(d_oil, describe), 3)
print(tab2)

# QQ-plot dla Brent (Wykres 8)
png("figures/qqplot_brent.png", width = 800, height = 800, res = 120)
qqnorm(as.numeric(d_oil$brent), main = "QQ-plot przyrostów Brent")
qqline(as.numeric(d_oil$brent), col = "red")
dev.off()

# ---- Spread Brent - WTI (Wykres 3) ------------------------------------------

spread <- oil$brent - oil$wti
png("figures/brent_wti_spread.png", width = 1200, height = 700, res = 140)
plot(spread["2000/"], main = "Spread Brent - WTI (USD/bbl)")
dev.off()

# ---- Testy stacjonarności (Tabela 3) ---------------------------------------
# Poziomy i pierwsze różnice. Dla I(1): na poziomach brak odrzucenia H0
# (ADF, PP) / odrzucenie H0 (KPSS); na różnicach odwrotnie.

unit_root_table <- function(x, name) {
  x <- as.numeric(na.omit(x))
  adf  <- ur.df(x, type = "drift", selectlags = "AIC", lags = 10)
  pp   <- ur.pp(x, type = "Z-tau", model = "constant", lags = "short")
  kpss <- ur.kpss(x, type = "mu", lags = "short")
  data.frame(
    szereg     = name,
    ADF_stat   = adf@teststat[1],
    ADF_kr5    = adf@cval[1, "5pct"],
    PP_stat    = pp@teststat,
    PP_kr5     = pp@cval[1, "5pct"],
    KPSS_stat  = kpss@teststat,
    KPSS_kr5   = kpss@cval[1, "5pct"],
    row.names  = NULL
  )
}

tab3 <- rbind(
  unit_root_table(oil$brent,       "Brent (poziomy)"),
  unit_root_table(oil$wti,         "WTI (poziomy)"),
  unit_root_table(diff(oil$brent), "dBrent (różnice)"),
  unit_root_table(diff(oil$wti),   "dWTI (różnice)")
)
print(tab3, digits = 3)

# ---- Dryf -------------------------------------------------------------------
# Średni przyrost (dryf) i jego istotność: regresja przyrostów na stałą.
summary(lm(as.numeric(d_oil$brent) ~ 1))
summary(lm(as.numeric(d_oil$wti) ~ 1))
