-- Churn and revenue exposure across contract commitments and payment methods

-- 1. Contract structure and share of total churn
SELECT
    contract,
    COUNT(*) AS total_customers,
    SUM(churn_flag) AS churned_customers,
    ROUND(100.0 * AVG(churn_flag), 2) AS churn_rate_pct,
    ROUND(
        100.0 * SUM(churn_flag) / NULLIF(SUM(SUM(churn_flag)) OVER (), 0),
        2
    ) AS share_of_all_churn_pct,
    ROUND(SUM(CASE WHEN churn_flag = 1 THEN monthly_charges ELSE 0 END), 2) AS churned_monthly_charges
FROM customer_churn
GROUP BY contract
ORDER BY churn_rate_pct DESC;


-- 2. Payment method performance and automatic vs manual billing
SELECT
    payment_method,
    CASE
        WHEN payment_method LIKE '%(automatic)%' THEN 'Automatic'
        ELSE 'Manual'
    END AS billing_type,
    COUNT(*) AS total_customers,
    ROUND(AVG(monthly_charges), 2) AS avg_monthly_bill,
    ROUND(100.0 * AVG(churn_flag), 2) AS churn_rate_pct
FROM customer_churn
GROUP BY payment_method
ORDER BY churn_rate_pct DESC;


-- 3. Cross-tab: Internet service tier x Tech Support & Online Security
SELECT
    internet_service,
    online_security,
    tech_support,
    COUNT(*) AS customers,
    ROUND(AVG(monthly_charges), 2) AS avg_monthly_charges,
    ROUND(100.0 * AVG(churn_flag), 2) AS churn_rate_pct
FROM customer_churn
WHERE internet_service <> 'No'
GROUP BY internet_service, online_security, tech_support
ORDER BY internet_service, churn_rate_pct DESC;
