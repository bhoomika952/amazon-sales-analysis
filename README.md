# Amazon Sales SQL Analysis

SQL analysis of a Brazilian e-commerce dataset (the `amazon_brazil` schema), done as part of the NextLeap Data Analyst program. The business questions are framed as if Amazon India were planning its own expansion.

## Dataset

Tables: `customers`, `orders`, `order_items`, `payments`, `product` (PostgreSQL).

## What's covered

| Section | Topics |
|---|---|
| **Analysis I** | Payment-type averages and order share, price-range filtering, top sales months, category price spread, payment consistency (std. deviation), data-quality checks |
| **Analysis II** | Payment preference by order-value segment, category price ranges, repeat customers, customer typing with a temporary table, top revenue categories |
| **Analysis III** | Seasonal sales, above-average products, 2018 monthly revenue trend, loyalty segmentation, top 20 customers by average order value, cumulative product sales (recursive CTE), month-over-month growth by payment method |

## SQL techniques used

Aggregations · `CASE` segmentation · subqueries · CTEs · recursive CTEs · temporary tables · window functions (`RANK`, `LAG`) · date functions (`EXTRACT`, `DATE_TRUNC`, `TO_CHAR`)

## Files

- `amazon_sales_sql_analysis.sql`: all queries, each with its business question and expected output columns

## How to run

1. Load the dataset into PostgreSQL under the `amazon_brazil` schema.
2. Open `amazon_sales_sql_analysis.sql` in pgAdmin, DBeaver or `psql` and run the queries one at a time.
