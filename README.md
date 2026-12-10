# Telco Customer Churn Analysis & Prediction

This portfolio project uses Python, PostgreSQL and three classifiers to study churn in the IBM Telco Customer Churn sample. It measures churn associations, compares model rankings and simulates a retention campaign under explicit assumptions.

## Data and observed findings

The analysis uses IBM’s fictional snapshot of **7,043 customer accounts**, including **1,869 churned accounts (26.54%)**. The bundled raw CSV matches [IBM’s published file](https://github.com/IBM/telco-customer-churn-on-icp4d/blob/master/data/Telco-Customer-Churn.csv) exactly. See [data/README.md](data/README.md) for the checksum, license and data dictionary.

- Churned accounts represent **$139,130.85** of **$456,116.60** in recorded monthly charges (**30.50%**). These fields provide a monthly recurring revenue (MRR) exposure proxy for the sample.
- Churn label rates are **42.7%** for month-to-month contracts, **11.3%** for one-year contracts and **2.8%** for two-year contracts. The **47.4%** observed in the 0–12 month tenure group describes accounts in that group at the snapshot.
- Among internet subscribers, churn is **41.8%** without Online Security and **14.6%** with it. The corresponding Tech Support rates are **41.6%** and **15.2%**. These are unadjusted associations.
- Churned accounts have median tenure of **10 months** versus **38 months** for retained accounts. The monthly charge medians are **$79.65** and **$64.425**, respectively.

![Churn label rates by contract and tenure](reports/figures/02_churn_by_contract_type.png)

The [chi-square results](reports/chi_square_results.csv) report Cramér’s V and minimum expected cell counts. The [Mann–Whitney results](reports/mann_whitney_results.csv) report rank-biserial effects and descriptive medians. Both include adjusted p-values across all 18 exploratory tests.

## Model and policy evaluation

The original stratified 80/20 split is retained for comparison. A pipeline learns scaling and encoding inside each of the five development folds. We compare three fixed configurations by **mean development ROC-AUC**, then select the cutoff for the winning model using only out-of-fold scores from the 5,634 development accounts.

| Model | Development ROC-AUC mean ± SD | Development average precision |
| --- | ---: | ---: |
| HistGradientBoosting | 0.8461 ± 0.0114 | 0.6610 |
| Logistic Regression | 0.8459 ± 0.0124 | 0.6611 |
| Random Forest | 0.8444 ± 0.0108 | 0.6570 |

The winning model, HistGradientBoosting, scored **0.8438 ROC-AUC** and **0.6556 average precision** on the 1,409-account holdout, which included 374 churned accounts. The no-skill average precision baseline is the holdout prevalence (**0.2654**).

| Holdout policy | Accuracy | Precision | Recall | F1 | Contacts | Simulated net benefit |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Development-selected cutoff **0.24** | 74.10% | 50.73% | 83.42% | 0.6309 | 615 | $22,155 |
| Default cutoff **0.50** | 80.27% | 65.89% | 53.21% | 0.5888 | 302 | $17,290 |
| No outreach | 73.46% | 0.00% | 0.00% | 0.0000 | 0 | $0 |

The simulation assumes $35 per contact and a 25% save rate among targeted true churners, with each saved customer staying eight extra months at $70/month. Simulated net benefit is expected gross retained revenue less modeled contact cost. Actual campaign revenue and profit remain unmeasured. The original workflow used this same holdout to choose both the model and the 0.23 cutoff. The corrected workflow reserves those rows for final scoring, and independent prospective validation remains open.

![Training-only threshold sweep and holdout confusion matrix](reports/figures/08_confusion_matrix_threshold.png)

## Run locally

From the repository root, create and activate a Python 3.12 environment, then start JupyterLab. The audited direct package versions are in [requirements.txt](requirements.txt).

```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install -r requirements.txt
python -m jupyterlab
```

On macOS or Linux, activate with `source .venv/bin/activate`. Open each notebook from `notebooks/` and run all cells in a fresh kernel before moving to the next one.

| Notebook | Output |
| --- | --- |
| `01_data_understanding.ipynb` | Raw schema, blank charge, and duplicate checks |
| `02_data_cleaning.ipynb` | Cleaned CSV in `data/processed/` |
| `03_exploratory_data_analysis.ipynb` | Descriptive figures and statistical CSVs in `reports/` |
| `04_churn_prediction_modeling.ipynb` | Development metrics, holdout policy metrics and model figures in `reports/` |

For PostgreSQL, use a new local database and run these commands from the repository root. Add the connection flags needed for your PostgreSQL installation.

```sh
createdb telco_churn_audit
psql -d telco_churn_audit -v ON_ERROR_STOP=1 -f sql/01_create_tables.sql
psql -d telco_churn_audit -v ON_ERROR_STOP=1 -c "\copy customer_churn FROM 'data/processed/telco_churn_cleaned.csv' WITH (FORMAT csv, HEADER true)"
psql -d telco_churn_audit -v ON_ERROR_STOP=1 -f sql/02_churn_overview_metrics.sql -f sql/03_contract_and_payment_analysis.sql -f sql/04_cohort_tenure_analysis.sql -f sql/05_high_risk_customer_segments.sql
```

The SQL shortlist uses a hand-built score and within-snapshot segment rates. Its predictive performance is unknown. The sample has no timestamped feature history, so model scores should be interpreted as internal performance on this snapshot.

See the [audit report](AUDIT_REPORT.md) for the before-and-after results and [project handover](PROJECT_HANDOVER.md) for the code walkthrough, reproduction checks and exercises.
