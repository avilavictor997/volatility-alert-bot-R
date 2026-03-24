# Automated Financial Risk & Volatility Monitor (R + Telegram API)

This project implements an automated monitoring system designed to analyze market volatility and estimate **Value at Risk (VaR)** for financial assets. By leveraging advanced econometric models, the system identifies structural risk shocks and pushes real-time alerts to stakeholders via the Telegram Bot API.

## 🚀 Key Features
* **Econometric Modeling**: Utilizes the **Component sGARCH (csGARCH)** model to decompose volatility into permanent (long-term) and transitory (short-term) components.
* **Risk Management**: Estimates **95% Value at Risk (VaR)** based on a Student-t distribution to account for financial market fat tails (leptokurtosis).
* **Real-time Data**: Integrates `tidyquant` for seamless historical and real-time data ingestion from global markets.
* **Automated Alerts**: Direct integration with Telegram API for instantaneous strategic reporting.

## 🛠 Tech Stack
* **Language**: R (version 4.0+)
* **Core Libraries**: `rugarch`, `tidyquant`, `dplyr`, `httr`
* **API**: Telegram Bot API

## 📊 Methodology
The system follows a quantitative workflow:
1.  **Data Acquisition**: Historical data is merged with daily real-time quotes.
2.  **Returns Analysis**: Logarithmic returns are calculated to ensure statistical robustness.
3.  **Model Fitting**: The csGARCH model is estimated using a hybrid solver to ensure convergence in high-volatility environments.
4.  **Diagnostic & Action**: Alerts are triggered when transitory volatility significantly deviates from the permanent structural trend, signaling potential market panic or entry opportunities.

## 🛡 Security Note
This repository does not contain API tokens or private credentials. To run this system locally, ensure you set your `TELEGRAM_TOKEN` and `TELEGRAM_CHAT_ID` as environment variables.
