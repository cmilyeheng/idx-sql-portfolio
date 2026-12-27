-- ============================================================
-- IDX Exchange — Data Analyst Internship
-- Week 3: Aggregations & Grouping
-- Tables: rets_property
-- Author: Emily Cheng
-- ============================================================

-- Summary: Which 3 cities are best for first-time buyers? (Open-Ended Challenge)
-- I recommend Kelseyville, Lancaster, and Oroville. I defined a starter home as 2 to 4 bedrooms 
-- priced from $50,000 to $600,000, then compared cities on the number of starter homes, price, 
-- price per sqft, bedrooms, and how many are manufactured homes. Kelseyville has the most choice,
-- Lancaster has larger homes, and Oroville has the best value for its size. The counts are small
-- (6 to 9 homes per city), and the data does not cover jobs, commute, or insurance costs, so marketing 
-- should check those before choosing.

-- ============================================================
-- Exercise 3.1: GROUP BY L_City
-- ============================================================

-- Listing count and price range by city
SELECT L_City,
       COUNT(*) AS total_listings,
       ROUND(AVG(L_SystemPrice), 0) AS avg_list_price,
       MIN(L_SystemPrice) AS min_price,
       MAX(L_SystemPrice) AS max_price
FROM rets_property
WHERE L_SystemPrice IS NOT NULL
GROUP BY L_City
ORDER BY avg_list_price DESC;

-- ============================================================
-- Exercise 3.2: Price Per Square Foot
-- ============================================================

-- Average price per sqft by city
SELECT L_City,
       COUNT(*) AS listings,
       ROUND(AVG(L_SystemPrice), 0) AS avg_price,
       ROUND(AVG(LM_Int2_3), 0) AS avg_sqft,
       ROUND(AVG(L_SystemPrice / LM_Int2_3), 2) AS avg_price_per_sqft
FROM rets_property
WHERE LM_Int2_3 > 0
  AND L_SystemPrice IS NOT NULL
GROUP BY L_City
ORDER BY avg_price_per_sqft DESC
LIMIT 20;

-- ============================================================
-- Exercise 3.3: HAVING
-- ============================================================

-- Average price for cities with at least 10 listings
SELECT L_City,
       COUNT(*) AS total_listings,
       ROUND(AVG(L_SystemPrice), 0) AS avg_price
FROM rets_property
WHERE L_SystemPrice IS NOT NULL
GROUP BY L_City
HAVING COUNT(*) >= 10
ORDER BY avg_price DESC;

-- ============================================================
-- Exercise 3.4: Inventory by Bedroom Count
-- ============================================================

-- Listings and average price for 1 to 8 bedrooms
SELECT L_Keyword2 AS bedrooms,
       COUNT(*) AS total_listings,
       ROUND(AVG(L_SystemPrice), 0) AS avg_price
FROM rets_property
WHERE L_Keyword2 IS NOT NULL
  AND L_Keyword2 BETWEEN 1 AND 8
GROUP BY L_Keyword2
ORDER BY L_Keyword2;

-- ============================================================
-- Week 3 Deliverables
-- ============================================================

-- Q1: Top 10 cities by highest average list price (min 10 listings each)
SELECT L_City,
       COUNT(*) AS total_listings,
       ROUND(AVG(L_SystemPrice), 0) AS avg_list_price
FROM rets_property
WHERE L_SystemPrice >= 50000
  AND L_City IS NOT NULL
  AND L_City <> 'Other'
GROUP BY L_City
HAVING COUNT(*) >= 10
ORDER BY avg_list_price DESC
LIMIT 10;

-- Finding: Only 9 cities have 10 or more listings. Malibu has the highest average list price ($11,274,143), 
-- about twice Los Angeles ($5,672,323). Hemet has the lowest ($260,277). A few luxury listings can 
-- pull these averages up, especially in Los Angeles.

-- Q2: Top 10 cities by most active inventory
SELECT L_City,
       COUNT(*) AS active_listings
FROM rets_property
WHERE L_Status = 'Active'
  AND L_City IS NOT NULL
  AND L_City <> 'Other'
GROUP BY L_City
ORDER BY active_listings DESC
LIMIT 10;

-- Finding: Los Angeles has by far the most active listings (96), followed by San Jose (35) and 
-- Indio (20). The top 10 cities hold 229 of the 1,000 listings (23%), so inventory is spread 
-- across many small markets. Kelseyville and Santa Cruz also have 9 listings, tying Oroville 
-- for 10th place.

-- Q3: Average price per sqft by city, top 15 cities
-- Limited to cities with 5+ listings, so one unusual home cannot top the list
SELECT L_City,
       COUNT(*) AS listings,
       ROUND(AVG(L_SystemPrice / LM_Int2_3), 2) AS avg_price_per_sqft
FROM rets_property
WHERE L_SystemPrice >= 50000
  AND LM_Int2_3 >= 200
  AND L_City IS NOT NULL
  AND L_City <> 'Other'
GROUP BY L_City
HAVING COUNT(*) >= 5
ORDER BY avg_price_per_sqft DESC
LIMIT 15;

-- Finding: Laguna Beach has the highest average price per sqft ($9,042), but one listing inflates 
-- it: 1041 Marine Drive, at $18,090,000 for 432 sqft. Without it, Laguna Beach averages about 
-- $4,352, just ahead of Newport Beach ($4,048). Most of the top 15 are coastal or Bay Area cities. 
-- Each average rests on only 5 to 13 listings, except Los Angeles (94).

-- Q4: Listing count at each bedroom count, 1 through 6
SELECT L_Keyword2 AS bedrooms,
       COUNT(*) AS total_listings
FROM rets_property
WHERE L_Keyword2 BETWEEN 1 AND 6
GROUP BY L_Keyword2
ORDER BY L_Keyword2;

-- Finding: 3-bedroom homes are the most common (311 listings), followed by 4 bedrooms (200) and 2 
-- bedrooms (193). Together, these three sizes make up 704 of the 1,000 listings (70%).

-- Q5: ZIP codes with average price above $800,000
SELECT L_Zip,
       COUNT(*) AS listings,
       ROUND(AVG(L_SystemPrice), 0) AS avg_price
FROM rets_property
WHERE L_SystemPrice >= 50000
  AND L_Zip IS NOT NULL
  AND L_Zip <> ''
GROUP BY L_Zip
HAVING AVG(L_SystemPrice) > 800000
ORDER BY avg_price DESC;

-- Finding: 288 ZIP codes average above $800,000, but 150 of them (52%) have only one listing, so many 
-- of these averages are not reliable. The highest is 92657 (Newport Coast) at $51,498,000 from 2 
-- listings. In 92253 (La Quinta), one $86,599,000 listing pulls the average up to $43,684,500.
-- Six values are not California ZIP codes (such as 0, with 14 listings, and 88888). Some of these 
-- may be the listings outside the U.S.

-- Q6: Export table combining Q1 and Q3 (cities with 5+ listings)
-- Saved as exports/week3_city_pricing.csv
SELECT L_City AS city,
       COUNT(*) AS total_listings,
       ROUND(AVG(L_SystemPrice), 0) AS avg_list_price,
       ROUND(AVG(CASE WHEN LM_Int2_3 >= 200
                      THEN L_SystemPrice / LM_Int2_3 END), 2) AS avg_price_per_sqft
FROM rets_property
WHERE L_SystemPrice >= 50000
  AND L_City IS NOT NULL
  AND L_City <> 'Other'
GROUP BY L_City
HAVING COUNT(*) >= 5
ORDER BY avg_list_price DESC;

-- Finding: 45 cities have 5 or more listings. Average list prices range from $204,690 (Clearlake 
-- Oaks) to $20,124,125 (Laguna Beach). The most affordable cities are mostly inland, including 
-- Clearlake, 29 Palms, Hemet, and Indio.

-- ============================================================
-- Week 3 Debugging Exercise
-- ============================================================

-- Q7: Which cities have an average price above $600k (min 5 listings)?
-- Fixed: moved AVG filter from WHERE to HAVING. WHERE runs before rows are grouped, so it cannot 
-- use AVG, and MySQL returned "Invalid use of group function". HAVING runs after grouping, so it can.
SELECT L_City,
       COUNT(*) AS total_listings,
       ROUND(AVG(L_SystemPrice), 0) AS avg_price
FROM rets_property
WHERE L_SystemPrice IS NOT NULL
GROUP BY L_City
HAVING COUNT(*) >= 5
   AND AVG(L_SystemPrice) > 600000
ORDER BY avg_price DESC;

-- ============================================================
-- Week 3 Open-Ended Challenge
-- Which 3 cities are the best opportunity for first-time buyers?
-- ============================================================

-- Q8: Which cities have the most starter homes, and what do they cost?
-- manufactured_homes is shown because they can be harder to finance
SELECT L_City,
       COUNT(*) AS starter_homes,
       ROUND(AVG(L_SystemPrice), 0) AS avg_price,
       ROUND(AVG(CASE WHEN LM_Int2_3 >= 200
                      THEN L_SystemPrice / LM_Int2_3 END), 2) AS avg_price_per_sqft,
       ROUND(AVG(L_Keyword2), 1) AS avg_bedrooms,
       SUM(CASE WHEN L_Type_ LIKE 'Manufactured%' THEN 1 ELSE 0 END) AS manufactured_homes
FROM rets_property
WHERE L_SystemPrice BETWEEN 50000 AND 600000
  AND L_Keyword2 BETWEEN 2 AND 4
  AND L_City IS NOT NULL
  AND L_City <> 'Other'
GROUP BY L_City
HAVING COUNT(*) >= 4
ORDER BY starter_homes DESC, avg_price ASC;

-- Q9: What share of each city's listings are starter homes?
SELECT L_City,
       COUNT(*) AS total_listings,
       SUM(CASE WHEN L_SystemPrice <= 600000
                 AND L_Keyword2 BETWEEN 2 AND 4 THEN 1 ELSE 0 END) AS starter_homes,
       ROUND(100.0 * SUM(CASE WHEN L_SystemPrice <= 600000
                               AND L_Keyword2 BETWEEN 2 AND 4 THEN 1 ELSE 0 END)
             / COUNT(*), 1) AS pct_starter_homes
FROM rets_property
WHERE L_SystemPrice >= 50000
  AND L_City IS NOT NULL
  AND L_City <> 'Other'
GROUP BY L_City
HAVING COUNT(*) >= 5
ORDER BY pct_starter_homes DESC
LIMIT 15;

-- Finding: Kelseyville, Lancaster, and Oroville offer the best mix:
-- - Kelseyville has the most starter homes (9), averaging $364,667, and every listing there qualifies.
-- - Lancaster has 7, averaging 3 bedrooms and $410,286, and 88% of its listings qualify.
-- - Oroville has 6, averaging $266,500, with the lowest price per sqft of the 14 cities compared ($180).
-- - Clearlake also has 7 at a lower price, but 5 are manufactured homes, which can be harder to finance.
