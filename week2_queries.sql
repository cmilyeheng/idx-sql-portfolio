-- ============================================================
-- IDX Exchange — Data Analyst Internship
-- Week 2: SELECT, WHERE & ORDER BY
-- Tables: rets_property
-- Author: Emily Cheng
-- ============================================================

-- Summary: Where are the most affordable options? (Open-Ended Challenge)
-- I looked at affordability three ways: lowest price, lowest price per bedroom, and the number of 
-- homes under $500,000 in each city. I recommend the third for a buyer's guide, because it points 
-- buyers to areas with several options instead of single listings that may sell quickly. The best 
-- places to start are Kelseyville, Hemet, and 29 Palms. Clearlake is also strong, since it appears 
-- in all three lists. This is based on a 1,000-listing sample, so the counts are small.

-- ============================================================
-- Exercise 2.1: Select Specific Columns
-- ============================================================

-- Preview key listing details
SELECT L_DisplayId,
       L_Address,
       L_City,
       L_SystemPrice,
       L_Keyword2,
       LM_Dec_3
FROM rets_property
LIMIT 20;

-- ============================================================
-- Exercise 2.2: Filtering with WHERE
-- ============================================================

-- Properties in a specific city
SELECT L_DisplayId,
       L_Address,
       L_SystemPrice,
       L_Keyword2
FROM rets_property
WHERE L_City = 'Irvine'
LIMIT 20;

-- 3+ bedroom homes under $700k
SELECT L_Address,
       L_City,
       L_SystemPrice,
       L_Keyword2
FROM rets_property
WHERE L_Keyword2 >= 3
  AND L_SystemPrice < 700000
ORDER BY L_SystemPrice ASC;

-- ============================================================
-- Exercise 2.3: BETWEEN and LIKE
-- ============================================================

-- Properties between $400k and $600k
SELECT L_Address,
       L_City,
       L_SystemPrice
FROM rets_property
WHERE L_SystemPrice BETWEEN 400000 AND 600000
ORDER BY L_SystemPrice;

-- Cities starting with 'San'
SELECT DISTINCT L_City
FROM rets_property
WHERE L_City LIKE 'San%';

-- ============================================================
-- Exercise 2.4: NULL Handling
-- ============================================================

-- Listings missing square footage
SELECT L_DisplayId,
       L_Address,
       L_City
FROM rets_property
WHERE LM_Int2_3 IS NULL;

-- Listings with square footage, largest first
SELECT L_DisplayId,
       L_Address,
       L_City,
       LM_Int2_3
FROM rets_property
WHERE LM_Int2_3 IS NOT NULL
ORDER BY LM_Int2_3 DESC
LIMIT 10;

-- ============================================================
-- Week 2 Deliverables
-- ============================================================

-- Q1: How many total listings are in rets_property?
SELECT COUNT(*) AS total_listings
FROM rets_property;

-- Finding: rets_property has 1,000 listings, matching the count from Week 1.

-- Q2: Top 10 most expensive listings (address, city, price)
SELECT L_Address,
       L_City,
       L_SystemPrice
FROM rets_property
ORDER BY L_SystemPrice DESC
LIMIT 10;

-- Finding: The 10 most expensive listings range from $44,808,000 to $97,053,000. Los Angeles has
-- 3 of them, including the top two.

-- Q3: All listings with 4+ bedrooms
SELECT L_DisplayId,
       L_Address,
       L_City,
       L_SystemPrice,
       L_Keyword2 AS bedrooms
FROM rets_property
WHERE L_Keyword2 >= 4
ORDER BY L_Keyword2 DESC;

-- Finding: 397 of the 1,000 listings (39.7%) have 4 or more bedrooms, and about half of those 
-- (200) have exactly 4. Only 12 have 10 or more, topped by a 52-bedroom property in Santa Ynez.

-- Q4: All listings in a ZIP code of your choosing (92352)
SELECT L_DisplayId,
       L_Address,
       L_City,
       L_Zip,
       L_SystemPrice
FROM rets_property
WHERE L_Zip LIKE '92352%'
ORDER BY L_SystemPrice;

-- Finding: ZIP code 92352 (Lake Arrowhead) has 11 listings, priced from $336,000 to $2,420,000. 
-- Seven of them are under $1M, and the middle price is $920,000.

-- Q5: Properties over 3,000 sqft under $1M
SELECT L_Address,
       L_City,
       L_SystemPrice,
       LM_Int2_3 AS sqft
FROM rets_property
WHERE LM_Int2_3 > 3000
  AND L_SystemPrice < 1000000
ORDER BY L_SystemPrice;

-- Finding: 22 listings are over 3,000 sqft and under $1M. One of them (9 Betty Lane in Atherton,
-- $16,410) looks like a monthly rent, leaving 21 priced from $326,000 to $956,000. The largest 
-- is 7,500 sqft in Newberry Springs for $874,000.

-- Q6: Every distinct city - no duplicates
SELECT DISTINCT L_City
FROM rets_property
WHERE L_City IS NOT NULL
ORDER BY L_City;

-- Finding: There are 341 distinct cities, averaging about 3 listings each. City names are not fully 
-- consistent: Los Angeles neighborhoods such as Encino and North Hollywood are listed as separate 
-- cities, and two entries, Las Vegas and "Other", are not California cities.

-- ============================================================
-- Week 2 Debugging Exercise
-- ============================================================

-- Q7: What are the 10 cheapest listings in Irvine with a valid price?
-- Fix 1: put quotes around 'Irvine'. Without them, MySQL reads Irvine as a column name and returns 
-- an "Unknown column" error.
-- Fix 2: changed LIMIT '10' to LIMIT 10, because LIMIT needs a plain integer.
SELECT L_Address,
       L_City,
       L_SystemPrice
FROM rets_property
WHERE L_City = 'Irvine'
  AND L_SystemPrice IS NOT NULL
ORDER BY L_SystemPrice ASC
LIMIT 10;

-- ============================================================
-- Week 2 Open-Ended Challenge
-- Where are the most affordable options for a buyer's guide?
-- ============================================================

-- Prices under $50,000 are left out because some look like monthly rents, such
-- as $16,410 for a 4-bedroom home in Atherton. Listings with 0 bedrooms are
-- left out because Week 1 flagged them as suspicious.

-- Q8: Lowest price: what are the 20 cheapest homes?
SELECT L_Address,
       L_City,
       L_Type_ AS property_type,
       L_SystemPrice,
       L_Keyword2 AS bedrooms,
       LM_Int2_3 AS sqft
FROM rets_property
WHERE L_SystemPrice >= 50000
  AND L_Keyword2 >= 1
ORDER BY L_SystemPrice ASC
LIMIT 20;

-- Q9: Best value: which homes with 3+ bedrooms cost the least per bedroom?
SELECT L_Address,
       L_City,
       L_Type_ AS property_type,
       L_SystemPrice,
       L_Keyword2 AS bedrooms,
       ROUND(L_SystemPrice / L_Keyword2, 0) AS price_per_bedroom
FROM rets_property
WHERE L_SystemPrice >= 50000
  AND L_Keyword2 >= 3
ORDER BY price_per_bedroom ASC
LIMIT 20;

-- Q10: Most choice: which cities have the most homes under $500,000?
SELECT L_City,
       COUNT(*) AS homes_under_500k
FROM rets_property
WHERE L_SystemPrice BETWEEN 50000 AND 499999
  AND L_Keyword2 >= 1
  AND L_City IS NOT NULL
GROUP BY L_City
ORDER BY homes_under_500k DESC
LIMIT 10;

-- Finding: Affordable homes are mostly inland and rural:
-- - Lowest price: the 20 cheapest run from $63,391 to $169,000, but 11 are manufactured homes and most have only 1 or 2 bedrooms.
-- - Best value: 3+ bedroom homes start at about $32,000 per bedroom, though that one (Ritz Carlton Highlands, Truckee) looks too cheap to be a full sale.
-- - Most choice: Kelseyville and Hemet have the most homes under $500,000 (9 each), followed by 29 Palms (8).
-- - Clearlake, Clearlake Oaks, and 29 Palms appear in all three lists.
