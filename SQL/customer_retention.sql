WITH valid_orders AS (
    SELECT DISTINCT
        user_id,
        order_id,
        DATE_TRUNC(
            DATE(created_at),
            MONTH
        ) AS order_month
    FROM `bigquery-public-data.thelook_ecommerce.order_items`
    WHERE status NOT IN ('Cancelled', 'Returned')
),

customer_cohorts AS (
    SELECT
        user_id,
        MIN(order_month) AS cohort_month
    FROM valid_orders
    GROUP BY user_id
),

customer_activity AS (
    SELECT DISTINCT
        v.user_id,
        c.cohort_month,
        v.order_month
    FROM valid_orders v
    INNER JOIN customer_cohorts c
        ON v.user_id = c.user_id
),

retention_data AS (
    SELECT
        cohort_month,
        order_month,
        DATE_DIFF(
            order_month,
            cohort_month,
            MONTH
        ) AS months_since_first_order,
        COUNT(DISTINCT user_id) AS retained_customers
    FROM customer_activity
    GROUP BY
        cohort_month,
        order_month
),

cohort_sizes AS (
    SELECT
        cohort_month,
        COUNT(DISTINCT user_id) AS cohort_size
    FROM customer_cohorts
    GROUP BY cohort_month
)

SELECT
    r.cohort_month,
    r.months_since_first_order,
    r.retained_customers,
    c.cohort_size,

    ROUND(
        SAFE_DIVIDE(
            r.retained_customers,
            c.cohort_size
        ) * 100,
        2
    ) AS retention_rate

FROM retention_data r

INNER JOIN cohort_sizes c
    USING (cohort_month)

ORDER BY
    cohort_month,
    months_since_first_order;