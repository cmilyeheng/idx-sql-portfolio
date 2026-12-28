-- ============================================================
-- IDX Exchange — Data Analyst Internship
-- Week 4: Multi-Table Analysis with JOINs
-- Tables: rets_property, rets_openhouse
-- Author: Emily Cheng
-- ============================================================

-- Summary: Which cities and days should we target? (Open-Ended Challenge)
-- I recommend Saturdays starting around 1 PM, with Alhambra and Cathedral City as the first cities
-- to test. I defined high activity as both the number of weekend open houses and the share of listings
-- that have one. The day and time have the most support: 93% of all 13,433 open houses are on weekends,
-- and 1 PM is the most common start. However, 99% of them fall between September 18 and 30, 2026, so
-- this covers only two weekends and may not hold all year. The cities have less support, because only
-- 22 listings match an open house. I would confirm both with more complete data first.

-- ============================================================
-- Concept: INNER JOIN vs LEFT JOIN
-- ============================================================

-- INNER JOIN: only listings that have at least one open house
SELECT p.L_DisplayId,
       p.L_Address,
       o.OpenHouseDate
FROM rets_property p
INNER JOIN rets_openhouse o ON p.L_DisplayId = o.L_DisplayId
LIMIT 10;

-- LEFT JOIN: all listings, with NULL for open house fields if none exist
SELECT p.L_DisplayId,
       p.L_Address,
       o.OpenHouseDate
FROM rets_property p
LEFT JOIN rets_openhouse o ON p.L_DisplayId = o.L_DisplayId
LIMIT 10;

-- ============================================================
-- Exercise 4.1: Listings with Open Houses
-- ============================================================

-- Listings and their open house times
SELECT p.L_DisplayId,
       p.L_Address,
       p.L_City,
       p.L_SystemPrice,
       o.OpenHouseDate,
       o.OH_StartTime,
       o.OH_EndTime
FROM rets_property p
INNER JOIN rets_openhouse o ON p.L_DisplayId = o.L_DisplayId
ORDER BY o.OpenHouseDate
LIMIT 20;

-- ============================================================
-- Exercise 4.2: Count Open Houses per Listing
-- ============================================================

-- Number of open houses for each listing
SELECT p.L_DisplayId,
       p.L_Address,
       p.L_City,
       p.L_SystemPrice,
       COUNT(o.OpenHouseDate) AS num_open_houses
FROM rets_property p
INNER JOIN rets_openhouse o ON p.L_DisplayId = o.L_DisplayId
GROUP BY p.L_DisplayId, p.L_Address, p.L_City, p.L_SystemPrice
ORDER BY num_open_houses DESC
LIMIT 20;

-- ============================================================
-- Exercise 4.3: What Percentage Have Open Houses?
-- ============================================================

-- Share of listings with at least one open house
SELECT COUNT(DISTINCT p.L_DisplayId) AS total_listings,
       COUNT(DISTINCT o.L_DisplayId) AS listings_with_openhouse,
       ROUND(100.0 * COUNT(DISTINCT o.L_DisplayId)
             / COUNT(DISTINCT p.L_DisplayId), 1) AS pct_with_openhouse
FROM rets_property p
LEFT JOIN rets_openhouse o ON p.L_DisplayId = o.L_DisplayId;

-- ============================================================
-- Exercise 4.4: Open House Activity by City
-- ============================================================

-- Open house activity for cities with at least 10 listings
SELECT p.L_City,
       COUNT(DISTINCT p.L_DisplayId) AS total_listings,
       COUNT(o.OpenHouseDate) AS total_open_houses,
       ROUND(100.0 * COUNT(DISTINCT o.L_DisplayId)
             / COUNT(DISTINCT p.L_DisplayId), 1) AS pct_with_openhouse
FROM rets_property p
LEFT JOIN rets_openhouse o ON p.L_DisplayId = o.L_DisplayId
GROUP BY p.L_City
HAVING COUNT(DISTINCT p.L_DisplayId) >= 10
ORDER BY total_open_houses DESC
LIMIT 20;

-- ============================================================
-- Exercise 4.5: Most Popular Open House Days
-- ============================================================

-- Open houses by day of the week
SELECT DAYNAME(OpenHouseDate) AS day_of_week,
       COUNT(*) AS num_open_houses
FROM rets_openhouse
WHERE OpenHouseDate IS NOT NULL
GROUP BY DAYNAME(OpenHouseDate), DAYOFWEEK(OpenHouseDate)
ORDER BY DAYOFWEEK(OpenHouseDate);

-- ============================================================
-- Week 4 Deliverables
-- ============================================================

-- Q1: Top 10 cities by most open houses scheduled
SELECT p.L_City,
       COUNT(*) AS total_open_houses
FROM rets_property p
INNER JOIN rets_openhouse o ON p.L_DisplayId = o.L_DisplayId
WHERE p.L_City IS NOT NULL
GROUP BY p.L_City
ORDER BY total_open_houses DESC, p.L_City
LIMIT 10;

-- Finding: No city stands out. Alhambra, Cathedral City, and Pauma Valley tie for the most with only 
-- 2 open houses each. The other 7 cities shown have 1 each and are listed alphabetically, so they
-- are not a true ranking. Only 22 listings match an open house, which is too few to compare cities.

-- Q2: Most popular day of the week for open houses
SELECT DAYNAME(OpenHouseDate) AS day_of_week,
       COUNT(*) AS num_open_houses,
       ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM rets_openhouse), 1) AS pct_of_total
FROM rets_openhouse
GROUP BY DAYNAME(OpenHouseDate)
ORDER BY num_open_houses DESC;

-- Finding: Saturday is the most popular day (6,469 open houses, 48.2%), just ahead of Sunday (6,026, 
-- 44.9%). Together, weekends account for 93% of all 13,433 open houses. Friday is a distant third (5.1%).

-- Q3: Top 10 listings with the most open houses
SELECT p.L_DisplayId,
       p.L_Address,
       p.L_City,
       p.L_SystemPrice,
       COUNT(*) AS num_open_houses
FROM rets_property p
INNER JOIN rets_openhouse o ON p.L_DisplayId = o.L_DisplayId
GROUP BY p.L_DisplayId, p.L_Address, p.L_City, p.L_SystemPrice
ORDER BY num_open_houses DESC, p.L_SystemPrice DESC
LIMIT 10;

-- Finding: There is no real top 10, because every listing with an open house has exactly 1. Ties 
-- are sorted by price, so this shows the most expensive ones.

-- Q4: How many listings have zero open houses? (LEFT JOIN + IS NULL)
SELECT COUNT(*) AS listings_without_openhouse
FROM rets_property p
LEFT JOIN rets_openhouse o ON p.L_DisplayId = o.L_DisplayId
WHERE o.L_DisplayId IS NULL;

-- Finding: 978 of the 1,000 listings (97.8%) have no open house, which matches the Week 1 check. 
-- Only 22 listings have one.

-- Q5: Do higher-priced listings have more open houses on average?
WITH openhouse_counts AS (
    SELECT L_DisplayId,
           COUNT(*) AS num_open_houses
    FROM rets_openhouse
    GROUP BY L_DisplayId
)
SELECT CASE WHEN p.L_SystemPrice < 500000 THEN '1. Under $500K'
            WHEN p.L_SystemPrice < 1000000 THEN '2. $500K to $1M'
            WHEN p.L_SystemPrice < 2000000 THEN '3. $1M to $2M'
            WHEN p.L_SystemPrice < 5000000 THEN '4. $2M to $5M'
            ELSE '5. $5M and up' END AS price_range,
       COUNT(*) AS listings,
       SUM(COALESCE(c.num_open_houses, 0)) AS total_open_houses,
       ROUND(AVG(COALESCE(c.num_open_houses, 0)), 3) AS avg_open_houses
FROM rets_property p
LEFT JOIN openhouse_counts c ON p.L_DisplayId = c.L_DisplayId
WHERE p.L_SystemPrice >= 50000
GROUP BY price_range
ORDER BY price_range;

-- Finding: No, there is no clear pattern. The $1M to $2M range has the highest average (0.032 open 
-- houses per listing, 7 of 222), but the cheapest and most expensive ranges are tied for the lowest
-- (0.017). Each range has only 2 to 7 open houses, so these differences are too small to draw 
-- conclusions from.

-- Q6: Export table: city open house summary (cities with 1+ open house)
SELECT p.L_City AS city,
       COUNT(DISTINCT p.L_DisplayId) AS total_listings,
       COUNT(o.L_DisplayId) AS total_open_houses,
       ROUND(100.0 * COUNT(DISTINCT o.L_DisplayId)
             / COUNT(DISTINCT p.L_DisplayId), 1) AS pct_with_openhouse
FROM rets_property p
LEFT JOIN rets_openhouse o ON p.L_DisplayId = o.L_DisplayId
WHERE p.L_City IS NOT NULL
GROUP BY p.L_City
HAVING COUNT(o.L_DisplayId) >= 1
ORDER BY total_open_houses DESC, city;

-- ============================================================
-- Week 4 Debugging Exercise
-- ============================================================

-- Q7: What is the average list price by city for listings with open houses?
-- Bug: joining straight to rets_openhouse repeats a listing once per open house, so a home with 3 
-- open houses is counted 3 times in COUNT and AVG.
-- Fix: reduce rets_openhouse to one row per listing before joining.
WITH listings_with_openhouse AS (
    SELECT DISTINCT L_DisplayId
    FROM rets_openhouse
)
SELECT p.L_City,
       COUNT(*) AS listing_count,
       ROUND(AVG(p.L_SystemPrice), 0) AS avg_price
FROM rets_property p
INNER JOIN listings_with_openhouse o ON p.L_DisplayId = o.L_DisplayId
GROUP BY p.L_City
ORDER BY avg_price DESC
LIMIT 15;

-- Note: each listing in this data has only one open house, so the broken query gives the same
-- numbers here. The fix matters when listings have several.

-- ============================================================
-- Week 4 Open-Ended Challenge
-- Which cities and weekend days should we target for open houses?
-- ============================================================

-- Q8: Which cities have the most weekend open house activity?
SELECT p.L_City,
       COUNT(DISTINCT p.L_DisplayId) AS total_listings,
       SUM(CASE WHEN DAYOFWEEK(o.OpenHouseDate) = 7 THEN 1 ELSE 0 END) AS saturday,
       SUM(CASE WHEN DAYOFWEEK(o.OpenHouseDate) = 1 THEN 1 ELSE 0 END) AS sunday,
       ROUND(100.0 * COUNT(DISTINCT CASE WHEN DAYOFWEEK(o.OpenHouseDate) IN (1, 7)
                                         THEN o.L_DisplayId END)
             / COUNT(DISTINCT p.L_DisplayId), 1) AS pct_with_weekend_openhouse
FROM rets_property p
LEFT JOIN rets_openhouse o ON p.L_DisplayId = o.L_DisplayId
WHERE p.L_City IS NOT NULL
GROUP BY p.L_City
HAVING saturday + sunday >= 1
ORDER BY saturday + sunday DESC, pct_with_weekend_openhouse DESC;

-- Q9: Which weekend start times are most common?
SELECT DAYNAME(OpenHouseDate) AS day_of_week,
       HOUR(OH_StartTime) AS start_hour,
       COUNT(*) AS num_open_houses
FROM rets_openhouse
WHERE DAYOFWEEK(OpenHouseDate) IN (1, 7)
GROUP BY DAYNAME(OpenHouseDate), HOUR(OH_StartTime)
ORDER BY num_open_houses DESC
LIMIT 10;

-- Q10: What dates do the open houses cover?
SELECT DATE_FORMAT(OpenHouseDate, '%Y-%m') AS month,
       COUNT(*) AS num_open_houses
FROM rets_openhouse
GROUP BY DATE_FORMAT(OpenHouseDate, '%Y-%m')
ORDER BY month;

-- Finding: The day and time are clear, but the cities are not:
-- - 1 PM is the most common weekend start time (2,369 on Sunday and 2,304 on Saturday).
-- - Alhambra, Cathedral City, and Pauma Valley have the most weekend open houses, but only 2 each, 
--   all on Saturday.
-- - 14 of the 21 weekend open houses that match a city are on Saturday.
-- - Larger markets show little activity. Los Angeles has 1 for 96 listings.
-- - 99% of open houses fall between September 18 and 30, 2026. Six have dates from 2031 to 4202,
--   which look like typos.
