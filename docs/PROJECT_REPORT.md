# Algorithmic Pairs Trading — Project Report

> **Course / Topic:** Signals and Systems — Algorithmic Pairs Trading  
> **Language:** MATLAB  
> **Dataset:** Daily closing prices for 12 US stocks (2022–2025, 1,003 trading days)

---

## 1. Overview

Pairs trading is a **market-neutral** trading strategy based on the idea of **mean reversion**. Instead of predicting whether the stock market will go up or down, we pick two companies whose stock prices usually move together (for example, `JPM` and `WFC`, or `KO` and `PEP`).

Think of them as two runners connected by a rubber band:
- Most of the time, the gap (**spread**) between them stays near an average level.
- When one stock suddenly shoots up or drops relative to the other, the rubber band stretches.
- We **short** the temporarily overpriced stock and **buy** the temporarily underpriced stock, betting that the gap will snap back toward its average.

---

## 2. The Math Behind It

### 2.1 Log-Price Transformation

Raw stock prices can vary widely in scale (for example, `JPM` vs. `WFC`). Taking the natural logarithm makes price changes behave like percentage returns and keeps the relationship easier to model linearly:

$$y_t = \ln(P_{1,t}), \qquad x_t = \ln(P_{2,t})$$

### 2.2 Hedge Ratio ($\beta$) and Spread ($s_t$)

To combine the two stocks into a single signal that hovers around a stable level, we fit a linear hedge ratio $\beta$ using Ordinary Least Squares (without an intercept):

$$\beta = \arg\min_{\beta} \| \mathbf{y} - \beta \mathbf{x} \|_2^2 = \frac{\mathbf{x}^\top \mathbf{y}}{\mathbf{x}^\top \mathbf{x}}$$

In MATLAB, this is written in one line using backslash regression: `beta = stock2m \ stock1m;`.

The **spread** (residual signal) is then:

$$s_t = \ln(P_{1,t}) - \beta \ln(P_{2,t})$$

### 2.3 Stationarity Check (ADF Test)

A pair is only safe to mean-revert if the spread does **not** wander away forever. We test this using the **Augmented Dickey-Fuller (ADF) test** (`adftest(spread, 'Model', 'AR')`):

- **Null hypothesis ($H_0$):** The spread has a unit root (non-stationary / random walk).
- **Alternative hypothesis ($H_1$):** The spread is stationary (mean-reverting).
- MATLAB returns `h = 1` if $H_0$ is rejected at the default 5% significance level (good to trade), and `h = 0` otherwise.

### 2.4 Z-Score Normalization

To turn the raw spread into a scale-free buy/sell trigger, we measure how many standard deviations today's spread sits away from its recent average:

$$Z_t = \frac{s_t - \mu}{\sigma}$$

where $\mu$ is the mean and $\sigma$ is the sample standard deviation of the spread over the modeling window.

### 2.5 LTI Low-Pass Filter Prototype (`experiments/test.m`)

As a Signals & Systems extension, `test.m` treats the raw spread $e[n]$ as a noisy discrete-time signal and passes it through a causal **1st-order IIR low-pass filter** (exponential moving average):

- **Difference equation:**

$$s[n] = \alpha \, s[n - 1] + (1 - \alpha) \, e[n]$$

- **Z-transform transfer function:**

$$H(z) = \frac{S(z)}{E(z)} = \frac{1 - \alpha}{1 - \alpha z^{-1}}$$

- With $\alpha = 0.9$, the single pole lies at $z = 0.9$ (strictly inside the unit circle), so the filter is **BIBO stable**. Larger $\alpha$ gives heavier smoothing to suppress high-frequency market noise.

---

## 3. Implementation

### 3.1 Evolution of the Scripts

| File | Approach | Default Pair | Key Feature |
| :--- | :--- | :---: | :--- |
| `src/PT_Model.m` | Static split (`1:900` train, `901:1003` test) | `JPM` / `WFC` | Fixed $\beta$, $\mu$, $\sigma$; prints/stores ADF checks on both stocks and spread; 4 diagnostic plots |
| `experiments/trial.m` | Rolling window (`30` days) | `DUK` / `SO` | Re-estimates $\beta$, $\mu$, $\sigma$ every day; logs ADF result `h`, but keeps trading regardless |
| `src/final_code.m` | Rolling window (`30` days) + ADF gate | `JPM` / `WFC` | Main model: adds a **5-day hysteresis buffer** so trading pauses and exits if the spread fails ADF for >5 straight days |
| `experiments/test.m` | Full-sample spread + LTI filter | `BAC` / `GS` | Demonstrates EMA noise smoothing using `filter(1 - alpha, [1, -alpha], spread)` |
| `app/app1.mlapp` | App Designer GUI | — | Visual mockup with stock dropdowns, button, and 2 axes (callbacks not wired yet) |

### 3.2 Trading Rules & Position Sizing

Both `PT_Model.m` and `final_code.m` start with an initial budget of **`$1,000,000`**, `entry_threshold = 1.0`, and `exit_threshold = 0`:

1. **Enter Short Spread (`pos = -1`)** when flat (`pos == 0`) and $Z_t > 1.0$:
   - Short Stock 1, go long Stock 2.
2. **Enter Long Spread (`pos = 1`)** when flat (`pos == 0`) and $Z_t < -1.0$:
   - Go long Stock 1, short Stock 2.
3. **Capital allocation** using the hedge ratio $\beta$:

$$\text{amount}_1 = \frac{\beta}{1 + \beta} \cdot \text{cash}, \qquad \text{amount}_2 = \text{cash} - \text{amount}_1$$

$$\text{shares}_1 = \pm\frac{\text{amount}_1}{P_1}, \qquad \text{shares}_2 = \mp\frac{\text{amount}_2}{P_2}$$

4. **Exit Position (`pos = 0`)** when the spread crosses back to the mean:
   - Exit long spread if $Z_t \le 0$.
   - Exit short spread if $Z_t \ge 0$.
5. **ADF Risk Gate (`src/final_code.m` only):**
   - Count consecutive days where `h == 0` in `h_count` (reset to `0` whenever `h == 1`).
   - If `h_count > 5`, close any open position immediately and stay in cash until stationarity returns.

### 3.3 Simplifying Assumptions & Known Limitations

- **No transaction costs, slippage, or borrow fees** are deducted.
- **No hard stop-loss** on extreme divergence (unlike the proposal's planned $|Z| > 3.5$ stop-loss).
- **Short-sale cash accounting** credits short proceeds directly into `cash` without modeling margin requirements.
- **Minor script quirks** (worth cleaning up in a future pass):
  - `company_index` uses square brackets `[...]` instead of cell braces `{...}` in `final_code.m`, `PT_Model.m`, and `trial.m` (fixed in `test.m`).
  - The horizontal `$1,000,000` reference line in `final_code.m` and `trial.m` uses x-range `[0, 1000]`, whereas the rolling backtest has `973` days (`1003 - 30`).
  - In `PT_Model.m`, Figure 2 overlays `z_score` (days `1:900`) and `z_scoreT` (days `901:1003`) both starting at `x = 1`, and Figure 3's title mentions "testing" even though it plots training prices (`stock1t`, `stock2t`).

---

## 4. Results

> **Status:** Pending MATLAB execution outputs. Replace the placeholders below after running the scripts in MATLAB (and save exported charts into `results/`).

### 4.1 Summary Table

| Script | Pair | Window / Split | Initial Capital | Final Portfolio Value | Total PnL | Return (%) | Stationary Days (`h = 1`) |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| `src/PT_Model.m` | `JPM` / `WFC` | 900 train / 103 test | `$1,000,000` | `[TBD]` | `[TBD]` | `[TBD]` | `[TBD — h3, pValue3]` |
| `src/final_code.m` | `JPM` / `WFC` | 30-day rolling + ADF | `$1,000,000` | `[TBD]` | `[TBD]` | `[TBD]` | `[TBD / 973]` |
| `experiments/trial.m` | `DUK` / `SO` | 30-day rolling (no gate) | `$1,000,000` | `[TBD]` | `[TBD]` | `[TBD]` | `[TBD / 973]` |

### 4.2 Baseline Diagnostics (`src/PT_Model.m`)

- **Individual stock ADF tests (`stock1t`, `stock2t`):** `h1 = [TBD] (p = [TBD])`, `h2 = [TBD] (p = [TBD])`
- **Fitted hedge ratio ($\beta$):** `[TBD]`
- **Spread ADF test (`spread`):** `h3 = [TBD] (p = [TBD])`

### 4.3 Plots to Attach (`results/`)

- **Rolling ADF-gated equity curve (`src/final_code.m`):** `![Final Code Portfolio](../results/final_code_portfolio.png)` *(to be added)*
- **Static baseline plots (`src/PT_Model.m`):** spread, z-score, stock prices, portfolio value *(to be added)*
- **LTI filtered vs. raw spread (`experiments/test.m`, `BAC` / `GS`, $\alpha = 0.9$):** *(to be added)*

---

## 5. Planned vs. Implemented Scope

Compared to the original 2-page proposal (`docs/pairs_trading.pdf`):

| Proposal Item | Current Status |
| :--- | :--- |
| Universe selection (12 correlated US stocks) | Implemented (`data/stock_prices.xlsx`) |
| Low-pass filtering to remove noise | Prototyped (`experiments/test.m`, EMA with $\alpha = 0.9$) |
| Cointegration / stationarity testing (ADF) | Implemented (`adftest` in `PT_Model.m`, `trial.m`, `final_code.m`) |
| Z-score normalization & threshold trading | Implemented (`\|Z\| > 1.0` entry, `Z = 0` exit) |
| Dynamic hedge ratio (Kalman filter) | Approximated with 30-day rolling OLS (Kalman filter not yet implemented) |
| Hurst exponent ($H < 0.5$) | Planned / not yet implemented |
| Transaction costs, slippage & stop-loss (`\|Z\| > 3.5`) | Planned / not yet implemented |
| Risk-adjusted metrics (Sharpe ratio, max drawdown) | Planned / not yet implemented |
| Interactive App Designer GUI | Layout created (`app/app1.mlapp`), callbacks not yet wired |
