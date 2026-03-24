# ==============================================================================
# PROJECT: Automated Financial Risk & Volatility Monitor
# AUTHOR: Víctor Hugo Ávila Ramírez
# DESCRIPTION: Real-time monitoring system for financial assets using csGARCH 
#              models, Value at Risk (VaR) estimation, and Telegram API integration.
# ==============================================================================

# 1. LOAD LIBRARIES
# ------------------------------------------------------------------------------
library(tidyquant) # Financial data sourcing
library(rugarch)   # Advanced GARCH modeling
library(dplyr)     # Data manipulation
library(httr)      # API connectivity

# 2. GLOBAL CONFIGURATION (CREDENTIALS)
# ------------------------------------------------------------------------------
# SECURITY NOTE: Never hardcode your real tokens on public GitHub repositories.
# Use environment variables or a separate config file.
TELEGRAM_TOKEN   <- "YOUR_TELEGRAM_BOT_TOKEN"
TELEGRAM_CHAT_ID <- "YOUR_TELEGRAM_CHAT_ID"

# 3. CORE FUNCTIONS
# ------------------------------------------------------------------------------

#' Send automated alerts via Telegram Bot API
#' @param message String containing the risk report
send_telegram_alert <- function(message) {
  url <- paste0("https://api.telegram.org/bot", TELEGRAM_TOKEN, "/sendMessage")
  response <- POST(url, body = list(chat_id = TELEGRAM_CHAT_ID, text = message), encode = "json")
  return(status_code(response))
}

#' Monitor asset risk using Component GARCH (csGARCH) and 95% VaR
#' @param ticker Financial asset symbol (e.g., "YPF", "BTC-USD")
#' @param alert_threshold Volatility level to trigger a notification
monitor_asset_risk <- function(ticker, alert_threshold = 0.06) {
  
  message(paste("--- Analyzing Market Volatility for:", ticker, "---"))
  
  # A. Data Ingestion (Historical + Real-time Quote)
  hist_data <- tq_get(ticker, from = "2023-01-01", to = Sys.Date())
  current_quote <- quantmod::getQuote(ticker)
  
  # Robust date handling for real-time injection
  final_date <- if(length(current_quote$Trade.Time) > 0) as.Date(current_quote$Trade.Time) else Sys.Date()
  
  latest_row <- data.frame(
    symbol = ticker,
    date = final_date,
    adjusted = as.numeric(current_quote$Last)
  )
  
  full_dataset <- hist_data %>% 
    select(symbol, date, adjusted) %>% 
    rbind(latest_row) %>% 
    distinct(date, .keep_all = TRUE)
  
  # B. Returns Calculation (Logarithmic)
  returns_series <- full_dataset %>%
    tq_transmute(select = adjusted, mutate_fun = periodReturn, 
                 period = "daily", type = "log", col_rename = "ret") %>%
    na.omit()
  
  # C. Econometric Modeling: csGARCH
  # This model decomposes volatility into permanent (long-term) and transitory components.
  model_spec <- ugarchspec(
    variance.model = list(model = "csGARCH"), 
    distribution.model = "std" # Student-t to capture fat tails (leptokurtosis)
  )
  
  model_fit <- ugarchfit(spec = model_spec, data = returns_series$ret, solver = "hybrid")
  
  # D. Risk Indicators Extraction
  short_term_vol <- tail(sigma(model_fit), 1)[[1]]       # Gray Line: Current Risk
  permanent_vol  <- tail(sqrt(model_fit@fit$q), 1)[[1]]  # Blue Line: Structural Risk
  
  # E. Value at Risk (VaR) 95% Estimation
  # Calculating the maximum probable loss for the next trading session.
  t_dist_quantile <- qdist("std", p = 0.05, 
                           mu = coef(model_fit)["mu"], 
                           shape = coef(model_fit)["shape"])
  var_95 <- short_term_vol * t_dist_quantile
  
  # F. Alert Logic & Reporting
  report_date <- max(full_dataset$date)
  
  if (short_term_vol > alert_threshold) {
    alert_msg <- paste0(
      "🚨 STRATEGIC RISK REPORT: ", ticker, " (", report_date, ")\n",
      "----------------------------------\n",
      "VOLATILITY STRUCTURE:\n",
      "• Short-term (Transitory): ", round(short_term_vol, 4), "\n",
      "• Structural (Permanent): ", round(permanent_vol, 4), "\n",
      "----------------------------------\n",
      "CAPITAL MANAGEMENT:\n",
      "• VaR 95% (Next Session): ", round(var_95 * 100, 2), "%\n",
      "----------------------------------\n",
      "DIAGNOSIS: ", 
      if(short_term_vol > permanent_vol * 2) "Transitory panic detected." else "Risk within trend parameters.",
      "\nACTION: Monitor for entry points if structural fundamentals remain stable."
    )
    
    send_telegram_alert(alert_msg)
    return(paste("Alert successfully dispatched for", ticker))
    
  } else {
    return(paste(ticker, "Status: Normal. Current Vol:", round(short_term_vol, 4)))
  }
}

# 4. EXECUTION EXAMPLE
# ------------------------------------------------------------------------------
# monitor_asset_risk("YPF", 0.06)