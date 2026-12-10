-- Illustrative shortlist of retained sample accounts using a rule-based score.
-- Segment churn rates describe this same snapshot. The score is unvalidated.

WITH segment_benchmarks AS (
    SELECT
        contract,
        internet_service,
        AVG(churn_flag) AS segment_churn_rate
    FROM customer_churn
    GROUP BY contract, internet_service
),
active_risk_candidates AS (
    SELECT
        c.customer_id,
        c.tenure,
        c.contract,
        c.internet_service,
        c.payment_method,
        c.online_security,
        c.tech_support,
        c.monthly_charges,
        c.total_charges,
        ROUND(100.0 * sb.segment_churn_rate, 2) AS sample_segment_churn_pct,
        (
            CASE WHEN c.contract = 'Month-to-month' THEN 2 ELSE 0 END +
            CASE WHEN c.internet_service = 'Fiber optic' THEN 2 ELSE 0 END +
            CASE WHEN c.tenure <= 12 THEN 2 ELSE 0 END +
            CASE WHEN c.online_security = 'No' THEN 1 ELSE 0 END +
            CASE WHEN c.tech_support = 'No' THEN 1 ELSE 0 END +
            CASE WHEN c.payment_method = 'Electronic check' THEN 1 ELSE 0 END
        ) AS heuristic_risk_score
    FROM customer_churn c
    JOIN segment_benchmarks sb
        ON c.contract = sb.contract
       AND c.internet_service = sb.internet_service
    WHERE c.churn_flag = 0
)
SELECT
    customer_id,
    tenure,
    contract,
    internet_service,
    payment_method,
    monthly_charges,
    heuristic_risk_score,
    sample_segment_churn_pct,
    DENSE_RANK() OVER (ORDER BY heuristic_risk_score DESC, monthly_charges DESC) AS priority_rank
FROM active_risk_candidates
WHERE heuristic_risk_score >= 7
  AND monthly_charges >= 75.00
ORDER BY priority_rank, customer_id
LIMIT 50;
