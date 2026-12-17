-- SkyRoutes Profit Lab: Identifying Profitable Airline Routes
-- SQL dialect: SQLite
--
-- Before running:
--   1. Import AirlineRoutesData.csv as a table named Flights.
--   2. Import AirportLookup.csv as a table named AirportLookup.
--   3. Confirm that column names match the names used below.
--
-- Flights must contain:
--   FlightID, RouteCode, Origin, Destination, FlightDate,
--   FlightDurationMins, AircraftType, SeatsAvailable, SeatsSold,
--   Revenue, OperationalCost
--
-- AirportLookup must contain:
--   AirportCode, Country, Latitude, Longitude
-- The AirportLookup table is needed for domestic/international comparison.
-- Origin and Destination values must match AirportCode values exactly.
-- Use one consistent currency and document it in the dashboard/insights.
-- Store FlightDate in YYYY-MM-DD format for SQLite month extraction.
--
-- Run each SELECT separately in DB Browser for SQLite's Execute SQL tab.
-- Export the result grids as CSV if a separate copy of each result is needed.

/* -------------------------------------------------------------------------
   Optional data-quality checks
   Fix these issues before interpreting the analysis.
   ------------------------------------------------------------------------- */

-- Check row count, unique IDs, missing IDs, and invalid seat/duration values.
SELECT COUNT(*) AS FlightRows,
       COUNT(DISTINCT FlightID) AS UniqueFlightIDs,
       SUM(CASE WHEN FlightID IS NULL OR TRIM(FlightID) = ''
                THEN 1 ELSE 0 END) AS MissingFlightIDs,
       SUM(CASE WHEN CAST(NULLIF(TRIM(SeatsSold), '') AS REAL) >
                         CAST(NULLIF(TRIM(SeatsAvailable), '') AS REAL)
                THEN 1 ELSE 0 END) AS SoldMoreThanAvailable,
       SUM(CASE WHEN CAST(NULLIF(TRIM(FlightDurationMins), '') AS REAL) <= 0
                THEN 1 ELSE 0 END) AS InvalidDurations
FROM Flights;

-- List origin/destination airport codes that are absent from the lookup.
SELECT DISTINCT f.Origin AS UnmatchedAirportCode,
                'Origin' AS AppearsAs
FROM Flights AS f
LEFT JOIN AirportLookup AS a
       ON TRIM(f.Origin) = TRIM(a.AirportCode)
WHERE a.AirportCode IS NULL
UNION
SELECT DISTINCT f.Destination AS UnmatchedAirportCode,
                'Destination' AS AppearsAs
FROM Flights AS f
LEFT JOIN AirportLookup AS a
       ON TRIM(f.Destination) = TRIM(a.AirportCode)
WHERE a.AirportCode IS NULL
ORDER BY UnmatchedAirportCode, AppearsAs;

/* -------------------------------------------------------------------------
   Required SQL analysis
   ------------------------------------------------------------------------- */

-- 1. Ten most frequent routes, measured by number of flight rows.
SELECT RouteCode,
       COUNT(*) AS FlightCount
FROM Flights
WHERE RouteCode IS NOT NULL
  AND TRIM(RouteCode) <> ''
GROUP BY RouteCode
ORDER BY FlightCount DESC, RouteCode
LIMIT 10;

-- 2. Average revenue, operating cost, and profit per flight for each route.
-- Profit per flight = Revenue - OperationalCost.
SELECT RouteCode,
       ROUND(AVG(CAST(NULLIF(TRIM(Revenue), '') AS REAL)), 2)
           AS AvgRevenuePerFlight,
       ROUND(AVG(CAST(NULLIF(TRIM(OperationalCost), '') AS REAL)), 2)
           AS AvgCostPerFlight,
       ROUND(AVG(
           CAST(NULLIF(TRIM(Revenue), '') AS REAL) -
           CAST(NULLIF(TRIM(OperationalCost), '') AS REAL)
       ), 2) AS AvgProfitPerFlight
FROM Flights
WHERE RouteCode IS NOT NULL
  AND TRIM(RouteCode) <> ''
GROUP BY RouteCode
ORDER BY AvgProfitPerFlight DESC, RouteCode;

-- 3. Underperforming routes where average profit per flight is negative.
SELECT RouteCode,
       ROUND(AVG(
           CAST(NULLIF(TRIM(Revenue), '') AS REAL) -
           CAST(NULLIF(TRIM(OperationalCost), '') AS REAL)
       ), 2) AS AvgProfitPerFlight
FROM Flights
WHERE RouteCode IS NOT NULL
  AND TRIM(RouteCode) <> ''
GROUP BY RouteCode
HAVING AVG(
           CAST(NULLIF(TRIM(Revenue), '') AS REAL) -
           CAST(NULLIF(TRIM(OperationalCost), '') AS REAL)
       ) < 0
ORDER BY AvgProfitPerFlight, RouteCode;

-- 4. Seat occupancy by route.
-- This is weighted occupancy: total seats sold / total seats available.
SELECT RouteCode,
       ROUND(
           100.0 * SUM(CAST(NULLIF(TRIM(SeatsSold), '') AS REAL)) /
           NULLIF(SUM(CAST(NULLIF(TRIM(SeatsAvailable), '') AS REAL)), 0),
           2
       ) AS OccupancyPercent
FROM Flights
WHERE RouteCode IS NOT NULL
  AND TRIM(RouteCode) <> ''
GROUP BY RouteCode
ORDER BY OccupancyPercent DESC, RouteCode;

-- 5. Monthly total profit for each route.
-- FlightDate must use YYYY-MM-DD format for strftime to read it correctly.
SELECT strftime('%Y-%m', FlightDate) AS FlightMonth,
       RouteCode,
       ROUND(SUM(
           CAST(NULLIF(TRIM(Revenue), '') AS REAL) -
           CAST(NULLIF(TRIM(OperationalCost), '') AS REAL)
       ), 2) AS TotalProfit
FROM Flights
WHERE FlightDate IS NOT NULL
  AND TRIM(FlightDate) <> ''
  AND RouteCode IS NOT NULL
  AND TRIM(RouteCode) <> ''
GROUP BY strftime('%Y-%m', FlightDate), RouteCode
ORDER BY FlightMonth, RouteCode;

-- 6. Compare domestic and international flights.
-- Rows with missing airport matches are labeled Unknown so lookup problems
-- remain visible instead of being silently discarded.
WITH ClassifiedFlights AS (
    SELECT CASE
               WHEN origin.Country IS NULL OR TRIM(origin.Country) = ''
                 OR destination.Country IS NULL
                 OR TRIM(destination.Country) = ''
                   THEN 'Unknown'
               WHEN UPPER(TRIM(origin.Country)) =
                    UPPER(TRIM(destination.Country))
                   THEN 'Domestic'
               ELSE 'International'
           END AS RouteType,
           CAST(NULLIF(TRIM(f.Revenue), '') AS REAL) -
           CAST(NULLIF(TRIM(f.OperationalCost), '') AS REAL) AS Profit
    FROM Flights AS f
    LEFT JOIN AirportLookup AS origin
           ON TRIM(f.Origin) = TRIM(origin.AirportCode)
    LEFT JOIN AirportLookup AS destination
           ON TRIM(f.Destination) = TRIM(destination.AirportCode)
)
SELECT RouteType,
       COUNT(*) AS FlightCount,
       ROUND(AVG(Profit), 2) AS AvgProfitPerFlight,
       ROUND(SUM(Profit), 2) AS TotalProfit
FROM ClassifiedFlights
GROUP BY RouteType
ORDER BY RouteType;

-- 7. Rank routes by revenue per minute of flight duration.
-- Route rate = total route revenue / total route flight minutes. This avoids
-- giving very short flights the same weight as long flights.
WITH RouteRates AS (
    SELECT RouteCode,
           SUM(CAST(NULLIF(TRIM(Revenue), '') AS REAL)) /
           NULLIF(SUM(CAST(NULLIF(TRIM(FlightDurationMins), '') AS REAL)), 0)
               AS RevenuePerMinute
    FROM Flights
    WHERE RouteCode IS NOT NULL
      AND TRIM(RouteCode) <> ''
    GROUP BY RouteCode
)
SELECT RANK() OVER (ORDER BY RevenuePerMinute DESC) AS RouteRank,
       RouteCode,
       ROUND(RevenuePerMinute, 2) AS RevenuePerMinute
FROM RouteRates
WHERE RevenuePerMinute IS NOT NULL
ORDER BY RouteRank, RouteCode;

/* -------------------------------------------------------------------------
   Additional result for the dashboard's Top 10 most profitable routes
   Profitability here means total profit across all flights on each route.
   ------------------------------------------------------------------------- */
SELECT RouteCode,
       ROUND(SUM(
           CAST(NULLIF(TRIM(Revenue), '') AS REAL) -
           CAST(NULLIF(TRIM(OperationalCost), '') AS REAL)
       ), 2) AS TotalProfit
FROM Flights
WHERE RouteCode IS NOT NULL
  AND TRIM(RouteCode) <> ''
GROUP BY RouteCode
ORDER BY TotalProfit DESC, RouteCode
LIMIT 10;
