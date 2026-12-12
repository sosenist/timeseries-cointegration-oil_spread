# 00_data.R
# Pobiera dzienne ceny spot Brent i WTI z FRED (bez klucza API),
# zamienia je na dane tygodniowe i zapisuje w data/.
#
# Źródło: FRED, serie DCOILBRENTEU (Brent) i DCOILWTICO (WTI).

library(xts)

start_date <- as.Date("1987-11-10")
end_date   <- as.Date("2019-05-01")

dir.create("data", showWarnings = FALSE)

fetch_fred <- function(series_id, start, end) {
  url <- paste0("https://fred.stlouisfed.org/graph/fredgraph.csv?id=", series_id,
                "&cosd=", start, "&coed=", end)
  raw <- read.csv(url, stringsAsFactors = FALSE, na.strings = c(".", ""))
  names(raw) <- c("date", "value")
  raw$date  <- as.Date(raw$date)
  raw$value <- as.numeric(raw$value)
  raw <- raw[!is.na(raw$value), ]
  xts(raw$value, order.by = raw$date)
}

brent_d <- fetch_fred("DCOILBRENTEU", start_date, end_date)
wti_d   <- fetch_fred("DCOILWTICO",   start_date, end_date)

# Tygodniowo: ostatnie notowanie w danym tygodniu
to_weekly_last <- function(x) {
  ep <- endpoints(x, on = "weeks")
  x[ep]
}

brent_w <- to_weekly_last(brent_d)
wti_w   <- to_weekly_last(wti_d)

# Łączymy po tygodniu (koniec tygodnia), żeby daty Brent i WTI się zgadzały
week_key <- function(x) as.Date(cut(index(x), "week"))
index(brent_w) <- week_key(brent_w)
index(wti_w)   <- week_key(wti_w)

oil_w <- merge(brent = brent_w, wti = wti_w, join = "inner")
colnames(oil_w) <- c("brent", "wti")

write.csv(data.frame(date = index(oil_w), coredata(oil_w)),
          "data/oil_weekly.csv", row.names = FALSE)
write.csv(data.frame(date = index(brent_d), brent = coredata(brent_d)),
          "data/brent_daily.csv", row.names = FALSE)
write.csv(data.frame(date = index(wti_d), wti = coredata(wti_d)),
          "data/wti_daily.csv", row.names = FALSE)

cat("Zapisano", nrow(oil_w), "obserwacji tygodniowych do data/oil_weekly.csv\n")
