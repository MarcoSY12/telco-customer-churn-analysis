-- Baseline churn KPIs and recorded monthly charges as an MRR proxy

-- 1. Overall count, churn label rate, and charge exposure in the sample
SELECT
    COUNT(*) AS total_customers,
    SUM(churn_flag) AS churned_customers,
    ROUND(100.0 * AVG(churn_flag), 2) AS churn_rate_pct,
    ROUND(SUM(monthly_charges), 2) AS total_monthly_charges,
    ROUND(SUM(CASE WHEN churn_flag = 1 THEN monthly_charges ELSE 0 END), 2) AS churned_monthly_charges,
    ROUND(
        100.0 * SUM(CASE WHEN churn_flag = 1 THEN monthly_charges ELSE 0 END)
        / NULLIF(SUM(monthly_charges), 0),
        2
    ) AS churned_monthly_charge_share_pct
FROM customer_churn;


-- 2. Average tenure and billing profile: churned vs retained
SELECT
    churn,
    COUNT(*) AS accounts,
    ROUND(AVG(tenure), 1) AS avg_tenure_months,
    PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY tenure) AS median_tenure_months,
    ROUND(AVG(monthly_charges), 2) AS avg_monthly_charges,
    ROUND(AVG(total_charges), 2) AS avg_total_charges
FROM customer_churn
GROUP BY churn
ORDER BY churn DESC;


-- 3. Demographic breakdown (senior status and household structure)
SELECT
    CASE WHEN senior_citizen = 1 THEN 'Senior (65+)' ELSE 'Non-Senior' END AS age_segment,
    partner,
    dependents,
    COUNT(*) AS customers,
    SUM(churn_flag) AS churned,
    ROUND(100.0 * AVG(churn_flag), 2) AS churn_rate_pct
FROM customer_churn
GROUP BY senior_citizen, partner, dependents
ORDER BY churn_rate_pct DESC;
