-- ============================================================
-- IDX Exchange — Data Analyst Internship
-- Week 7: Final Open-Ended Challenge
-- Tables: rets_property, rets_openhouse, california_sold
-- Author: Emily Cheng
-- ============================================================

-- Summary: Which major cities are competitive, balanced, or best for buyers?
-- Of 38 major cities, 9 are competitive, 17 are balanced, and 12 are buyer opportunities.
-- - Competitive: Oakland leads, with homes selling for 114.3% of asking on average. Eight of the nine
--   are in the Bay Area, and the other is Santa Cruz.
-- - Balanced: Los Angeles (100.0%) and San Diego (99.5%), the two cities with the most sales, both sell
--   very close to asking.
-- - Buyer opportunity: these are either luxury areas, such as Malibu (94.3%), or desert and mountain
--   areas, such as Palm Desert (96.6%) and Lake Arrowhead (96.9%). The second group is far more
--   affordable, with average sold prices from about $253,000 to $756,000.
-- Sales run from March to September 2026, so this is a six-month snapshot, not a full year.

-- How I defined each market label:
-- I used the sale-to-list ratio (final sale price as a percent of asking price),
-- because it shows directly whether buyers or sellers have more leverage.
-- - Competitive Market: 101% or higher. On average, homes sell above asking.
-- - Buyer Opportunity: 98% or lower. On average, buyers pay less than asking.
-- - Balanced Market: between 98% and 101%. Homes sell close to asking.
-- - Data filters: active prices under $50,000 are left out because some look like monthly rents, and
--   sales below half or above double the list price are left out of the ratio because they are likely
--   typos.

-- A "major city" has 5+ active listings and 100+ sales, so one unusual home
-- cannot decide its label.

-- Q1: Final investor summary table
-- Saved as exports/week7_investor_summary.csv
WITH openhouse_listings AS (
    SELECT DISTINCT L_DisplayId
    FROM rets_openhouse
),
active AS (
    SELECT p.L_City AS city,
           COUNT(*) AS active_listings,
           AVG(p.L_SystemPrice) AS avg_active_price,
           COUNT(o.L_DisplayId) AS listings_with_open_house
    FROM rets_property p
    LEFT JOIN openhouse_listings o ON p.L_DisplayId = o.L_DisplayId
    WHERE p.L_SystemPrice >= 50000
      AND p.L_City IS NOT NULL
      AND p.L_City <> 'Other'
    GROUP BY p.L_City
    HAVING COUNT(*) >= 5
),
sold AS (
    SELECT City AS city,
           COUNT(*) AS homes_sold,
           AVG(ClosePrice) AS avg_sold_price,
           AVG(CASE WHEN ListPrice > 0
                     AND ClosePrice / ListPrice BETWEEN 0.5 AND 2
                    THEN ClosePrice / ListPrice END) * 100 AS sale_to_list_pct
    FROM california_sold
    WHERE ClosePrice IS NOT NULL
    GROUP BY City
    HAVING COUNT(*) >= 100
)
SELECT RANK() OVER (ORDER BY s.sale_to_list_pct DESC) AS competitive_rank,
       a.city,
       a.active_listings,
       ROUND(a.avg_active_price, 0) AS avg_active_price,
       s.homes_sold,
       ROUND(s.avg_sold_price, 0) AS avg_sold_price,
       ROUND(s.sale_to_list_pct, 1) AS sale_to_list_pct,
       a.listings_with_open_house,
       CASE WHEN s.sale_to_list_pct >= 101 THEN 'Competitive Market'
            WHEN s.sale_to_list_pct <= 98 THEN 'Buyer Opportunity'
            ELSE 'Balanced Market' END AS market_label
FROM active a
INNER JOIN sold s ON a.city = s.city
ORDER BY competitive_rank;

-- Finding: The sale-to-list ratio ranges from 114.3% in Oakland to 94.3% in Malibu. Active prices are
-- averages of only 5 to 96 listings per city, so the sold prices and ratios (108 to 4,620 sales each)
-- are more reliable. Only 6 active listings in these cities have an open house, so I included that
-- column for context and did not use it in the labels.
