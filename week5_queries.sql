-- ============================================================
-- IDX Exchange — Data Analyst Internship
-- Week 5: Subqueries & CTEs
-- Tables: rets_property, california_sold
-- Author: Emily Cheng
-- ============================================================

-- Summary: Is now a good time to list a home in Sacramento? (Open-Ended Challenge)
-- Yes, the data supports listing now: Sacramento homes sold for 101.5% of asking on average, more than
-- half sold above asking, and they sold in about 33 days, faster than the rest of California. I would
-- price close to recent sales (about $474,000 on average), since average prices were lower in July and
-- August than in spring. This is based on only 111 sales and 2 active listings, and the sales end in
-- mid-September 2026, so they do not show the winter market. I would check a local agent's recent
-- comparable sales before deciding.

-- ============================================================
-- Concept: Subqueries
-- ============================================================

-- Listings priced above the overall average
SELECT L_Address,
       L_City,
       L_SystemPrice
FROM rets_property
WHERE L_SystemPrice > (
    SELECT AVG(L_SystemPrice)
    FROM rets_property
)
ORDER BY L_SystemPrice DESC
LIMIT 20;

-- ============================================================
-- Exercise 5.1: Explore california_sold
-- ============================================================

-- Average sold price, list price, and sale-to-list ratio by city
SELECT City,
       COUNT(*) AS total_sold,
       ROUND(AVG(ClosePrice), 0) AS avg_sold_price,
       ROUND(AVG(ListPrice), 0) AS avg_list_price,
       ROUND(AVG(ClosePrice / ListPrice) * 100, 1) AS avg_sale_to_list_pct
FROM california_sold
WHERE ClosePrice IS NOT NULL
  AND ListPrice > 0
GROUP BY City
HAVING COUNT(*) >= 10
ORDER BY avg_sale_to_list_pct DESC
LIMIT 20;

-- ============================================================
-- Concept: CTEs
-- ============================================================

-- Active list prices compared with historical sold prices by city
WITH historical_avg AS (
    SELECT City,
           ROUND(AVG(ClosePrice), 0) AS avg_sold_price,
           COUNT(*) AS num_sold
    FROM california_sold
    WHERE ClosePrice IS NOT NULL
    GROUP BY City
    HAVING COUNT(*) >= 10
)
SELECT p.L_City,
       COUNT(DISTINCT p.L_DisplayId) AS active_listings,
       ROUND(AVG(p.L_SystemPrice), 0) AS avg_active_price,
       h.avg_sold_price,
       ROUND((AVG(p.L_SystemPrice) - h.avg_sold_price)
             / h.avg_sold_price * 100, 1) AS pct_diff_from_historical
FROM rets_property p
JOIN historical_avg h ON p.L_City = h.City
GROUP BY p.L_City, h.avg_sold_price
ORDER BY pct_diff_from_historical DESC;

-- ============================================================
-- Exercise 5.2: Seasonal Trends
-- ============================================================

-- Homes sold and average price by month
SELECT YEAR(CloseDate) AS sale_year,
       MONTH(CloseDate) AS sale_month,
       COUNT(*) AS homes_sold,
       ROUND(AVG(ClosePrice), 0) AS avg_sold_price
FROM california_sold
WHERE CloseDate IS NOT NULL
GROUP BY YEAR(CloseDate), MONTH(CloseDate)
ORDER BY sale_year, sale_month;

-- ============================================================
-- Week 5 Deliverables
-- ============================================================

-- Data quality filters used below, based on Weeks 1 and 2:
-- - Active prices under $50,000 are left out (some look like monthly rents).
-- - Sales with a future CloseDate are left out when grouping by month.
-- - Sales that closed below half or above double the list price are left out of ratio calculations, 
--   since they are likely typos.

-- Q1: Top 10 cities by sale-to-list ratio (min 10 sales)
SELECT City,
       COUNT(*) AS total_sold,
       ROUND(AVG(ClosePrice / ListPrice) * 100, 1) AS avg_sale_to_list_pct,
       ROUND(100.0 * SUM(CASE WHEN ClosePrice > ListPrice THEN 1 ELSE 0 END)
             / COUNT(*), 1) AS pct_sold_above_asking
FROM california_sold
WHERE ListPrice > 0
  AND ClosePrice / ListPrice BETWEEN 0.5 AND 2
  AND City <> ''
GROUP BY City
HAVING COUNT(*) >= 10
ORDER BY avg_sale_to_list_pct DESC
LIMIT 10;

-- Finding: Piedmont has the highest sale-to-list ratio, with homes selling for 129.4% of asking on
-- average and 91.8% of them selling above it. Kensington (129.2%) and Berkeley (128.7%) are close
-- behind. Nine of the top 10 are Bay Area cities. South Pasadena is the only one outside it.

-- Q2: Cities where active listings are priced significantly above historical norms
-- "Significantly" means 20% or more above the average sold price
WITH historical AS (
    SELECT LOWER(TRIM(City)) AS city_key,
           COUNT(*) AS num_sold,
           AVG(ClosePrice) AS avg_sold_price
    FROM california_sold
    WHERE ClosePrice IS NOT NULL
    GROUP BY LOWER(TRIM(City))
    HAVING COUNT(*) >= 10
),
active AS (
    SELECT LOWER(TRIM(L_City)) AS city_key,
           MIN(L_City) AS city,
           COUNT(*) AS active_listings,
           AVG(L_SystemPrice) AS avg_active_price
    FROM rets_property
    WHERE L_SystemPrice >= 50000
    GROUP BY LOWER(TRIM(L_City))
    HAVING COUNT(*) >= 5
)
SELECT a.city,
       a.active_listings,
       ROUND(a.avg_active_price, 0) AS avg_active_price,
       h.num_sold,
       ROUND(h.avg_sold_price, 0) AS avg_sold_price,
       ROUND((a.avg_active_price - h.avg_sold_price)
             / h.avg_sold_price * 100, 1) AS pct_diff_from_historical
FROM active a
INNER JOIN historical h ON a.city_key = h.city_key
WHERE a.avg_active_price >= h.avg_sold_price * 1.2
ORDER BY pct_diff_from_historical DESC;

-- Finding: Active listings average at least 20% above past sales in 20 cities, and more than double in
-- 6 of them. Laguna Beach has the largest gap (360.5% higher), but that rests on only 8 listings. Los
-- Angeles is the most reliable example, with 96 listings averaging $5,672,323 against 4,260 sales
-- averaging $1,672,162 (239.2% higher). These gaps likely reflect a few luxury homes in a small
-- sample, not a rise in prices.

-- Q3: Which month has the highest average historical sale price?
SELECT DATE_FORMAT(CloseDate, '%Y-%m') AS sale_month,
       COUNT(*) AS homes_sold,
       ROUND(AVG(ClosePrice), 0) AS avg_sold_price
FROM california_sold
WHERE CloseDate <= CURDATE()
  AND ClosePrice IS NOT NULL
GROUP BY DATE_FORMAT(CloseDate, '%Y-%m')
ORDER BY avg_sold_price DESC;

-- Finding: April 2026 has the highest average sale price ($1,180,296), but June is almost identical
-- ($1,180,121). Prices barely change by month: the highest is only about 4% above the lowest (March,
-- $1,134,273). March and September are partial months, and with only six months of data, this does not
-- show whether spring is always the strongest season.

-- Q4: How does the average discount from list price vary by bedroom count?
-- A negative discount means homes sold above the list price on average
SELECT BedroomsTotal AS bedrooms,
       COUNT(*) AS total_sold,
       ROUND(AVG((ListPrice - ClosePrice) / ListPrice) * 100, 2) AS avg_discount_pct
FROM california_sold
WHERE ListPrice > 0
  AND ClosePrice / ListPrice BETWEEN 0.5 AND 2
  AND BedroomsTotal BETWEEN 1 AND 6
GROUP BY BedroomsTotal
ORDER BY BedroomsTotal;

-- Finding: Mid-size homes sell closest to or above asking. 3-bedroom homes sell 0.68% above list price
-- on average, and 4-bedroom homes 0.38% above. The smallest and largest homes have the biggest
-- discounts: 1.66% for 1 bedroom and 1.52% for 6 bedrooms. All of the differences are small.

-- Q5: Cities where homes typically sell within 2% of asking price
-- "Typically" means at least half of the city's sales (min 10 sales)
SELECT City,
       COUNT(*) AS total_sold,
       ROUND(100.0 * SUM(CASE WHEN ClosePrice / ListPrice BETWEEN 0.98 AND 1.02
                              THEN 1 ELSE 0 END) / COUNT(*), 1) AS pct_within_2pct,
       ROUND(AVG(ClosePrice / ListPrice) * 100, 1) AS avg_sale_to_list_pct
FROM california_sold
WHERE ListPrice > 0
  AND ClosePrice / ListPrice BETWEEN 0.5 AND 2
  AND City <> ''
GROUP BY City
HAVING COUNT(*) >= 10
   AND pct_within_2pct >= 50
ORDER BY pct_within_2pct DESC, total_sold DESC;

-- Finding: In 238 cities, at least half of homes sell within 2% of asking. Galt ranks first at 100%,
-- but it has only 10 sales. Among cities with 100+ sales, Hollister (76.4%), Santa Paula (73.1%), and
-- Rancho Mission Viejo (71.6%) are the most predictable. San Diego is the largest city on the list, at
-- 51.2% of 4,620 sales.

-- Q6: Export table: list vs. sold comparison by city
WITH historical AS (
    SELECT LOWER(TRIM(City)) AS city_key,
           COUNT(*) AS num_sold,
           AVG(ClosePrice) AS avg_sold_price,
           AVG(CASE WHEN ListPrice > 0
                     AND ClosePrice / ListPrice BETWEEN 0.5 AND 2
                    THEN ClosePrice / ListPrice END) AS sale_to_list
    FROM california_sold
    WHERE ClosePrice IS NOT NULL
    GROUP BY LOWER(TRIM(City))
    HAVING COUNT(*) >= 10
),
active AS (
    SELECT LOWER(TRIM(L_City)) AS city_key,
           MIN(L_City) AS city,
           COUNT(*) AS active_listings,
           AVG(L_SystemPrice) AS avg_active_price
    FROM rets_property
    WHERE L_SystemPrice >= 50000
    GROUP BY LOWER(TRIM(L_City))
    HAVING COUNT(*) >= 5
)
SELECT a.city,
       a.active_listings,
       ROUND(a.avg_active_price, 0) AS avg_active_price,
       h.num_sold,
       ROUND(h.avg_sold_price, 0) AS avg_sold_price,
       ROUND(h.sale_to_list * 100, 1) AS avg_sale_to_list_pct,
       ROUND((a.avg_active_price - h.avg_sold_price)
             / h.avg_sold_price * 100, 1) AS pct_diff_from_historical
FROM active a
INNER JOIN historical h ON a.city_key = h.city_key
ORDER BY pct_diff_from_historical DESC;

-- ============================================================
-- Week 5 Debugging Exercise
-- ============================================================

-- Q7: How do active prices compare to historical sold prices in each city?
-- Bug: a LEFT JOIN returns NULL when city names do not match exactly, such as
-- when one has extra spaces or different capitalization.
-- Fix: wrap both sides of the join in LOWER(TRIM()) so the names are compared
-- in the same format.
WITH historical AS (
    SELECT LOWER(TRIM(City)) AS city_key,
           ROUND(AVG(ClosePrice), 0) AS avg_sold
    FROM california_sold
    WHERE ClosePrice IS NOT NULL
    GROUP BY LOWER(TRIM(City))
)
SELECT p.L_City,
       ROUND(AVG(p.L_SystemPrice), 0) AS avg_active_price,
       h.avg_sold,
       ROUND((AVG(p.L_SystemPrice) - h.avg_sold)
             / h.avg_sold * 100, 1) AS pct_diff_from_historical
FROM rets_property p
LEFT JOIN historical h ON LOWER(TRIM(p.L_City)) = h.city_key
GROUP BY p.L_City, h.avg_sold
ORDER BY avg_active_price DESC;

-- Q8: How many listings match a sold city before and after the fix?
SELECT COUNT(*) AS total_listings,
       SUM(CASE WHEN L_City IN (SELECT City
                                FROM california_sold
                                WHERE City IS NOT NULL)
                THEN 1 ELSE 0 END) AS matched_before_fix,
       SUM(CASE WHEN LOWER(TRIM(L_City)) IN (SELECT LOWER(TRIM(City))
                                             FROM california_sold
                                             WHERE City IS NOT NULL)
                THEN 1 ELSE 0 END) AS matched_after_fix
FROM rets_property;

-- Finding: The fix makes no difference here. 959 of 1,000 listings match a sold city both before and
-- after it, so spacing and capitalization are not a problem in this data. The other 41 have no match
-- because 27 have no city and 14 are in 12 cities with no recorded sales under that name, such as
-- Grimes and Las Vegas. The fix is still good practice, since new data may be less consistent.

-- ============================================================
-- Week 5 Open-Ended Challenge
-- Is now a good time to list a home in Sacramento?
-- ============================================================

-- Q9: How do Sacramento's active listings compare with recent sales?
WITH active AS (
    SELECT COUNT(*) AS homes,
           AVG(L_SystemPrice) AS avg_price,
           AVG(CASE WHEN LM_Int2_3 >= 200
                    THEN L_SystemPrice / LM_Int2_3 END) AS avg_price_per_sqft
    FROM rets_property
    WHERE LOWER(TRIM(L_City)) = 'sacramento'
      AND L_SystemPrice >= 50000
),
sold AS (
    SELECT COUNT(*) AS homes,
           AVG(ClosePrice) AS avg_price,
           AVG(CASE WHEN LivingArea >= 200
                    THEN ClosePrice / LivingArea END) AS avg_price_per_sqft
    FROM california_sold
    WHERE LOWER(TRIM(City)) = 'sacramento'
      AND ClosePrice IS NOT NULL
)
SELECT 'Active listings' AS category,
       homes,
       ROUND(avg_price, 0) AS avg_price,
       ROUND(avg_price_per_sqft, 0) AS avg_price_per_sqft
FROM active
UNION ALL
SELECT 'Sold homes',
       homes,
       ROUND(avg_price, 0),
       ROUND(avg_price_per_sqft, 0)
FROM sold;

-- Q10: How have Sacramento sales changed by month?
SELECT DATE_FORMAT(CloseDate, '%Y-%m') AS sale_month,
       COUNT(*) AS homes_sold,
       ROUND(AVG(ClosePrice), 0) AS avg_sold_price,
       ROUND(AVG(ClosePrice / ListPrice) * 100, 1) AS avg_sale_to_list_pct,
       ROUND(AVG(DaysOnMarket), 0) AS avg_days_on_market
FROM california_sold
WHERE ListPrice > 0
  AND ClosePrice / ListPrice BETWEEN 0.5 AND 2
  AND LOWER(TRIM(City)) = 'sacramento'
  AND CloseDate <= CURDATE()
GROUP BY DATE_FORMAT(CloseDate, '%Y-%m')
ORDER BY sale_month;

-- Q11: Is Sacramento more competitive than the rest of California?
SELECT CASE WHEN LOWER(TRIM(City)) = 'sacramento' THEN 'Sacramento'
            ELSE 'Rest of California' END AS area,
       COUNT(*) AS homes_sold,
       ROUND(AVG(ClosePrice / ListPrice) * 100, 1) AS avg_sale_to_list_pct,
       ROUND(100.0 * SUM(CASE WHEN ClosePrice > ListPrice THEN 1 ELSE 0 END)
             / COUNT(*), 1) AS pct_sold_above_asking,
       ROUND(AVG(DaysOnMarket), 0) AS avg_days_on_market
FROM california_sold
WHERE ListPrice > 0
  AND ClosePrice / ListPrice BETWEEN 0.5 AND 2
GROUP BY area;

-- Finding: Sacramento favors sellers, but the sample is small (111 sales, 2 active listings):
-- - Homes sell for 101.5% of asking on average, compared with 100.2% in the rest of California.
-- - 52.3% sell above asking (38.0% elsewhere), and they sell faster (33 days compared with 39).
-- - The average sale-to-list ratio stayed above 100% in every month from March to September.
-- - Average prices fell from $557,526 in May to $400,759 in August. With only 14 to 21 sales in each
--   of those months, this may reflect which homes sold rather than a drop in values.
