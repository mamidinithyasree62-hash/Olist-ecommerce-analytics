/*
=========================================================
Project: Olist E-Commerce Analytics (MySQL -> Power BI)
File:    02_datacleaning_setup.sql
Purpose: Clean raw tables and build Star Schema tables
=========================================================
*/
USE olist_analytics;

-- 1. Clean Dimension: Customers
DROP TABLE IF EXISTS dim_customers;
CREATE TABLE dim_customers (
    customer_id VARCHAR(50) PRIMARY KEY,
    customer_unique_id VARCHAR(50),
    customer_zip_code_prefix VARCHAR(10),
    customer_city VARCHAR(100),
    customer_state VARCHAR(10)
);

INSERT INTO dim_customers
SELECT DISTINCT
    TRIM(customer_id),
    TRIM(customer_unique_id),
    LPAD(TRIM(customer_zip_code_prefix), 5, '0'),
    UPPER(TRIM(COALESCE(customer_city, 'UNKNOWN'))),
    UPPER(TRIM(COALESCE(customer_state, 'UNKNOWN')))
FROM customers
WHERE customer_id IS NOT NULL;

-- 2. Clean Dimension: Products (with English category names)
DROP TABLE IF EXISTS dim_products;
CREATE TABLE dim_products (
    product_id VARCHAR(50) PRIMARY KEY,
    category_portuguese VARCHAR(100),
    category_english VARCHAR(100),
    product_weight_g DECIMAL(10, 2)
);

INSERT INTO dim_products
SELECT DISTINCT
    TRIM(p.product_id),
    COALESCE(NULLIF(TRIM(p.product_category_name), ''), 'unknown'),
    COALESCE(
        NULLIF(TRIM(t.product_category_name_english), ''),
        NULLIF(TRIM(p.product_category_name), ''),
        'unknown'
    ),
    p.product_weight_g
FROM products p
LEFT JOIN product_category_name_translation t
    ON TRIM(p.product_category_name) = TRIM(t.product_category_name)
WHERE p.product_id IS NOT NULL;

-- 3. Clean Dimension: Sellers
DROP TABLE IF EXISTS dim_sellers;
CREATE TABLE dim_sellers (
    seller_id VARCHAR(50) PRIMARY KEY,
    seller_zip_code_prefix VARCHAR(10),
    seller_city VARCHAR(100),
    seller_state VARCHAR(10)
);

INSERT INTO dim_sellers
SELECT DISTINCT
    TRIM(seller_id),
    LPAD(TRIM(seller_zip_code_prefix), 5, '0'),
    UPPER(TRIM(COALESCE(seller_city, 'UNKNOWN'))),
    UPPER(TRIM(COALESCE(seller_state, 'UNKNOWN')))
FROM sellers
WHERE seller_id IS NOT NULL;

-- 4. Clean Fact Table: Orders (with delivery metrics)
DROP TABLE IF EXISTS fact_orders;
CREATE TABLE fact_orders (
    order_id VARCHAR(50) PRIMARY KEY,
    customer_id VARCHAR(50),
    order_status VARCHAR(30),
    order_purchase_date DATE,
    order_delivered_date DATE,
    order_estimated_date DATE,
    delivery_days INT,
    delivery_status VARCHAR(20),
    INDEX idx_purchase_date (order_purchase_date),
    INDEX idx_customer_id (customer_id)
);

INSERT INTO fact_orders
SELECT
    TRIM(order_id),
    TRIM(customer_id),
    LOWER(TRIM(order_status)),
    DATE(order_purchase_timestamp),
    DATE(order_delivered_customer_date),
    DATE(order_estimated_delivery_date),
    DATEDIFF(order_delivered_customer_date, order_purchase_timestamp) AS delivery_days,
    CASE
        WHEN order_status <> 'delivered' OR order_delivered_customer_date IS NULL THEN 'Not Delivered'
        WHEN DATE(order_delivered_customer_date) <= DATE(order_estimated_delivery_date) THEN 'On-Time'
        ELSE 'Delayed'
    END AS delivery_status
FROM orders
WHERE order_id IS NOT NULL;

-- 5. Clean Fact Table: Order Items (Revenue Grain)
DROP TABLE IF EXISTS fact_order_items;
CREATE TABLE fact_order_items (
    order_id VARCHAR(50),
    order_item_id INT,
    product_id VARCHAR(50),
    seller_id VARCHAR(50),
    price DECIMAL(10, 2),
    freight_value DECIMAL(10, 2),
    total_item_value DECIMAL(10, 2),
    PRIMARY KEY (order_id, order_item_id),
    INDEX idx_product_id (product_id),
    INDEX idx_seller_id (seller_id)
);

INSERT INTO fact_order_items
SELECT
    TRIM(order_id),
    order_item_id,
    TRIM(product_id),
    TRIM(seller_id),
    ROUND(price, 2),
    ROUND(freight_value, 2),
    ROUND(price + freight_value, 2) AS total_item_value
FROM order_items
WHERE order_id IS NOT NULL
  AND price >= 0;