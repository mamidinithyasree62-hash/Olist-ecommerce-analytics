CREATE OR REPLACE VIEW vw_geolocation_unique AS
SELECT
    geolocation_zip_code_prefix,
    ROUND(avg(geolocation_lat), 6) AS avg_lat,
    MAX(geolocation_city) AS city,
    MAX(geolocation_state) AS state
FROM dim_geolocations
GROUP BY
    geolocation_zip_code_prefix;

/* Monthly revenue and order volume */
SELECT
    DATE_FORMAT(
        o.order_purchase_timestamp,
        '%Y-%m'
    ) as order_month,
    COUNT(DISTINCT o.order_id) AS total_orders,
    ROUND(SUM(oi.total_item_value), 2) as total_revenue,
    ROUND(AVG(oi.total_item_value), 2) as avg_item_value
FROM
    dim_orders o
    JOIN fact_order_items oi ON o.order_id = oi.order_id
GROUP BY
    order_month
ORDER BY order_month;

/*Top 10 Product Categories by Revenue*/
SELECT
    COALESCE(
        p.category_english,
        'Uncategorized'
    ) as category,
    COUNT(oi.order_item_id) AS items_sold,
    ROUND(SUM(oi.total_item_value), 2) AS total_revenue
FROM
    fact_order_items oi
    JOIN dim_products p ON oi.product_id = p.product_id
GROUP BY
    category
ORDER BY total_revenue DESC
LIMIT 10;

/*Top 10 Product Categories by Revenue*/
SELECT
    case
        when o.order_delivered_customer_date <= o.order_estimated_delivery_date THEN 'ON TIME/EARLY'
        ELSE 'Late'
    END AS Delivery_status,
    COUNT(DISTINCT o.order_id) AS total_orders,
    ROUND(AVG(r.review_score), 2) as avg_review_score
FROM
    dim_orders o
    JOIN fact_order_reviews r ON o.order_id = r.order_id
WHERE
    o.order_status = 'delivered'
    AND o.order_delivered_customer_date IS NOT NULL
    AND o.order_estimated_delivery_date IS NOT NULL
GROUP BY
    Delivery_status;

/* payment method mix */
SELECT
    payment_type,
    COUNT(*) as total_transactions,
    ROUND(SUM(payment_value), 2) as total_value,
    ROUND(AVG(payment_installments), 2) as avg_installments
FROM fact_order_payments
GROUP BY
    payment_type
order by total_value DESC;

/* revenue and orders by customer state */
SELECT
    c.customer_state AS state,
    COUNT(o.order_id) as total_orders,
    ROUND(SUM(oi.total_item_value), 2) as total_revenue,
    round(avg(oi.total_item_value), 2) as avg_item_value
from
    dim_orders o
    JOIN dim_customers c ON o.customer_id = c.customer_id
    JOIN fact_order_items oi ON o.order_id = oi.order_id
WHERE
    o.order_status = 'delivered'
GROUP BY
    c.customer_state
ORDER BY total_revenue DESC;

/*TOP 10 Sellers by Revenue AND Average Review Score*/
SELECT
    oi.seller_id,
    COUNT(DISTINCT oi.order_id) as total_orders,
    ROUND(SUM(oi.total_item_value), 2) as total_revenue,
    ROUND(AVG(r.review_score), 2) as avg_review_score
FROM
    fact_order_items oi
    JOIN fact_order_reviews r ON oi.order_id = r.order_id
GROUP BY
    oi.seller_id
ORDER BY total_revenue DESC
LIMIT 10;

/* REPEAT CUSTOMER RATE */
WITH
    customer_orders AS (
        SELECT c.customer_unique_id, COUNT(DISTINCT order_id) AS order_count
        FROM dim_orders o
            JOIN dim_customers c ON o.customer_id = c.customer_id
        WHERE
            o.order_status = 'delivered'
        GROUP BY
            customer_unique_id
    )
SELECT
    COUNT(*) as total_customers,
    SUM(
        CASE
            WHEN order_count > 1 THEN 1
            ELSE 0
        END
    ) as repeat_customers,
    ROUND(
        SUM(
            CASE
                WHEN order_count > 1 THEN 1
                ELSE 0
            END
        ) * 100.0 / COUNT(*),
        2
    ) as repeat_rate_pct
FROM customer_orders;

/*MONTH-OVER-MONTH(MOM) REVENUE GROWTH % */
with
    monthly_sales AS (
        SELECT
            DATE_FORMAT(
                o.order_purchase_timestamp,
                '%Y-%m'
            ) as order_month,
            ROUND(SUM(oi.total_item_value), 2) as monthly_revenue
        FROM
            dim_orders o
            JOIN fact_order_items oi ON o.order_id = oi.order_id
        WHERE
            o.order_status = 'delivered'
        GROUP BY
            order_month
    )
SELECT
    order_month,
    monthly_revenue,
    LAG(monthly_revenue) OVER (
        order by order_month
    ) as prev_month_revenue,
    ROUND(
        (
            monthly_revenue - LAG(monthly_revenue) OVER (
                order by order_month
            )
        ) * 100.0 / LAG(monthly_revenue) OVER (
            ORDER BY order_month
        ),
        2
    ) as mom_growth_pct
FROM monthly_sales
ORDER BY order_month;