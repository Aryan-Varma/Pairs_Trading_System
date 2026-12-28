# Algorithmic Pairs Trading (Signals & Systems Project)

A MATLAB implementation of a statistical **pairs trading** strategy built around concepts from Signals and Systems and econometrics. It models the log-price spread between two correlated stocks, tests whether that spread is stationary (mean-reverting) using the Augmented Dickey-Fuller (ADF) test, and backtests mean-reversion trades using z-score thresholds. It also includes a standalone 1st-order LTI low-pass filter (EMA) prototype for smoothing raw spreads and an early MATLAB App Designer UI layout.

---

## Repository Structure

```text
.
├── src/
│   ├── final_code.m        # Main strategy: 30-day rolling OLS + ADF-gated backtest (default: JPM/WFC)
│   └── PT_Model.m          # Baseline strategy: static 900/103 train-test split (default: JPM/WFC)
├── experiments/
│   ├── trial.m             # Intermediate rolling-window script without ADF gating (default: DUK/SO)
│   └── test.m              # 1st-order LTI low-pass filter (EMA) spread smoothing demo (default: BAC/GS)
├── app/
│   └── app1.mlapp          # MATLAB App Designer UI prototype ("Pairs Trader")
├── data/
│   └── stock_prices.xlsx   # Daily closing prices for 12 US stocks (2022–2025, 1,003 trading days)
├── docs/
│   ├── pairs_trading.pdf   # Original 2-page project overview and execution plan
│   └── PROJECT_REPORT.md   # Simple report covering math, implementation, and results
├── results/                # Output folder for saved plots and backtest results
├── .gitignore
└── README.md
```

---

## How the Buying & Selling Math Works

The strategy bets that the gap (**spread**) between two correlated stocks will snap back to its recent average. Over each 30-day rolling window:

1. **Take log prices** so price moves behave like percentage changes:
   $$y_t = \ln(P_{1,t}), \qquad x_t = \ln(P_{2,t})$$

2. **Fit the hedge ratio ($\beta$) and spread ($s_t$)** with OLS regression (`beta = stock2m \ stock1m`):
   $$s_t = \ln(P_{1,t}) - \beta \ln(P_{2,t})$$

3. **Check stationarity (ADF test):** Run `adftest(spread, 'Model', 'AR')`. Trading is allowed when the spread is stationary (`h = 1`), or within a **5-day grace buffer** (`h_count <= 5`). If it stays non-stationary for more than 5 consecutive days (`h_count > 5`), any open position is closed to cash.

4. **Compute the z-score** to see how stretched today's spread is from its 30-day mean ($\mu$) and standard deviation ($\sigma$):
   $$Z_t = \frac{s_t - \mu}{\sigma}$$

5. **Buy / Sell rules** (`entry_threshold = 1.0`, `exit_threshold = 0`):
   - **If flat (`pos == 0`) and $Z_t > 1.0$ (Stock 1 is relatively expensive):** Enter short spread (`pos = -1`) — **short Stock 1** and **buy Stock 2**.
   - **If flat (`pos == 0`) and $Z_t < -1.0$ (Stock 1 is relatively cheap):** Enter long spread (`pos = 1`) — **buy Stock 1** and **short Stock 2**.
   - **Position sizing:** Split available `cash` using $\beta$:
     $$\text{amount}_1 = \frac{\beta}{1 + \beta} \cdot \text{cash}, \qquad \text{amount}_2 = \text{cash} - \text{amount}_1$$
     $$\text{shares}_1 = \pm\frac{\text{amount}_1}{P_1}, \qquad \text{shares}_2 = \mp\frac{\text{amount}_2}{P_2}$$
     and update cash after placing both legs: `cash = cash - shares1 * P1 - shares2 * P2`.
   - **Exit (`pos = 0`):** Close both positions when the spread crosses back to the mean ($Z_t \le 0$ for a long spread, or $Z_t \ge 0$ for a short spread):
     `cash = cash + shares1 * P1 + shares2 * P2`.

---

## Dataset (`data/stock_prices.xlsx`)

Daily closing prices pulled via `GOOGLEFINANCE` covering **2022-01-01 to 2025-12-31** (**1,003 trading days**, 0 missing values):

| Column | Ticker | Sector | Column | Ticker | Sector |
| :---: | :---: | :--- | :---: | :---: | :--- |
| `1` | `JPM` | Financials | `7` | `XOM` | Energy |
| `2` | `WFC` | Financials | `8` | `CVX` | Energy |
| `3` | `BAC` | Financials | `9` | `KO` | Consumer Staples |
| `4` | `GS` | Financials | `10` | `PEP` | Consumer Staples |
| `5` | `AAPL` | Technology | `11` | `DUK` | Utilities |
| `6` | `MSFT` | Technology | `12` | `SO` | Utilities |

---

## Requirements

- **MATLAB** (tested/developed with MATLAB R2025b)
- **Econometrics Toolbox** (required for `adftest`)
- **Signal Processing Toolbox** is **not** required (`filter` is built into core MATLAB)

---

## How to Run

1. Open **MATLAB** and navigate to the repository root (or open any `.m` file directly and click **Run**).
   Each script automatically resolves `../data/stock_prices.xlsx` relative to its own location using `mfilename('fullpath')`.
2. Run the script you want from the MATLAB Command Window:

```matlab
% Main strategy: rolling 30-day OLS + ADF stationarity gating (JPM vs. WFC)
run('src/final_code.m')

% Baseline strategy: static train/test split (days 1-900 train, 901-1003 test)
run('src/PT_Model.m')

% Intermediate experiment: rolling window without ADF gating (DUK vs. SO)
run('experiments/trial.m')

% Signals & Systems experiment: LTI low-pass filter on spread (BAC vs. GS)
run('experiments/test.m')
```

3. To test a **different stock pair**, change `num1` and `num2` at the top of any script using the column numbers from the table above. For example, for **Coca-Cola (`KO`) vs. PepsiCo (`PEP`)**:

```matlab
num1 = 9;   % KO
num2 = 10;  % PEP
```

4. To inspect the GUI prototype in App Designer:

```matlab
appdesigner('app/app1.mlapp')
```

> **Note:** `app1.mlapp` is currently a visual layout prototype (dropdowns, button, and axes) without callback logic connected yet.

---

## Key Parameters

| Parameter | `src/PT_Model.m` | `src/final_code.m` | `experiments/trial.m` | `experiments/test.m` |
| :--- | :---: | :---: | :---: | :---: |
| Default pair | `JPM` / `WFC` (`1, 2`) | `JPM` / `WFC` (`1, 2`) | `DUK` / `SO` (`11, 12`) | `BAC` / `GS` (`3, 4`) |
| Window / split | 900 train / 103 test | 30-day rolling | 30-day rolling | Full sample |
| ADF gating | Diagnostic only | Yes (5-day buffer) | Logged only | No |
| Entry threshold | `\|Z\| > 1.0` | `\|Z\| > 1.0` | `\|Z\| > 1.0` | N/A |
| Exit threshold | `Z = 0` | `Z = 0` | `Z = 0` | N/A |
| Initial budget | `$1,000,000` | `$1,000,000` | `$1,000,000` | N/A |
| Filter pole (`alpha`) | — | — | — | `0.9` |

---

## Test Run (`src/final_code.m`)

Comparison of two backtest runs (30-day rolling window, ADF gating with 5-day buffer, 973 trading days evaluated):

![Daily PnL for final_code.m (JPM/WFC vs. BAC/GS)](results/final_code_portfolio.png)

| Stock Pair | Line Color | Initial Budget | Final Portfolio Value | Total PnL | Stationary Days (`h = 1`) |
| :--- | :---: | :---: | :---: | :---: | :---: |
| `JPM` / `WFC` (`1, 2`) | Yellow | `$1,000,000.00` | `$993,123.48` | `-$6,876.52` (`-0.69%`) | `335 / 973` |
| `BAC` / `GS` (`3, 4`) | Blue | `$1,000,000.00` | `$1,217,267.35` | `+$217,267.35` (`+21.73%`) | `271 / 973` |

*(Purple line: `$1,000,000` starting budget reference.)*

---

## Documentation

See [`docs/PROJECT_REPORT.md`](docs/PROJECT_REPORT.md) for a plain-language explanation of the math, implementation details, results section (ready to populate with your MATLAB outputs), and planned future improvements.
"# Pairs_Trading_System" 
