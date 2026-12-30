-- Active: 1797228890983@@localhost@3306@olist_analytics
CREATE TABLE IF NOT EXISTS dim_orders (
    order_id VARCHAR(50) PRIMARY KEY,
    customer_id VARCHAR(50),
    order_status VARCHAR(20),
    order_purchase_timestamp TIMESTAMP,
    order_approved_at TIMESTAMP,
    order_delivered_carrier_date TIMESTAMP,
    order_delivered_customer_date TIMESTAMP,
    order_estimated_delivery_date TIMESTAMP
);

CREATE TABLE IF NOT EXISTS dim_customers (
    customer_id VARCHAR(50) PRIMARY KEY,
    customer_unique_id VARCHAR(50),
    customer_zip_code_prefix VARCHAR(10),
    customer_city VARCHAR(100),
    customer_state VARCHAR(2)
);

CREATE TABLE IF NOT EXISTS dim_products (
    product_id VARCHAR(50) PRIMARY KEY,
    product_category_name VARCHAR(100),
    product_category_name_english VARCHAR(100),
    product_weight_g DECIMAL(10, 2)
);

CREATE TABLE IF NOT EXISTS dim_sellers (
    seller_id VARCHAR(50) PRIMARY KEY,
    seller_zip_code_prefix VARCHAR(10),
    seller_city VARCHAR(100),
    seller_state VARCHAR(2)
);

CREATE TABLE IF NOT EXISTS fact_order_items (
    order_id VARCHAR(50),
    order_item_id INT,
    product_id VARCHAR(50),
    seller_id VARCHAR(50),
    shipping_limit_date TIMESTAMP,
    price DECIMAL(10, 2),
    freight_value DECIMAL(10,2),
    PRIMARY KEY(order_id, order_item_id)
);

CREATE TABLE IF NOT EXISTS fact_order_payments (
    order_id VARCHAR(50),
    payment_sequential INT,
    payment_type VARCHAR(20),
    payment_installments INT, 
    payment_value DECIMAL(10,2),
    PRIMARY KEY(order_id, payment_sequential)
);

CREATE TABLE IF NOT EXISTS fact_order_reviews(
    review_id VARCHAR(50),
    order_id VARCHAR(50),
    review_score INT,
    review_comment_title VARCHAR(100),
    review_comment_message TEXT,
    review_creation_date TIMESTAMP,
    review_answer_timestamp TIMESTAMP,
    PRIMARY KEY(review_id, order_id)
);

CREATE TABLE IF NOT EXISTS dim_geolocations(
    geolocation_zip_code_prefix VARCHAR(10),
    geolocation_lat DECIMAL(10, 6),
    geolocation_lng DECIMAL(10, 6),
    geolocation_city VARCHAR(100),
    geolocation_state VARCHAR(2)
);

SHOW TABLES;

SET SESSION sql_mode = '';
INSERT INTO dim_orders 
    (order_id, 
    customer_id,
    order_status, 
    order_purchase_timestamp, 
    order_approved_at,
    order_delivered_carrier_date, 
    order_delivered_customer_date, 
    order_estimated_delivery_date)
SELECT 
    order_id, 
    customer_id,
    order_status, 
    NULLIF(order_purchase_timestamp, '0000-00-00 00:00:00') AS order_purchase_timestamp,
    NULLIF(order_approved_at, '0000-00-00 00:00:00') AS order_approved_at,
    NULLIF(order_delivered_carrier_date, '0000-00-00 00:00:00') AS order_delivered_carrier_date,
    NULLIF(order_delivered_customer_date, '0000-00-00 00:00:00') AS order_delivered_customer_date,
    NULLIF(order_estimated_delivery_date, '0000-00-00 00:00:00') AS order_estimated_delivery_date
FROM orders;

INSERT IGNORE INTO dim_customers 
( customer_id,
customer_unique_id,
customer_zip_code_prefix,
customer_city,
customer_state)
SELECT 
customer_id,
customer_unique_id,
customer_zip_code_prefix,
customer_city,
customer_state
FROM customers;

INSERT IGNORE INTO dim_products 
( product_id,
category_english,
category_portuguese,
product_weight_g)
SELECT 
p.product_id,
e.product_category_name_english,
p.product_category_name,
product_weight_g
FROM products p 
LEFT JOIN product_category_name_translation e 
ON p.product_category_name = e.product_category_name;


DESCRIBE dim_products;

INSERT IGNORE INTO dim_sellers 
( seller_id,
seller_zip_code_prefix,
seller_city,
seller_state)
SELECT
    seller_id,  
    seller_zip_code_prefix,
    seller_city,
    seller_state
FROM sellers;

INSERT IGNORE INTO dim_geolocations
( geolocation_zip_code_prefix,
geolocation_lat,
geolocation_city,
geolocation_state
)
SELECT

    geolocation_zip_code_prefix,
    geolocation_lat,
    geolocation_city,
    geolocation_state
FROM geolocation;

INSERT IGNORE INTO fact_order_items
( order_id,
order_item_id,
product_id,
seller_id,
price,
freight_value)
SELECT
    order_id,
    order_item_id,
    product_id,
    seller_id,
    price,
    freight_value
FROM order_items;

describe fact_order_items;

INSERT IGNORE INTO fact_order_payments
( order_id,
payment_sequential,
payment_type,
payment_installments,
payment_value
)
SELECT 

    order_id,
    payment_sequential,
    payment_type,
    payment_installments,
    payment_value
FROM order_payments;

insert ignore into fact_order_reviews
( review_id,
order_id,
review_score,
review_comment_title,
review_comment_message,
review_creation_date,
review_answer_timestamp)
SELECT
    review_id,
    order_id,
    review_score,
    review_comment_title,
    review_comment_message,
    review_creation_date,
    review_answer_timestamp
FROM order_reviews;

SET SESSION sql_mode = 'STRICT_TRANS_TABLES,NO_ENGINE_SUBSTITUTION';

UPDATE fact_order_items
SET total_item_value = price + freight_value;

SELECT 'dim_orders' AS Sales, COUNT(*) AS row_count FROM dim_orders
UNION ALL
SELECT 'dim_customers', COUNT(*) FROM dim_customers
UNION ALL
SELECT 'dim_products', COUNT(*) FROM dim_products
UNION ALL
SELECT 'dim_sellers', COUNT(*) FROM dim_sellers
UNION ALL
SELECT 'dim_geolocations', COUNT(*) FROM dim_geolocations
UNION ALL
SELECT 'fact_order_items', COUNT(*) FROM fact_order_items
UNION ALL
SELECT 'fact_order_payments', COUNT(*) FROM fact_order_payments
UNION ALL
SELECT 'fact_order_reviews', COUNT(*) FROM fact_order_reviews;

SELECT COUNT(*) FROM geolocation;
