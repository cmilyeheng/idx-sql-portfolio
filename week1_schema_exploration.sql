-- ============================================================
-- IDX Exchange — Data Analyst Internship
-- Week 1: Schema Exploration
-- Tables: rets_property, rets_openhouse, california_sold
-- Author: Emily Cheng
-- ============================================================

-- Summary: How trustworthy is this data?
-- The data is usable, but it needs filtering first, and the open house and
-- city comparisons have limited coverage.

-- What I found:
-- - rets_property has 1,000 listings, all Active, with no duplicate IDs.
-- - california_sold has 98,552 sales and very few missing values.
-- - Only 22 of the 1,000 listings have a matching open house.

-- What needs to be filtered:
-- - 10 listings priced under $10,000 and 20 under 200 sqft.
-- - 4 sales with a future CloseDate (the latest is 2072-06-29).
-- - 34 sales rows with a repeated or missing ListingKey, once checked.
-- - Rows missing the price, city, bedrooms, or sqft being analyzed.

-- Data quality concerns:
-- - CloseDate is stored as text, not as a date.
-- - Valid sales only run from 2026-03-18 to 2026-09-17, about six months, so
--   seasonal patterns cannot be confirmed.
-- - 65% of cities in california_sold have no listings in rets_property.

-- ============================================================
-- Exercise 1.1: Discover What Tables Exist
-- ============================================================

-- Q1: What tables exist in the database?
SHOW TABLES;

-- Q2: How big is each table? (TABLE_ROWS is only an estimate)
SELECT TABLE_NAME,
       TABLE_ROWS,
       ROUND(DATA_LENGTH / 1024 / 1024, 2) AS size_mb
FROM information_schema.TABLES
WHERE TABLE_SCHEMA = 'rets'
ORDER BY TABLE_ROWS DESC;

-- Q3: Exactly how many rows does each table have?
SELECT 'rets_property' AS table_name,
       COUNT(*) AS exact_rows
FROM rets_property
UNION ALL
SELECT 'rets_openhouse',
       COUNT(*)
FROM rets_openhouse
UNION ALL
SELECT 'california_sold',
       COUNT(*)
FROM california_sold;

-- Finding: The database has 3 tables: california_sold (98,552 rows),
-- rets_openhouse (13,433 rows), and rets_property (1,000 rows).
-- TABLE_ROWS estimated only 657 rows for rets_property, so I used
-- COUNT(*) for exact counts.

-- ============================================================
-- Exercise 1.2: Understand a Table's Structure
-- ============================================================

-- Q4: What columns and data types does rets_property have?
DESCRIBE rets_property;

-- Q5: What columns and data types does rets_openhouse have?
DESCRIBE rets_openhouse;

-- Q6: Which rets_property columns allow NULLs, and how long can the text be?
SELECT COLUMN_NAME,
       DATA_TYPE,
       IS_NULLABLE,
       CHARACTER_MAXIMUM_LENGTH
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = 'rets'
  AND TABLE_NAME = 'rets_property'
ORDER BY ORDINAL_POSITION;

-- Finding: Most data types make sense, with a few issues to watch for:
-- - rets_property allows NULLs in price, city, beds, and sqft.
-- - L_DisplayId is not the primary key in rets_property, so I check it
--   for duplicates in Exercise 1.4.
-- - rets_openhouse is the cleanest: proper date/time types, few NULLs allowed.

-- ============================================================
-- Exercise 1.3: Profile Column Quality
-- ============================================================

-- Q7: Which key columns have missing data?
SELECT
       COUNT(*) AS total_rows,
       SUM(CASE WHEN L_SystemPrice IS NULL THEN 1 ELSE 0 END) AS price_nulls,
       SUM(CASE WHEN L_Keyword2 IS NULL THEN 1 ELSE 0 END) AS beds_nulls,
       SUM(CASE WHEN LM_Int2_3 IS NULL THEN 1 ELSE 0 END) AS sqft_nulls,
       SUM(CASE WHEN L_City IS NULL THEN 1 ELSE 0 END) AS city_nulls
FROM rets_property;

-- Q8: What values does L_Status actually contain?
SELECT L_Status,
       COUNT(*) AS total
FROM rets_property
GROUP BY L_Status
ORDER BY total DESC;

-- Q9: Are numeric columns within realistic ranges?
SELECT
       MIN(L_SystemPrice) AS min_price,
       MAX(L_SystemPrice) AS max_price,
       MIN(L_Keyword2) AS min_beds,
       MAX(L_Keyword2) AS max_beds,
       MIN(LM_Int2_3) AS min_sqft,
       MAX(LM_Int2_3) AS max_sqft
FROM rets_property
WHERE L_SystemPrice IS NOT NULL;

-- Finding: The data is mostly complete, but some values need filtering:
-- - Few NULLs: city (27), bedrooms (18), square footage (9), and price (0).
-- - All 1,000 listings are Active, with no Pending listings.
-- - Some values are unrealistic, such as a $98 price, 0 sqft, and 52 bedrooms.

-- ============================================================
-- Exercise 1.4: Check for Duplicates
-- ============================================================

-- Q10: Does rets_property contain duplicate L_DisplayIds?
SELECT COUNT(*) AS total_rows,
       COUNT(DISTINCT L_DisplayId) AS distinct_ids,
       COUNT(*) - COUNT(DISTINCT L_DisplayId) AS duplicates
FROM rets_property;

-- Q11: Which L_DisplayIds appear more than once?
SELECT L_DisplayId,
       COUNT(*) AS occurrences
FROM rets_property
GROUP BY L_DisplayId
HAVING COUNT(*) > 1
ORDER BY occurrences DESC;

-- Finding: No duplicates. All 1,000 rows have a unique L_DisplayId, so the
-- second query returns no rows and no cleanup is needed before joining.

-- ============================================================
-- Exercise 1.5: Cardinality Check Between Tables
-- ============================================================

-- Q12: How many open house rows exist per listing? (expect one-to-many)
SELECT
       COUNT(DISTINCT L_DisplayId) AS distinct_listings,
       COUNT(*) AS total_rows,
       ROUND(COUNT(*) * 1.0 / COUNT(DISTINCT L_DisplayId), 1) AS avg_rows_per_listing
FROM rets_openhouse;

-- Q13: How many rets_property listings have NO match in rets_openhouse?
SELECT COUNT(*) AS listings_without_openhouse
FROM rets_property p
WHERE NOT EXISTS (
    SELECT 1 FROM rets_openhouse o WHERE o.L_DisplayId = p.L_DisplayId
);

-- Finding: Each listing in rets_openhouse has exactly 1 row (13,433 rows,
-- 13,433 listings), not the one-to-many relationship I expected. Only 22 of
-- the 1,000 rets_property listings (2.2%) have a matching open house, so a
-- JOIN between these tables will return very few rows.

-- ============================================================
-- Exercise 1.6: Repeat for california_sold
-- ============================================================

-- Q14: What columns and data types does california_sold have?
DESCRIBE california_sold;

-- Q15: Which key columns have missing data, especially ClosePrice?
SELECT COUNT(*) AS total_rows,
       SUM(CASE WHEN ClosePrice IS NULL THEN 1 ELSE 0 END) AS close_price_nulls,
       SUM(CASE WHEN ListPrice IS NULL THEN 1 ELSE 0 END) AS list_price_nulls,
       SUM(CASE WHEN BedroomsTotal IS NULL THEN 1 ELSE 0 END) AS beds_nulls,
       SUM(CASE WHEN LivingArea IS NULL THEN 1 ELSE 0 END) AS sqft_nulls,
       SUM(CASE WHEN City IS NULL OR City = '' THEN 1 ELSE 0 END) AS city_missing,
       SUM(CASE WHEN CloseDate IS NULL OR CloseDate = '' THEN 1 ELSE 0 END) AS close_date_missing
FROM california_sold;

-- Q16: What date range do the sales cover? (CloseDate is text, so this also
-- counts values not in YYYY-MM-DD format)
SELECT MIN(CloseDate) AS earliest_sale,
       MAX(CloseDate) AS latest_sale,
       SUM(CASE WHEN CloseDate NOT LIKE '____-__-__%' THEN 1 ELSE 0 END) AS other_formats
FROM california_sold
WHERE CloseDate <> '';

-- Q17: Which cities in california_sold are not in rets_property?
SELECT DISTINCT City
FROM california_sold
WHERE City NOT IN (
    SELECT DISTINCT L_City FROM rets_property
    WHERE L_City IS NOT NULL
)
ORDER BY City
LIMIT 20;

-- Q18: How many cities and sales have no match in rets_property?
SELECT COUNT(DISTINCT s.City) AS sold_cities,
       COUNT(DISTINCT CASE WHEN p.L_City IS NULL THEN s.City END) AS cities_without_match,
       SUM(CASE WHEN p.L_City IS NULL THEN 1 ELSE 0 END) AS sales_without_match
FROM california_sold s
LEFT JOIN (
    SELECT DISTINCT L_City
    FROM rets_property
) p ON s.City = p.L_City;

-- Finding: california_sold is nearly complete, but needs some cleanup:
-- - Few missing values: ClosePrice (2), bedrooms (1), sqft (42), city (11).
-- - CloseDate is stored as text (VARCHAR), not DATE.
-- - CloseDate runs from 2026-03-18 to 2072-06-29. The latest date is in the
--   future, so it must be an error and needs filtering.
-- - 620 of 949 cities (65%) have no match in rets_property, covering 30,401
--   sales (31%). The 20 I reviewed look like gaps in the 1,000-listing
--   sample, not misspellings.

-- ============================================================
-- Week 1 Debugging Exercise
-- ============================================================

-- Q19: How many listings are missing a price?
-- Original (broken) condition: WHERE L_SystemPrice = NULL
SELECT COUNT(*) AS missing_prices
FROM rets_property
WHERE L_SystemPrice IS NULL;

-- Fixed: changed = NULL to IS NULL. NULL means "unknown", so comparing
-- anything to it with = is never true and the broken query always returns 0.
-- Here the correct answer is also 0, because no listings are missing a price
-- (see Exercise 1.3).

-- ============================================================
-- Week 1 Open-Ended Challenge
-- ============================================================

-- Q20: How many listings have suspicious values?
-- (Thresholds are judgment calls, not official rules)
SELECT COUNT(*) AS total_rows,
       SUM(CASE WHEN L_SystemPrice < 10000 THEN 1 ELSE 0 END) AS price_under_10k,
       SUM(CASE WHEN L_Keyword2 = 0 THEN 1 ELSE 0 END) AS zero_beds,
       SUM(CASE WHEN L_Keyword2 > 15 THEN 1 ELSE 0 END) AS over_15_beds,
       SUM(CASE WHEN LM_Int2_3 < 200 THEN 1 ELSE 0 END) AS sqft_under_200
FROM rets_property;

-- Q21: How many sales have a future close date, and what is the latest valid one?
SELECT SUM(CASE WHEN CloseDate > CURDATE() THEN 1 ELSE 0 END) AS future_dates,
       MAX(CASE WHEN CloseDate <= CURDATE() THEN CloseDate END) AS latest_valid_sale
FROM california_sold;

-- Q22: Does california_sold contain duplicate sales?
SELECT COUNT(*) AS total_rows,
       COUNT(DISTINCT ListingKey) AS distinct_keys,
       COUNT(*) - COUNT(DISTINCT ListingKey) AS extra_rows
FROM california_sold;

-- Q23: Does california_sold mix different kinds of transactions?
-- Rentals or land would distort average sale prices
SELECT PropertyType,
       COUNT(*) AS total,
       ROUND(AVG(ClosePrice), 0) AS avg_close_price
FROM california_sold
GROUP BY PropertyType
ORDER BY total DESC;

-- Finding: Only a small share of rows needs filtering:
-- - rets_property (1,000 rows): 10 prices under $10,000, 17 listings with
--   0 bedrooms, 4 with more than 15 bedrooms, and 20 under 200 sqft.
-- - california_sold: 4 sales have a future CloseDate. The latest valid sale
--   is 2026-09-17, so the data covers about six months.
-- - california_sold: 34 rows have a repeated or missing ListingKey and should
--   be checked before counting sales.
-- - Every sale is Residential, so rentals and land do not distort prices.	
