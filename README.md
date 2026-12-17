# SkyRoutes Profit Lab: Identifying Profitable Airline Routes

## Project overview

This project studies airline routes using SQL and an Excel dashboard. It looks at revenue, operating costs, profit, seat occupancy, and monthly results.

## Data

The project uses 10,000 sample flights from 2025. The flight records and financial amounts are synthetic, created for this project. All money amounts are in Indian rupees (INR).

## Project files

- `AirlineRoutesData.csv` — sample flight records.
- `AirportLookup.csv` — airport countries and map coordinates.
- `SkyRoutesAnalysis.sql` — SQL queries for the analysis.
- `RouteProfitDashboard.xlsx` — Excel dashboard and supporting sheets.
- `RouteInsights.txt` — short summary of the findings.

## What the analysis covers

The SQL queries examine the most frequent routes, average revenue and profit per route, routes with losses, seat occupancy, monthly profit, domestic and international flights, and revenue per flight minute.

The Excel dashboard includes charts for profitable routes, route locations, monthly profit, seat occupancy, and revenue compared with operating costs. Use the dropdowns to filter by aircraft type, month, or route.

## How to use the files

1. Import `AirlineRoutesData.csv` into DB Browser for SQLite as a table named `Flights`.
2. Import `AirportLookup.csv` as a table named `AirportLookup`.
3. Open `SkyRoutesAnalysis.sql` and run its queries one at a time.
4. Open `RouteProfitDashboard.xlsx` in Excel and select the **Dashboard** sheet.

## Sample findings

- Total profit across the sample was about INR 256.33 million.
- DEL-DXB was the most profitable route, at about INR 297.59 million.
- Five routes had an overall loss; BLR-MAA had the largest loss.
- Average seat occupancy was about 81%.
- March had the highest monthly profit, and June was the only month with an overall loss.

## Data note

These results describe synthetic sample data, not the real performance of an airline. The route chart connects airport coordinates with straight lines. Airport coordinate sources are listed in the **Airport Lookup** sheet.
