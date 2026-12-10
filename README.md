# Telco Customer Churn Analysis & Prediction

## Overview

This project analyzes customer subscription attrition using the **IBM Telco Customer Churn** dataset through Python, PostgreSQL, statistical hypothesis testing, and supervised machine learning. Beyond descriptive churn reporting, the analysis quantifies Monthly Recurring Revenue (MRR) exposed to attrition and tunes classification thresholds around retention campaign unit economics.

## Dataset

- **Source:** IBM Sample Data Sets — Telco Customer Churn (`WA_Fn-UseC_-Telco-Customer-Churn.csv`), publicly available via [IBM Developer](https://github.com/IBM/telco-customer-churn-on-icp4d) and [Kaggle](https://www.kaggle.com/datasets/blastchar/telco-customer-churn).
- **Scope:** **7,043** residential telecom customer accounts across **21** attributes covering demographics, subscribed phone/internet services, contract commitments, billing methods, and churn status.

## Objectives

- Audit and clean raw subscription records (resolving unparsed `TotalCharges` strings on zero-tenure accounts, standardizing schemas, and deriving cohort indicators).
- Write PostgreSQL queries to evaluate tenure cohorts, contract commitments, and active high-value accounts at risk of cancellation.
- Test behavioral and demographic differences formally using Chi-Square (with Cramér's V) and Mann-Whitney U tests.
- Train and compare classification models (`HistGradientBoosting`, `Random Forest`, `Logistic Regression`) inside leak-free Scikit-Learn pipelines.
- Explore how different probability cutoffs affect churn recall and simulated net benefit under assumed campaign costs and gains.

## Tools & Technologies

- Python (`Pandas`, `NumPy`, `SciPy`, `Scikit-Learn`)
- Visualization (`Matplotlib`, `Seaborn`)
- PostgreSQL
- Jupyter Notebook

## Project Structure

```text
telco-customer-churn-analysis/
│
├── data/
│   ├── raw/
│   │   └── WA_Fn-UseC_-Telco-Customer-Churn.csv
│   ├── processed/
│   │   └── telco_churn_cleaned.csv
│   └── README.md
│
├── notebooks/
│   ├── 01_data_understanding.ipynb
│   ├── 02_data_cleaning.ipynb
│   ├── 03_exploratory_data_analysis.ipynb
│   └── 04_churn_prediction_modeling.ipynb
│
├── sql/
│   ├── 01_create_tables.sql
│   ├── 02_churn_overview_metrics.sql
│   ├── 03_contract_and_payment_analysis.sql
│   ├── 04_cohort_tenure_analysis.sql
│   └── 05_high_risk_customer_segments.sql
│
├── src/
│   ├── __init__.py
│   └── preprocessing.py
│
├── reports/
│   ├── figures/
│   └── model_metrics_summary.csv
│
├── README.md
├── requirements.txt
└── .gitignore
```

## Key Findings

### 1. Revenue Exposure & Early-Lifecycle Attrition
- Out of **7,043** customer accounts, **1,869 (26.54%)** churned, accounting for **$139.1K (30.50%)** of the $456.1K total Monthly Recurring Revenue.
- Churned subscribers have a median tenure of **10 months** (vs. **38 months** for retained accounts) and pay a significantly higher median monthly bill (**$79.65** vs. **$64.43**, Mann-Whitney $p < 0.001$).
- First-year accounts (`0-12m`) churn at **47.4%**, falling to **20.4%** in `25-48m` and **9.5%** after four years (`49-72m`).
- **Month-to-month** contracts experience **42.7%** churn, compared to **11.3%** on one-year contracts and **2.8%** on two-year plans.

![Contract and Tenure Churn](reports/figures/02_churn_by_contract_type.png)

### 2. Service Configuration & Billing Friction
- **Fiber optic** subscribers churn at **41.9%** (vs. **19.0%** on DSL and **7.4%** on phone-only plans), driven by higher monthly pricing ($70–$105/month) combined with low adoption of support add-ons.
- Internet customers **without Online Security or Tech Support** churn at more than double the rate of subscribers carrying those add-ons ($p < 0.001$, Cramér's $V > 0.34$).
- Customers paying by manual **Electronic check** churn at **45.3%**, nearly triple the rate of automatic credit card (**15.2%**) and automatic bank transfer (**16.7%**) billing.
- Gender ($p = 0.487$) and basic phone line status ($p = 0.339$) show no statistically significant relationship with churn.

![Internet and Support Services](reports/figures/04_internet_and_support_services.png)

### 3. Predictive Modeling & Threshold Tuning

Each model was evaluated with 5-fold stratified cross-validation on the training split (`5,634` records). The table also reports scores on the `1,409` test records. Those test records were then reused to select the model and tune its cutoff.

| Model | CV ROC-AUC | Test ROC-AUC | Test PR-AUC | Accuracy (@0.50) | Precision (@0.50) | Recall (@0.50) | F1 (@0.50) |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **HistGradientBoosting** | **0.8461 ± 0.0114** | **0.8438** | 0.6556 | 0.8027 | 0.6589 | 0.5321 | 0.5888 |
| **Random Forest** | 0.8444 ± 0.0108 | 0.8435 | **0.6587** | 0.8020 | 0.6753 | 0.4893 | 0.5674 |
| **Logistic Regression** | 0.8459 ± 0.0124 | 0.8425 | 0.6353 | **0.8034** | 0.6540 | **0.5508** | **0.5980** |

- All three models perform within a tight ~0.843–0.846 ROC-AUC band, indicating that most predictive signal comes from clean monotonic relationships (`contract`, `tenure`, `internet_service`, `online_security`, `payment_method`).
- At the default `0.50` cutoff, `HistGradientBoosting` had **53.2% churn recall**. An exploratory sweep on the same `1,409` records selected `0.23`, which reached **84% recall** (`F1 = 0.63`) and an estimated **$22.2K in simulated net benefit** under the notebook's cost and gain assumptions. Because the same records were used to choose and score the cutoff, these figures are not independently validated and do not represent realized savings.

![Threshold Optimization](reports/figures/08_confusion_matrix_threshold.png)

## Practical Recommendations

1. **First-quarter contract upgrade offers:** Consider piloting a bill credit for month-to-month subscribers in months 2–4. Treat `0.23` as a candidate cutoff and validate it on unseen data before using it to target offers.
2. **Include introductory Tech Support & Online Security on Fiber plans:** Bundling a 6-month trial of technical support and security add-ons into Fiber optic onboarding addresses early service friction without cutting base plan rates.
3. **Auto-Pay migration incentive:** Offer a one-time bill credit to Electronic check users who enroll in automatic bank transfer or credit card billing.

## How to Run Locally

1. Clone the repository and install dependencies:
   ```bash
   pip install -r requirements.txt
   ```
2. Run the notebooks sequentially inside `notebooks/` (`01` through `04`) using Jupyter Notebook, JupyterLab, or VS Code.
3. For PostgreSQL analysis, initialize the table with `sql/01_create_tables.sql`, import `data/processed/telco_churn_cleaned.csv`, and run `sql/02` through `sql/05`.
