-- =====================================================================
-- Amazon Sales SQL Analysis (Brazilian e-commerce dataset)
-- Schema: amazon_brazil | Database: PostgreSQL
-- =====================================================================


-- =====================================================================
-- ANALYSIS I
-- =====================================================================

-- Q1) Average payment value per payment type, rounded to an integer,
--     sorted in ascending order.
-- Output: payment_type, rounded_avg_payment
SELECT
    payment_type,
    ROUND(AVG(payment_value))::INT AS rounded_avg_payment
FROM amazon_brazil.payments
GROUP BY payment_type
ORDER BY rounded_avg_payment ASC;


-- Q2) Percentage of total orders for each payment type, rounded to one
--     decimal place, in descending order.
-- Output: payment_type, percentage_orders
SELECT
    payment_type,
    ROUND(100.0 * COUNT(DISTINCT order_id)
          / (SELECT COUNT(DISTINCT order_id) FROM amazon_brazil.payments), 1) AS percentage_orders
FROM amazon_brazil.payments
GROUP BY payment_type
ORDER BY percentage_orders DESC;


-- Q3) Products priced between 100 and 500 BRL containing 'smart',
--     sorted by price in descending order.
--     Note: the product table has no product-name column, so the
--     category name is used for the text match.
-- Output: product_id, price
SELECT DISTINCT
    p.product_id,
    oi.price
FROM amazon_brazil.product AS p
JOIN amazon_brazil.order_items AS oi
    ON oi.product_id = p.product_id
WHERE oi.price BETWEEN 100 AND 500
  AND p.product_category_name ILIKE '%smart%'
ORDER BY oi.price DESC;


-- Q4) Top 3 months with the highest total sales value, rounded to the
--     nearest integer.
-- Output: month, total_sales
SELECT
    EXTRACT(MONTH FROM o.order_purchase_timestamp) AS month,
    ROUND(SUM(oi.price)) AS total_sales
FROM amazon_brazil.orders AS o
JOIN amazon_brazil.order_items AS oi
    ON oi.order_id = o.order_id
GROUP BY EXTRACT(MONTH FROM o.order_purchase_timestamp)
ORDER BY total_sales DESC
LIMIT 3;


-- Q5) Categories where max price - min price is greater than 500 BRL.
-- Output: product_category_name, price_difference
SELECT
    p.product_category_name,
    MAX(oi.price) - MIN(oi.price) AS price_difference
FROM amazon_brazil.product AS p
JOIN amazon_brazil.order_items AS oi
    ON oi.product_id = p.product_id
GROUP BY p.product_category_name
HAVING MAX(oi.price) - MIN(oi.price) > 500
ORDER BY price_difference DESC;


-- Q6) Payment types with the most consistent transaction amounts,
--     smallest standard deviation first.
-- Output: payment_type, std_deviation
SELECT
    payment_type,
    ROUND(STDDEV(payment_value), 2) AS std_deviation
FROM amazon_brazil.payments
GROUP BY payment_type
ORDER BY std_deviation ASC;


-- Q7) Products whose category name is missing or only one character.
-- Output: product_id, product_category_name
SELECT
    product_id,
    product_category_name
FROM amazon_brazil.product
WHERE product_category_name IS NULL
   OR LENGTH(TRIM(product_category_name)) = 1;


-- =====================================================================
-- ANALYSIS II
-- =====================================================================

-- Q1) Payment-type popularity across order value segments:
--     Low (< 200 BRL), Medium (200-1000 BRL), High (> 1000 BRL).
-- Output: order_value_segment, payment_type, count
WITH order_totals AS (
    SELECT
        order_id,
        SUM(payment_value) AS total_order_value
    FROM amazon_brazil.payments
    GROUP BY order_id
),
order_segments AS (
    SELECT
        order_id,
        CASE
            WHEN total_order_value < 200 THEN 'Low'
            WHEN total_order_value BETWEEN 200 AND 1000 THEN 'Medium'
            ELSE 'High'
        END AS order_value_segment
    FROM order_totals
)
SELECT
    os.order_value_segment,
    p.payment_type,
    COUNT(*) AS count
FROM amazon_brazil.payments AS p
JOIN order_segments AS os
    ON os.order_id = p.order_id
GROUP BY os.order_value_segment, p.payment_type
ORDER BY count DESC;


-- Q2) Minimum, maximum and average price per category, in descending
--     order of average price.
-- Output: product_category_name, min_price, max_price, avg_price
SELECT
    p.product_category_name,
    MIN(oi.price) AS min_price,
    MAX(oi.price) AS max_price,
    ROUND(AVG(oi.price), 2) AS avg_price
FROM amazon_brazil.product AS p
JOIN amazon_brazil.order_items AS oi
    ON oi.product_id = p.product_id
GROUP BY p.product_category_name
ORDER BY avg_price DESC;


-- Q3) Customers with more than one order.
-- Output: customer_unique_id, total_orders
SELECT
    c.customer_unique_id,
    COUNT(o.order_id) AS total_orders
FROM amazon_brazil.customers AS c
JOIN amazon_brazil.orders AS o
    ON o.customer_id = c.customer_id
GROUP BY c.customer_unique_id
HAVING COUNT(o.order_id) > 1
ORDER BY total_orders DESC;


-- Q4) Customer types using a temporary table:
--     'New' = 1 order, 'Returning' = 2-4 orders, 'Loyal' = more than 4.
-- Output: customer_unique_id, customer_type
DROP TABLE IF EXISTS customer_categories;

CREATE TEMP TABLE customer_categories AS
SELECT
    c.customer_unique_id,
    COUNT(o.order_id) AS order_count,
    CASE
        WHEN COUNT(o.order_id) = 1 THEN 'New'
        WHEN COUNT(o.order_id) BETWEEN 2 AND 4 THEN 'Returning'
        ELSE 'Loyal'
    END AS customer_type
FROM amazon_brazil.customers AS c
JOIN amazon_brazil.orders AS o
    ON o.customer_id = c.customer_id
GROUP BY c.customer_unique_id;

SELECT DISTINCT
    c.customer_unique_id,
    cc.customer_type
FROM amazon_brazil.customers AS c
JOIN customer_categories AS cc
    ON cc.customer_unique_id = c.customer_unique_id
ORDER BY cc.customer_type, c.customer_unique_id;


-- Q5) Top 5 product categories by total revenue.
-- Output: product_category_name, total_revenue
SELECT
    p.product_category_name,
    ROUND(SUM(oi.price), 2) AS total_revenue
FROM amazon_brazil.product AS p
JOIN amazon_brazil.order_items AS oi
    ON oi.product_id = p.product_id
JOIN amazon_brazil.orders AS o
    ON o.order_id = oi.order_id
WHERE o.order_status = 'delivered'
GROUP BY p.product_category_name
ORDER BY total_revenue DESC
LIMIT 5;


-- =====================================================================
-- ANALYSIS III
-- =====================================================================

-- Q1) Total sales per season using a subquery.
--     Spring = Mar-May, Summer = Jun-Aug, Autumn = Sep-Nov, Winter = rest.
-- Output: season, total_sales
SELECT
    s.season,
    ROUND(SUM(oi.price), 2) AS total_sales
FROM amazon_brazil.order_items AS oi
JOIN (
    SELECT
        order_id,
        CASE
            WHEN EXTRACT(MONTH FROM order_purchase_timestamp) BETWEEN 3 AND 5  THEN 'Spring'
            WHEN EXTRACT(MONTH FROM order_purchase_timestamp) BETWEEN 6 AND 8  THEN 'Summer'
            WHEN EXTRACT(MONTH FROM order_purchase_timestamp) BETWEEN 9 AND 11 THEN 'Autumn'
            ELSE 'Winter'
        END AS season
    FROM amazon_brazil.orders
) AS s
    ON s.order_id = oi.order_id
GROUP BY s.season
ORDER BY total_sales DESC;


-- Q2) Products with total quantity sold above the average quantity.
--     (Each row in order_items is one unit sold.)
-- Output: product_id, total_quantity_sold
SELECT
    product_id,
    COUNT(*) AS total_quantity_sold
FROM amazon_brazil.order_items
GROUP BY product_id
HAVING COUNT(*) > (
    SELECT AVG(product_total)
    FROM (
        SELECT product_id, COUNT(*) AS product_total
        FROM amazon_brazil.order_items
        GROUP BY product_id
    ) AS product_totals
)
ORDER BY total_quantity_sold DESC;


-- Q3) Monthly revenue for 2018 (exported to Excel for a line chart).
-- Output: month, total_revenue
SELECT
    TO_CHAR(DATE_TRUNC('month', o.order_purchase_timestamp), 'Mon') AS month,
    ROUND(SUM(p.payment_value), 2) AS total_revenue
FROM amazon_brazil.orders AS o
JOIN amazon_brazil.payments AS p
    ON p.order_id = o.order_id
WHERE EXTRACT(YEAR FROM o.order_purchase_timestamp) = 2018
GROUP BY DATE_TRUNC('month', o.order_purchase_timestamp)
ORDER BY DATE_TRUNC('month', o.order_purchase_timestamp);


-- Q4) Loyalty segmentation using a CTE:
--     'Occasional' = 1-2 orders, 'Regular' = 3-5, 'Loyal' = more than 5.
--     (Exported to Excel for a pie chart.)
-- Output: customer_type, count
WITH customer_orders AS (
    SELECT
        c.customer_unique_id,
        COUNT(o.order_id) AS order_count
    FROM amazon_brazil.customers AS c
    JOIN amazon_brazil.orders AS o
        ON o.customer_id = c.customer_id
    GROUP BY c.customer_unique_id
),
segments AS (
    SELECT
        customer_unique_id,
        CASE
            WHEN order_count BETWEEN 1 AND 2 THEN 'Occasional'
            WHEN order_count BETWEEN 3 AND 5 THEN 'Regular'
            ELSE 'Loyal'
        END AS customer_type
    FROM customer_orders
)
SELECT
    customer_type,
    COUNT(*) AS count
FROM segments
GROUP BY customer_type
ORDER BY count DESC;


-- Q5) Top 20 customers ranked by average order value.
-- Output: customer_id, avg_order_value, customer_rank
WITH order_values AS (
    SELECT
        o.customer_id,
        o.order_id,
        SUM(p.payment_value) AS order_value
    FROM amazon_brazil.orders AS o
    JOIN amazon_brazil.payments AS p
        ON p.order_id = o.order_id
    GROUP BY o.customer_id, o.order_id
),
ranked AS (
    SELECT
        customer_id,
        ROUND(AVG(order_value), 2) AS avg_order_value,
        RANK() OVER (ORDER BY AVG(order_value) DESC) AS customer_rank
    FROM order_values
    GROUP BY customer_id
)
SELECT customer_id, avg_order_value, customer_rank
FROM ranked
WHERE customer_rank <= 20
ORDER BY customer_rank;


-- Q6) Monthly cumulative sales per product from its first sale month,
--     using a recursive CTE.
-- Output: product_id, sale_month, total_sales
WITH RECURSIVE monthly_sales AS (
    SELECT
        oi.product_id,
        DATE_TRUNC('month', o.order_purchase_timestamp)::DATE AS sale_month,
        SUM(oi.price) AS monthly_sales
    FROM amazon_brazil.order_items AS oi
    JOIN amazon_brazil.orders AS o
        ON o.order_id = oi.order_id
    GROUP BY oi.product_id, DATE_TRUNC('month', o.order_purchase_timestamp)::DATE
),
product_span AS (
    SELECT
        product_id,
        MIN(sale_month) AS first_month,
        MAX(sale_month) AS last_month
    FROM monthly_sales
    GROUP BY product_id
),
cumulative AS (
    -- Anchor: first month of sales for each product
    SELECT
        ps.product_id,
        ps.first_month AS sale_month,
        ms.monthly_sales AS total_sales,
        ps.last_month
    FROM product_span AS ps
    JOIN monthly_sales AS ms
        ON ms.product_id = ps.product_id
       AND ms.sale_month = ps.first_month

    UNION ALL

    -- Recursive step: add the next month's sales (0 if none)
    SELECT
        c.product_id,
        (c.sale_month + INTERVAL '1 month')::DATE AS sale_month,
        c.total_sales + COALESCE(ms.monthly_sales, 0) AS total_sales,
        c.last_month
    FROM cumulative AS c
    LEFT JOIN monthly_sales AS ms
        ON ms.product_id = c.product_id
       AND ms.sale_month = (c.sale_month + INTERVAL '1 month')::DATE
    WHERE c.sale_month < c.last_month
)
SELECT product_id, sale_month, total_sales
FROM cumulative
ORDER BY product_id, sale_month;


-- Q7) Monthly sales per payment method in 2018 and month-over-month
--     percentage change.
-- Output: payment_type, sale_month, monthly_total, monthly_change
WITH monthly AS (
    SELECT
        p.payment_type,
        EXTRACT(MONTH FROM o.order_purchase_timestamp) AS sale_month,
        SUM(p.payment_value) AS monthly_total
    FROM amazon_brazil.payments AS p
    JOIN amazon_brazil.orders AS o
        ON o.order_id = p.order_id
    WHERE EXTRACT(YEAR FROM o.order_purchase_timestamp) = 2018
    GROUP BY p.payment_type, EXTRACT(MONTH FROM o.order_purchase_timestamp)
)
SELECT
    payment_type,
    sale_month,
    ROUND(monthly_total, 2) AS monthly_total,
    ROUND(
        100.0 * (monthly_total - LAG(monthly_total) OVER w)
        / NULLIF(LAG(monthly_total) OVER w, 0), 2
    ) AS monthly_change
FROM monthly
WINDOW w AS (PARTITION BY payment_type ORDER BY sale_month)
ORDER BY payment_type, sale_month;
