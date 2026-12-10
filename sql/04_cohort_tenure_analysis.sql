-- Churn labels by tenure at the snapshot and service bundle depth

-- 1. Early-life vs mature customer cohorts
WITH cohort_summary AS (
    SELECT
        tenure_group,
        CASE tenure_group
            WHEN '0-12m'  THEN 1
            WHEN '13-24m' THEN 2
            WHEN '25-48m' THEN 3
            WHEN '49-72m' THEN 4
        END AS sort_order,
        COUNT(*) AS customers,
        SUM(churn_flag) AS churned,
        ROUND(100.0 * AVG(churn_flag), 2) AS churn_rate_pct,
        ROUND(AVG(monthly_charges), 2) AS avg_monthly_charges
    FROM customer_churn
    GROUP BY tenure_group
)
SELECT
    tenure_group,
    customers,
    churned,
    churn_rate_pct,
    avg_monthly_charges,
    ROUND(100.0 * churned / NULLIF(SUM(churned) OVER (), 0), 2) AS pct_of_total_churners
FROM cohort_summary
ORDER BY sort_order;


-- 2. Add-on service adoption depth among internet subscribers
SELECT
    num_addon_services,
    COUNT(*) AS internet_customers,
    ROUND(AVG(monthly_charges), 2) AS avg_monthly_charges,
    SUM(churn_flag) AS churned_customers,
    ROUND(100.0 * AVG(churn_flag), 2) AS churn_rate_pct
FROM customer_churn
WHERE internet_service <> 'No'
GROUP BY num_addon_services
ORDER BY num_addon_services;
