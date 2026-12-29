# IDX Exchange — SQL Portfolio

SQL analysis of 98,552 California home sales, 1,000 active listings, and 13,433 open houses using MySQL and DBeaver.

**Author:** Emily Cheng

## What I Analyzed

- Data quality across three real estate tables, before drawing any conclusions
- Pricing trends across 341 cities with active listings
- Open house activity by city, day of the week, and start time
- Active list prices compared with past sale prices
- Competitive markets and buyer opportunities, using window functions and CTEs

## Key Findings

- **Most major markets are balanced or favor buyers.** Of 38 major cities, I labeled 9 competitive, 17 balanced, and 12 buyer opportunities. Los Angeles and San Diego both sell very close to asking price.
- **Piedmont sells furthest above asking.** Homes sold for 129.4% of list price on average, and 91.8% sold above asking.
- **The Bay Area is the most competitive region.** All 10 of the most competitive cities I ranked are there, led by Berkeley (128.7% of asking, 21 days on market).
- **Buyers have more leverage in resort areas.** In Palm Desert, Lake Arrowhead, and Big Bear Lake, homes sold for about 3% below asking and took 74 to 83 days to sell.
- **Weekends account for 93% of open houses.** Saturday is the most popular day (48%), and 1 PM is the most common weekend start time.
- **One listing can distort a city average.** Laguna Beach averages $9,042 per sqft, but about $4,352 without a single 432 sqft home listed at $18.1 million.

## Data Limitations

- Sales cover about six months (March 18 to September 17, 2026), so they cannot show yearly seasonal patterns.
- 99% of open houses fall between September 18 and 30, 2026.
- Only 22 of the 1,000 active listings match an open house, so city-level open house results are limited.
- I filtered out likely errors, such as sale dates in the future and list prices that look like monthly rents. Each file explains its filters.

## Tools Used

- MySQL 8.0 (via Docker)
- DBeaver Community Edition
- GitHub

## How to Run

The data belongs to IDX Exchange and is not included in this repository. With the tables loaded:

1. Start the MySQL container: `docker start idx-mysql-local`
2. Open DBeaver and connect to the `rets` database on `localhost:3306`
3. Open any `.sql` file in the DBeaver SQL Editor
4. Press Cmd+Enter (Mac) or Ctrl+Enter (Windows) to run a query

## Repository Structure

| File | What it covers |
|---|---|
| `week0_setup.sql` | Environment setup check |
| `week1_schema_exploration.sql` | Data quality and schema discovery |
| `week2_queries.sql` | SELECT, WHERE, ORDER BY |
| `week3_queries.sql` | Aggregations and GROUP BY |
| `week4_queries.sql` | JOINs across two tables |
| `week5_queries.sql` | Subqueries and CTEs |
| `week6_queries.sql` | Window functions |
| `week7_final.sql` | Final investor summary using all three tables |
| `exports/` | CSV exports from DBeaver |
