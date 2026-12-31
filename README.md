# Can rain contracts hedge Chicago taxi revenue?

Chicago taxis collected **4.44% less fare revenue per active cab on wet Fridays** than on dry Fridays in 2024 and 2025. Could a contract that pays when it rains offset that gap?

In a 2026 backtest, buying 10 Kalshi YES contracts every eligible Friday reduced revenue variance by **3.10%**. The trade cost **$35.40 net** across 19 Fridays and raised the lowest day's revenue by just **$0.10**. The small reduction in volatility offered little protection on the worst day.

## Why Fridays?

I joined daily Chicago taxi fares and active cab counts with precipitation recorded at O'Hare. Friday had the largest percentage decline in revenue per active cab across the seven days of the week in 2024 and 2025.

| Period | Dry Fridays | Wet Fridays | Dry revenue per cab | Wet revenue per cab | Change |
|---|---:|---:|---:|---:|---:|
| 2024 and 2025 | 66 | 38 | $188.22 | $179.87 | -4.44% |
| January through November 2026 | 33 | 15 | $198.08 | $191.45 | -3.35% |

I ranked each weekday separately with `NTILE(10)` to see whether precipitation was more common on low-revenue days. In 2024 and 2025, **6 of the 11 lowest-revenue Fridays** were wet, compared with 38 of 104 Fridays overall.

The table divides total fares by total active cab-days in each group. A wet day means the station recorded measurable precipitation, which can include snow. These comparisons show an association and do not isolate the effect of weather.

## Backtest results

Only 19 of the 48 Fridays in the 2026 comparison had a matching market and a pre-Friday price. All three rows below use the same 19 dates, July 24 through November 27. Dollar figures represent one hypothetical cab.

| Strategy | Fridays hedged | Mean revenue | Standard deviation | Lowest revenue | Total hedge P&L | Variance reduction |
|---|---:|---:|---:|---:|---:|---:|
| No hedge | 0 | $200.29 | $18.68 | $155.23 | $0.00 | 0.00% |
| 10 YES contracts every eligible Friday | 19 | $198.42 | $18.39 | $155.33 | -$35.40 | 3.10% |
| 10 YES contracts on summer Fridays | 6 | $199.32 | $18.82 | $155.23 | -$18.30 | -1.51% |

June, July and August had the highest average monthly precipitation in 2024 and 2025. Only July and August had eligible summer Fridays in the market data. The seasonal strategy left the other 13 Fridays unhedged and slightly increased variance.

## How the hedge works

1. For each eligible Friday, calculate citywide fares divided by active cabs. Each Friday has equal weight in the backtest. This measures average gross fare revenue across active cabs. Individual drivers' hours, tips and expenses are outside the analysis.
2. Use the last recorded trade before midnight Chicago time at the start of Friday as the estimated purchase price. The decision to buy uses the calendar alone, before observing Friday's precipitation.
3. Settle each YES contract at $1 for a YES result and $0 for NO. Use Kalshi's recorded result because the weather station and the market can disagree.
4. Compare 0, 1, 5, 10, 15, 20, 25, 30, 40 and 50 contracts per cab under both schedules.

```text
Hedge P&L         = contracts × (settlement value − YES price)
Hedged revenue    = daily fare revenue per cab + hedge P&L
Variance reduction = 100 × (1 − hedged variance / unhedged variance)
```

Ten contracts produced the largest variance reduction among the sizes tested on every eligible Friday. The same 19 observations were used to compare sizes, so the result is exploratory. The simulation excludes fees and slippage and assumes the recorded price was available for the full order.

## Data and SQL

| File | Contents |
|---|---|
| [Analysis.sql](Analysis.sql) | MySQL schema, CSV imports, weekday comparisons, downside analysis and both backtests |
| [taxi_daily.csv](data/taxi_daily.csv) | Chicago taxi trips, active cabs, fares and tips aggregated by date |
| [Chicago_rain.csv](data/Chicago_rain.csv) | NOAA daily precipitation in inches at Chicago O'Hare, station `USW00094846` |
| [Chicago_Kalshi_Rain_Daily.csv](data/Chicago_Kalshi_Rain_Daily.csv) | 163 Chicago rain markets with trade timestamps, prices and settlement results |

The analysis ends November 30, 2026. The taxi CSV includes a partial December 1 record with no matching weather observation. The foreign key excludes that row during import.

## Reproduce the analysis

Use MySQL 8.0.21 or later with a fresh `taxi_hedge` database, permission to create tables and databases, and server-side `local_infile` enabled on a trusted local server. Run this from the repository root in macOS or Linux, replacing `YOUR_USER` with your MySQL username.

```bash
sed 's/^--\([^[:space:]]\)/-- \1/' Analysis.sql | \
  mysql --local-infile=0 --load-data-local-dir="$PWD/data" -u YOUR_USER -p
```

The command adds the space MySQL requires after two comment markers while leaving the source file unchanged. The client restricts local imports to the project's data directory. After the initial import, rerun the analysis queries separately to avoid recreating the tables.

The final two result sets should each contain 10 contract sizes. Check that both zero-contract rows show 19 Fridays, $200.29 mean revenue and $18.68 standard deviation.

## Next test

Fix the purchase rule and contract size before collecting more Fridays. On the new dates, compare the hedge against the same unhedged Fridays after trading costs and measure how much it improves revenue on the lowest-earning days.
