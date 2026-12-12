# 03_kalman_filter_dlm.R
# Rozdział 4 pracy: regresja ze zmiennymi w czasie parametrami (filtr Kalmana).
#
#   dBrent_t = g1_t * Brent_{t-1} + g2_t * WTI_{t-1} + e_t
#   g_t = g_{t-1} + w_t          (parametry jako błądzenie losowe)
#
# g1 to parametr korekty, a g = g2 / g1 to znormalizowany współczynnik
# relacji kointegrującej (1, g).
#
# UWAGA: oryginalnego kodu z tego rozdziału nie było w repozytorium.
# Ten skrypt odtwarza metodę z opisu w pracy. Wariancje szumów są
# estymowane metodą największej wiarygodności (dlmMLE), więc wyniki
# mogą się różnić od wykresów 15-17 w pracy.
#
# Wymaga: data/oil_weekly.csv (uruchom najpierw 00_data.R)

library(xts)
library(dlm)

dir.create("figures", showWarnings = FALSE)
dir.create("results", showWarnings = FALSE)

oil <- read.csv("data/oil_weekly.csv")
oil <- xts(oil[, c("brent", "wti")], order.by = as.Date(oil$date))

y <- as.numeric(diff(oil$brent))[-1]               # dBrent_t
X <- cbind(brent_lag = as.numeric(oil$brent)[-nrow(oil)],
           wti_lag   = as.numeric(oil$wti)[-nrow(oil)])
dates <- index(oil)[-1]

# ---- Model i estymacja wariancji -------------------------------------------

build_model <- function(par) {
  dlmModReg(X, addInt = FALSE,
            dV = exp(par[1]),
            dW = exp(par[2:3]))
}

init <- c(log(var(y)), -10, -10)
fit  <- dlmMLE(y, parm = init, build = build_model, hessian = TRUE)
if (fit$convergence != 0) warning("dlmMLE nie osiągnął zbieżności")

cat("Wariancje: V =", exp(fit$par[1]),
    " W =", paste(signif(exp(fit$par[2:3]), 3), collapse = ", "), "\n")

model <- build_model(fit$par)
filt  <- dlmFilter(y, model)

# Pierwszy wiersz filt$m to stan początkowy (m0), więc go pomijamy
g1 <- filt$m[-1, 1]
g2 <- filt$m[-1, 2]
g  <- g2 / g1

# Błędy standardowe filtrowanych parametrów (pasma ±2 SE)
se <- t(sapply(dlmSvd2var(filt$U.C, filt$D.C)[-1], function(v) sqrt(diag(v))))

params <- data.frame(data = dates, g1 = g1, g2 = g2, g = g,
                     g1_se = se[, 1], g2_se = se[, 2])
write.csv(params, "results/kalman_parameters.csv", row.names = FALSE)

# ---- Wykresy (Wykresy 15-17) -----------------------------------------------
# Pierwsze 52 tygodnie pomijamy na wykresach: filtr startuje z rozproszonego
# rozkładu początkowego i na początku jego estymaty są niestabilne.

burn_in <- 52
keep <- seq_len(nrow(params)) > burn_in
p <- params[keep, ]

plot_param <- function(est, se, title, file) {
  png(file, width = 1200, height = 600, res = 140)
  plot(p$data, est, type = "l", main = title, xlab = "", ylab = "")
  if (!is.null(se)) {
    lines(p$data, est + 2 * se, lty = 3, col = "grey40")
    lines(p$data, est - 2 * se, lty = 3, col = "grey40")
  }
  abline(h = 0, col = "red", lty = 2)
  dev.off()
}

plot_param(p$g1, p$g1_se, "Parametr g1 (korekta) w czasie", "figures/kalman_gamma1.png")
plot_param(p$g2, p$g2_se, "Parametr g2 w czasie",           "figures/kalman_gamma2.png")
plot_param(p$g,  NULL,    "g = g2 / g1 w czasie",           "figures/kalman_gamma.png")

# Stosunek g2/g1 jest niestabilny, gdy g1 jest bliskie zera.
# Ile obserwacji ma |g1| mniejsze niż 2 błędy standardowe:
cat("Odsetek tygodni z g1 nieistotnym (|g1| < 2 SE):",
    round(mean(abs(p$g1) < 2 * p$g1_se), 3), "\n")
