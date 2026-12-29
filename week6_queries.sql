-- ============================================================
-- IDX Exchange — Data Analyst Internship
-- Week 6: Window Functions & Advanced Analytics
-- Tables: rets_property, california_sold
-- Author: Emily Cheng
-- ============================================================

-- Summary: Which cities are most competitive, and which are best for buyers? (Open-Ended Challenge)
-- Competitive: Berkeley, Palo Alto, San Leandro, and Redwood City. Homes there usually sell above the
-- asking price, often within about three weeks. All 10 of the most competitive cities are in the Bay
-- Area.
-- Best for buyers: Palm Desert, Lake Arrowhead, and Big Bear Lake. Homes there sell for about 3% below
-- asking and take 10 weeks or more, so buyers have more time and room to negotiate. Malibu ranks first
-- on these measures, but its average sold price is $5.7 million.
-- How I measured it: I ranked 163 cities with 100+ sales on sale price compared with asking price, how
-- many homes sold above asking, and how long they took to sell. The sales run from March to September
-- 2026, so the results may look different in winter.

-- ============================================================
-- Concept: Window Functions
-- ============================================================

-- Rank cities by average list price
SELECT City,
       ROUND(AVG(ListPrice), 0) AS avg_price,
       RANK() OVER (
           ORDER BY AVG(ListPrice) DESC
       ) AS price_rank
FROM california_sold
WHERE ListPrice IS NOT NULL
GROUP BY City
LIMIT 20;

-- ============================================================
-- Exercise 6.1: PARTITION BY
-- ============================================================

-- Compare each listing with its city average and rank it within the city
SELECT L_DisplayId,
       L_Address,
       L_City,
       L_SystemPrice,
       ROUND(AVG(L_SystemPrice) OVER (PARTITION BY L_City), 0) AS city_avg_price,
       ROUND(L_SystemPrice - AVG(L_SystemPrice) OVER (PARTITION BY L_City), 0) AS diff_from_city_avg,
       RANK() OVER (
           PARTITION BY L_City
           ORDER BY L_SystemPrice DESC
       ) AS rank_in_city
FROM rets_property
WHERE L_SystemPrice IS NOT NULL
  AND L_City IS NOT NULL
ORDER BY L_City, rank_in_city
LIMIT 30;

-- ============================================================
-- Exercise 6.2: Find Price Outliers
-- ============================================================

-- Listings more than 1.5 standard deviations above their city average
WITH city_stats AS (
    SELECT L_City,
           AVG(L_SystemPrice) AS city_avg,
           STDDEV(L_SystemPrice) AS city_stddev
    FROM rets_property
    WHERE L_SystemPrice IS NOT NULL
    GROUP BY L_City
    HAVING COUNT(*) >= 5
)
SELECT p.L_DisplayId,
       p.L_Address,
       p.L_City,
       p.L_SystemPrice,
       ROUND(cs.city_avg, 0) AS city_avg_price,
       ROUND((p.L_SystemPrice - cs.city_avg) / cs.city_stddev, 2) AS z_score
FROM rets_property p
JOIN city_stats cs ON p.L_City = cs.L_City
WHERE p.L_SystemPrice > cs.city_avg + 1.5 * cs.city_stddev
ORDER BY z_score DESC
LIMIT 20;

-- ============================================================
-- Exercise 6.3: Sold Price Quartiles
-- ============================================================

-- Split sold homes into four equal groups by price
WITH quartiles AS (
    SELECT ClosePrice,
           City,
           NTILE(4) OVER (ORDER BY ClosePrice) AS price_quartile
    FROM california_sold
    WHERE ClosePrice IS NOT NULL
)
SELECT price_quartile,
       COUNT(*) AS num_sold,
       ROUND(MIN(ClosePrice), 0) AS min_price,
       ROUND(MAX(ClosePrice), 0) AS max_price,
       ROUND(AVG(ClosePrice), 0) AS avg_price
FROM quartiles
GROUP BY price_quartile
ORDER BY price_quartile;

-- ============================================================
-- Exercise 6.4: Running Totals
-- ============================================================

-- New listings each month with a running total
WITH monthly AS (
    SELECT DATE_FORMAT(ListingContractDate, '%Y-%m') AS list_month,
           COUNT(*) AS new_listings
    FROM rets_property
    WHERE ListingContractDate IS NOT NULL
    GROUP BY DATE_FORMAT(ListingContractDate, '%Y-%m')
)
SELECT list_month,
       new_listings,
       SUM(new_listings) OVER (
           ORDER BY list_month
           ROWS UNBOUNDED PRECEDING
       ) AS running_total
FROM monthly
ORDER BY list_month;

-- ============================================================
-- Week 6 Deliverables
-- ============================================================

-- Data quality filters used below, based on earlier weeks:
-- - Active prices under $50,000 are left out (some look like monthly rents).
-- - The city name "Other" is left out.
-- - Sales that closed below half or above double the list price are left out of
--   ratio calculations, since they are likely typos.

-- Q1: Rank all cities with 10+ listings by average price using RANK()
SELECT RANK() OVER (ORDER BY AVG(L_SystemPrice) DESC) AS price_rank,
       L_City,
       COUNT(*) AS total_listings,
       ROUND(AVG(L_SystemPrice), 0) AS avg_price
FROM rets_property
WHERE L_SystemPrice >= 50000
  AND L_City IS NOT NULL
  AND L_City <> 'Other'
GROUP BY L_City
HAVING COUNT(*) >= 10
ORDER BY price_rank;

-- Finding: Only 9 cities have 10 or more listings. Malibu ranks 1st ($11,274,143), followed by Los
-- Angeles ($5,672,323) and San Jose ($1,542,515). Hemet ranks last ($260,277).

-- Q2: For each city, show only the single most expensive listing (RANK + CTE)
WITH ranked AS (
    SELECT L_DisplayId,
           L_Address,
           L_City,
           L_SystemPrice,
           RANK() OVER (
               PARTITION BY L_City
               ORDER BY L_SystemPrice DESC
           ) AS rank_in_city
    FROM rets_property
    WHERE L_SystemPrice >= 50000
      AND L_City IS NOT NULL
      AND L_City <> 'Other'
)
SELECT L_City,
       L_Address,
       L_SystemPrice
FROM ranked
WHERE rank_in_city = 1
ORDER BY L_SystemPrice DESC;

-- Finding: The top listing ranges from $97,053,000 in Los Angeles (729 Bel Air Road) to $85,371 in Nice
-- (7360 Lassen). In 197 of the 338 cities (58%), the most expensive listing is above $1 million. There
-- are 339 rows because two Clearlake homes tie for first at $335,000, and RANK() keeps both.

-- Q3: Flag listings priced more than 2 standard deviations above their city mean
-- Only cities with 6+ listings are included, because in smaller groups no
-- listing can be more than 2 standard deviations from the mean
WITH city_prices AS (
    SELECT L_Address,
           L_City,
           L_SystemPrice,
           COUNT(*) OVER (PARTITION BY L_City) AS city_listings,
           AVG(L_SystemPrice) OVER (PARTITION BY L_City) AS city_avg,
           STDDEV(L_SystemPrice) OVER (PARTITION BY L_City) AS city_stddev
    FROM rets_property
    WHERE L_SystemPrice >= 50000
      AND L_City IS NOT NULL
      AND L_City <> 'Other'
)
SELECT L_City,
       L_Address,
       L_SystemPrice,
       city_listings,
       ROUND(city_avg, 0) AS city_avg_price,
       ROUND((L_SystemPrice - city_avg) / city_stddev, 2) AS z_score,
       'Outlier' AS price_flag
FROM city_prices
WHERE city_listings >= 6
  AND L_SystemPrice > city_avg + 2 * city_stddev
ORDER BY z_score DESC;

-- Finding: 21 listings in 18 cities are priced more than 2 standard deviations above their city mean.
-- 729 Bel Air Road in Los Angeles is the most extreme, at $97,053,000 (6.46 standard deviations above
-- the mean). Los Angeles has 3 outliers and San Jose has 2. A high price for a city is not always an
-- error, such as the $927,000 home in Indio, so these should be reviewed, not removed.

-- Q4: Which cities have the most consistent pricing?
-- Lowest standard deviation relative to the mean (min 5 listings)
SELECT L_City,
       COUNT(*) AS total_listings,
       ROUND(AVG(L_SystemPrice), 0) AS avg_price,
       ROUND(STDDEV(L_SystemPrice), 0) AS price_stddev,
       ROUND(STDDEV(L_SystemPrice) / AVG(L_SystemPrice) * 100, 1) AS stddev_pct_of_mean
FROM rets_property
WHERE L_SystemPrice >= 50000
  AND L_City IS NOT NULL
  AND L_City <> 'Other'
GROUP BY L_City
HAVING COUNT(*) >= 5
ORDER BY stddev_pct_of_mean ASC
LIMIT 10;

-- Finding: Kelseyville has the most consistent prices. Its standard deviation is only 12.3% of its
-- average price ($44,808 on $364,667). Santa Clara (13.7%) and Apple Valley (13.8%) are close behind.
-- Consistent does not mean cheap: Santa Clara averages $1,684,571. Each city here has only 5 to 9
-- listings, so one new listing could change the order.

-- Q5: Final summary table: active listings, active price, sold price, and ratio
-- Includes cities with 5+ active listings and 10+ sales
-- active_to_sold_ratio above 1 means active listings are priced above past sales
-- Saved as exports/week6_final_summary.csv
WITH active AS (
    SELECT L_City AS city,
           COUNT(*) AS active_listings,
           AVG(L_SystemPrice) AS avg_active_price
    FROM rets_property
    WHERE L_SystemPrice >= 50000
      AND L_City IS NOT NULL
      AND L_City <> 'Other'
    GROUP BY L_City
    HAVING COUNT(*) >= 5
),
sold AS (
    SELECT City AS city,
           COUNT(*) AS num_sold,
           AVG(ClosePrice) AS avg_sold_price
    FROM california_sold
    WHERE ClosePrice IS NOT NULL
    GROUP BY City
    HAVING COUNT(*) >= 10
)
SELECT a.city,
       a.active_listings,
       ROUND(a.avg_active_price, 0) AS avg_active_price,
       s.num_sold,
       ROUND(s.avg_sold_price, 0) AS avg_sold_price,
       ROUND(a.avg_active_price / s.avg_sold_price, 2) AS active_to_sold_ratio
FROM active a
INNER JOIN sold s ON a.city = s.city
ORDER BY active_to_sold_ratio DESC;

-- Finding: Active listings are priced above past sales in 30 of the 45 cities. Laguna Beach has the
-- highest ratio (4.6 times the average sold price) and Indio the lowest (0.51). In 14 cities, such as
-- San Jose (1.03) and Apple Valley (1.03), the two are within 10% of each other. High ratios mostly
-- reflect luxury listings in a small sample, not rising prices.

-- ============================================================
-- Week 6 Debugging Exercise
-- ============================================================

-- Q6: What is the most expensive listing in each city?
-- Bug: the query filtered on rank_in_city in WHERE, which gives an "Unknown
-- column" error. WHERE runs before window functions are calculated, so the
-- rank does not exist yet.
-- Fix: calculate the rank in a CTE, then filter on it in the outer query.
WITH ranked AS (
    SELECT L_DisplayId,
           L_Address,
           L_City,
           L_SystemPrice,
           RANK() OVER (
               PARTITION BY L_City
               ORDER BY L_SystemPrice DESC
           ) AS rank_in_city
    FROM rets_property
    WHERE L_SystemPrice IS NOT NULL
)
SELECT *
FROM ranked
WHERE rank_in_city = 1
ORDER BY L_City;

-- ============================================================
-- Week 6 Open-Ended Challenge
-- Which cities are most competitive, and which are the best buyer opportunities?
-- ============================================================

-- Q7: Top 10 competitive cities and top 10 buyer opportunities
-- Each city is ranked on three measures, and the ranks are added together:
-- - sale-to-list ratio, share of homes sold above asking, and days on market
-- Competitive: high ratio, many homes sold above asking, and quick sales
-- Buyer opportunity: low ratio, few homes sold above asking, and slow sales
-- Includes cities with 100+ sales and at least 1 active listing
WITH sold AS (
    SELECT City AS city,
           COUNT(*) AS num_sold,
           AVG(ClosePrice) AS avg_sold_price,
           AVG(ClosePrice / ListPrice) * 100 AS sale_to_list_pct,
           100.0 * SUM(CASE WHEN ClosePrice > ListPrice THEN 1 ELSE 0 END)
               / COUNT(*) AS pct_above_asking,
           AVG(DaysOnMarket) AS avg_days_on_market
    FROM california_sold
    WHERE ListPrice > 0
      AND ClosePrice / ListPrice BETWEEN 0.5 AND 2
    GROUP BY City
    HAVING COUNT(*) >= 100
),
active AS (
    SELECT L_City AS city,
           COUNT(*) AS active_listings
    FROM rets_property
    WHERE L_SystemPrice >= 50000
      AND L_City <> 'Other'
    GROUP BY L_City
),
ranked AS (
    SELECT s.*,
           a.active_listings,
           COUNT(*) OVER () AS cities_compared,
           RANK() OVER (ORDER BY s.sale_to_list_pct DESC)
               + RANK() OVER (ORDER BY s.pct_above_asking DESC)
               + RANK() OVER (ORDER BY s.avg_days_on_market ASC) AS score
    FROM sold s
    INNER JOIN active a ON s.city = a.city
),
final AS (
    SELECT ranked.*,
           RANK() OVER (ORDER BY score ASC) AS competitive_rank,
           RANK() OVER (ORDER BY score DESC) AS buyer_rank
    FROM ranked
)
SELECT CASE WHEN competitive_rank <= 10 THEN 'Competitive'
            ELSE 'Buyer opportunity' END AS market_type,
       LEAST(competitive_rank, buyer_rank) AS market_rank,
       city,
       active_listings,
       num_sold,
       ROUND(avg_sold_price, 0) AS avg_sold_price,
       ROUND(sale_to_list_pct, 1) AS sale_to_list_pct,
       ROUND(pct_above_asking, 1) AS pct_above_asking,
       ROUND(avg_days_on_market, 0) AS avg_days_on_market,
       cities_compared
FROM final
WHERE competitive_rank <= 10
   OR buyer_rank <= 10
ORDER BY market_type DESC, market_rank;

-- Finding: The two groups are far apart on all three measures (163 cities compared):
-- - Competitive cities sell for 102% to 129% of asking, with 54% to 84% of homes above asking, in 17 to
--   26 days. All 10 are in the Bay Area, led by Berkeley (128.7%, 84.1%, 21 days).
-- - Buyer opportunity cities sell for 94% to 97% of asking, with only 2% to 12% above asking, in 68 to
--   83 days. Five are in the Palm Springs area and three are mountain towns.
-- - Palm Desert and Lake Arrowhead stand out for buyers, with average sold prices near $750,000 and more
--   active listings (10 and 13) than any other buyer opportunity city except Malibu (14).
