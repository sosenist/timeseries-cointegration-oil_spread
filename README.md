# The Divergence of Crude Oil Prices: Brent–WTI Spread

**Time-varying cointegration analysis of the Brent and WTI oil benchmarks (1987–2019)**

Master's thesis · *Quantitative Methods in Economics and Information Systems*
Author: **Mateusz Sosnowski** · Supervisor: dr Piotr Mielus · Warsaw, 2019

![R](https://img.shields.io/badge/language-R-276DC3?logo=r)
![Topic](https://img.shields.io/badge/topic-cointegration%20%7C%20VECM%20%7C%20Kalman%20filter-informational)

> 🇵🇱 **Po polsku:** Praca magisterska „Dywergencja cen ropy naftowej. Analiza różnicy cen pomiędzy Brent i WTI”. Bada, czy relacja kointegrująca między Brent i WTI jest stała w czasie, przy użyciu rekurencyjnego i rolowanego testu śladu Johansena oraz regresji ze zmiennymi parametrami estymowanej filtrem Kalmana. Pełny tekst: [`thesis/`](thesis/).

---

## Research question

Is the world oil market *"one great pool"* (Adelman, 1984)? If it is, the two main benchmarks, **Brent** (North Sea) and **WTI** (Cushing, Oklahoma), should stay cointegrated, with the spread reflecting only quality and transport costs.

The thesis asks:

1. Is the Brent/WTI cointegrating relation stable over time? If not, how and when does it change?
2. Do fixed-parameter models (Johansen VECM) and time-varying-parameter models (Kalman filter) agree?
3. Which events started the divergence, and which ones changed the relation permanently?

![Brent–WTI spread](figures/brent_wti_spread.png)
*Brent minus WTI, USD/bbl, 2000–2019. WTI traded at a premium until about 2010, then moved to a deep and persistent discount.*

## Data

| | |
|---|---|
| Series | Brent spot (`DCOILBRENTEU`), WTI spot (`DCOILWTICO`) |
| Source | FRED (Federal Reserve Bank of St. Louis) |
| Frequency | weekly (main analysis), monthly (descriptive) |
| Sample | 1987-11-10 to 2019-05-01, 1,643 weekly observations |

## Methodology

1. **Unit-root tests** (ADF, Phillips–Perron, KPSS): both prices are I(1).
2. **Johansen trace test** in a bivariate VECM, with lag order chosen by AIC (`vars::VARselect`) and the model estimated with `urca::ca.jo`:
   - **recursive (expanding) window:** start at week 100, extend by about one year at a time
   - **rolling window:** 260, 520 and 1,040 weeks, with steps of 10 and 26 weeks
3. **Kalman filter:** one VECM equation is rewritten as a regression with random-walk parameters,

   Δy₁,ₜ = γ₁ₜ · y₁,ₜ₋₁ + γ₂ₜ · y₂,ₜ₋₁ + εₜ,

   which is estimated with the `dlm` package. γ₁ is the adjustment coefficient and γ = γ₂/γ₁ the normalised cointegrating coefficient.

## Key results

![Rolling Johansen trace statistic](figures/johansen_rolling_520w_26w.png)
*Johansen trace statistic (H₀: r = 0) in a 520-week rolling window with a 26-week step. The horizontal line is the 5% critical value (25.32).*

- **1997–2007:** the variables are cointegrated, but the relation weakens over the period. The statistic first touches the critical value around 2005.
- **2008–2010:** the relation tightens again during the commodity boom and the financial crisis.
- **From 2011:** cointegration disappears. The statistic stays below the critical value for the rest of the sample. This coincides with the storage and pipeline bottlenecks at Cushing and the US shale boom.
- The Kalman-filter estimates show much higher parameter volatility from about 2005, with peaks in 2008 and early 2011. They also suggest that the relation did not fully recover in 2008–2010.
- The timing matches structural breaks reported in the literature (December 2010: Liu, Stevens & Vedenov 2018; Chen, Huang & Yi 2015; Büyükşahin et al. 2013).

**Conclusion:** the Brent–WTI relation underwent a structural change around 2010–2011. In the last decade of the sample, the evidence does not support a single, stable "great pool" of oil. Infrastructure and US production are the main drivers of the spread.

<details>
<summary>More figures</summary>

![Recursive Johansen](figures/johansen_recursive.png)
*Recursive (expanding-window) trace statistic.*

![Kalman gamma](figures/kalman_gamma.png)
*Time-varying cointegrating coefficient γ = γ₂/γ₁ (Kalman filter).*

</details>

## Repository structure

```
.
├── README.md
├── thesis/
│   └── Sosnowski_2019_Brent_WTI.pdf     # full text (Polish)
├── R/
│   ├── 00_data.R                        # download FRED data, weekly aggregation
│   ├── 01_descriptive_and_unit_roots.R  # descriptive stats, ADF/PP/KPSS
│   ├── 02_johansen_recursive_rolling.R  # recursive and rolling trace test
│   └── 03_kalman_filter_dlm.R           # time-varying parameters (dlm)
├── data/                                # created by 00_data.R
├── results/                             # CSV output of 02 and 03
└── figures/
```

## How to reproduce

No API key is needed: the data is downloaded directly from FRED as CSV.

```r
install.packages(c("xts", "zoo", "urca", "vars", "tseries", "dlm", "ggplot2"))

# Run from the repository root:
source("R/00_data.R")
source("R/01_descriptive_and_unit_roots.R")
source("R/02_johansen_recursive_rolling.R")
source("R/03_kalman_filter_dlm.R")
```

`03_kalman_filter_dlm.R` reconstructs the method from the description in chapter 4 of the thesis, with noise variances estimated by maximum likelihood. Its results may therefore differ from figures 15–17 in the thesis.

## Limitations

- The analysis uses price levels rather than log prices. Level prices may distort the trace test when prices jump.
- Gaussian Johansen procedure applied to fat-tailed data (the Jarque–Bera test rejects normality).
- The trace statistic grows with sample size. In the expanding-window variant, its level therefore partly reflects T and not only the strength of the relation.
- The Kalman-filter model is simplified: each equation is estimated separately, without short-run lags, and γ = γ₂/γ₁ becomes unstable when γ₁ is close to 0.

## Citation

```bibtex
@mastersthesis{sosnowski2019brentwti,
  author = {Sosnowski, Mateusz},
  title  = {Dywergencja cen ropy naftowej. Analiza różnicy cen pomiędzy Brent i WTI},
  school = {SGH Warsaw School of Economics},
  year   = {2019},
  type   = {Master's thesis}
}
```

## License

Code: MIT. Thesis text and figures: © Mateusz Sosnowski, all rights reserved.
