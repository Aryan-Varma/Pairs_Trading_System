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

## Documentation

See [`docs/PROJECT_REPORT.md`](docs/PROJECT_REPORT.md) for a plain-language explanation of the math, implementation details, results section (ready to populate with your MATLAB outputs), and planned future improvements.
"# Pairs_Trading_System" 
