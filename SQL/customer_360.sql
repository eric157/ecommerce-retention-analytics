WITH user_demographics AS (
    SELECT
        id AS user_id,
        gender,
        country,
        traffic_source
    FROM `bigquery-public-data.thelook_ecommerce.users`
),

order_item_details AS (
    SELECT
        oi.user_id,
        oi.order_id,
        oi.product_id,
        oi.sale_price,
        oi.created_at,
        p.category AS product_category
    FROM `bigquery-public-data.thelook_ecommerce.order_items` oi
    LEFT JOIN `bigquery-public-data.thelook_ecommerce.products` p
        ON oi.product_id = p.id
    WHERE oi.status NOT IN ('Cancelled', 'Returned')
),

customer_category_revenue AS (
    SELECT
        user_id,
        product_category,
        SUM(sale_price) AS category_revenue
    FROM order_item_details
    GROUP BY
        user_id,
        product_category
),

primary_customer_category AS (
    SELECT
        user_id,
        product_category
    FROM (
        SELECT
            user_id,
            product_category,
            category_revenue,
            ROW_NUMBER() OVER (
                PARTITION BY user_id
                ORDER BY category_revenue DESC, product_category
            ) AS category_rank
        FROM customer_category_revenue
    )
    WHERE category_rank = 1
),

customer_base_metrics AS (
    SELECT
        o.user_id AS customer_id,
        COUNT(DISTINCT o.order_id) AS total_orders,
        SUM(o.sale_price) AS total_revenue,
        SUM(o.sale_price) AS LTV,
        DATE_DIFF(
            CURRENT_DATE(),
            MAX(DATE(o.created_at)),
            DAY
        ) AS recency,
        COUNT(DISTINCT o.order_id) AS frequency
    FROM order_item_details o
    GROUP BY o.user_id
),

customer_360_base AS (
    SELECT
        c.customer_id,
        c.total_orders,
        c.total_revenue,
        c.LTV,
        c.recency,
        c.frequency,
        p.product_category,
        u.gender,
        u.country,
        u.traffic_source
    FROM customer_base_metrics c
    LEFT JOIN primary_customer_category p
        ON c.customer_id = p.user_id
    LEFT JOIN user_demographics u
        ON c.customer_id = u.user_id
),

rfm_scoring AS (
    SELECT
        *,
        NTILE(5) OVER (
            ORDER BY recency DESC
        ) AS r_score,

        NTILE(5) OVER (
            ORDER BY frequency ASC
        ) AS f_score,

        NTILE(5) OVER (
            ORDER BY total_revenue ASC
        ) AS m_score
    FROM customer_360_base
)

SELECT
    customer_id,
    total_orders AS orders,
    ROUND(total_revenue, 2) AS revenue,
    recency,
    frequency,
    ROUND(LTV, 2) AS LTV,
    product_category,
    gender,
    country,
    traffic_source,

    r_score,
    f_score,
    m_score,

    CASE
        WHEN r_score >= 5
             AND f_score >= 4
             AND m_score >= 4
            THEN 'Champions'

        WHEN r_score >= 3
             AND f_score >= 4
             AND m_score >= 3
            THEN 'Loyal'

        WHEN r_score >= 4
             AND f_score BETWEEN 2 AND 4
             AND m_score >= 3
            THEN 'Potential Loyalists'

        WHEN r_score >= 4
             AND f_score <= 1
            THEN 'New'

        WHEN r_score = 2
             AND f_score >= 2
            THEN 'At Risk'

        WHEN r_score = 1
             AND f_score >= 3
            THEN 'High Risk'

        WHEN r_score <= 1
             AND f_score <= 2
            THEN 'Churned'

        ELSE 'General Customer Pool'
    END AS segment

FROM rfm_scoring;