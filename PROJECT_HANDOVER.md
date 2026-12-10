# Project handover

## Objectives and data

Use the IBM Telco snapshot to describe churn patterns, compare three classifier configurations, and select a campaign cutoff under explicit assumptions. The fictional sample contains 7,043 accounts and 1,869 churn labels. The raw file matches IBM's published Git blob and the cleaned dataset contains the same account IDs. [Dataset source, checksum, license and dictionary](data/README.md)

## Structure and core code

| Path | Role |
| --- | --- |
| `data/raw/` | Original 21-column IBM CSV |
| `data/processed/` | SQL-ready 24-column derivative |
| `src/preprocessing.py` | Normalize columns and strings, validate IDs and target values, parse charges and derive analytical fields |
| `notebooks/01_data_understanding.ipynb` | Inspect types, duplicate profiles, blank charges and churn prevalence |
| `notebooks/02_data_cleaning.ipynb` | Call the shared cleaner and export the processed CSV |
| `notebooks/03_exploratory_data_analysis.ipynb` | Calculate observed churn rates, monthly charge exposure, statistical tests and descriptive figures |
| `notebooks/04_churn_prediction_modeling.ipynb` | Generate fold scores, select the model and cutoff, refit the chosen model and evaluate it |
| `sql/` | Define the schema, summarize rates and charges, and produce an illustrative segment shortlist |
| `reports/` | Store score tables, statistical outputs and figures |
| `AUDIT_REPORT.md` | Record baseline evidence, before-and-after results and verification limits |

## Technical workflow and decisions

1. **Clean one row per account.** The cleaner preserves separate IDs even when profiles match. Only the 11 blank cumulative charges at zero tenure are set to zero. The processed CSV adds tenure bands, an active add-on count and a binary target. The ID, target columns and the tenure-band column are outside the model feature set.
2. **Explore associations.** For each contract group, divide the number of churn labels by the accounts in that group. For add-on comparisons, restrict the denominator to customers with internet service. Chi-square tests compare categorical proportions and Cramér's V summarizes association strength. Mann–Whitney U compares ordered distributions and the rank-biserial effect size reports direction. Benjamini–Yekutieli adjusts the 18 p-values across the exploratory family.
3. **Split and fit.** The seed-42 stratified 80/20 split has 5,634 development accounts and 1,409 holdout accounts. In each development fold, scaling statistics and one-hot categories are learned using that fold's training rows. Each development row receives a score from a model fit on the other four folds. Separate copies of each pipeline keep learned preprocessing state isolated.
4. **Compare fixed candidates.** Logistic Regression models log-odds using a regularized linear function. Random Forest averages trees to reduce variance. HistGradientBoosting adds trees sequentially using binned features. Use mean fold ROC-AUC to order the candidates and AP to describe precision–recall performance at the observed prevalence.
5. **Lock a policy.** The best model's development out-of-fold scores drive a cutoff sweep from 0.00 to 1.00 in steps of 0.01, plus no outreach. The objective is 105 × TP − 35 × FP, and the higher cutoff resolves a tie. Refit that classifier on all development rows and score the locked policy on the historical holdout. The 0.50 cutoff and no outreach are reference policies.

## Actual results and interpretation

- **Snapshot.** Churned accounts represent 26.54% of accounts and 30.50% of recorded monthly charges. Month-to-month accounts have a 42.71% churn label rate. These are observed sample associations.
- **Development.** Mean ROC-AUC was **0.8461** for HistGradientBoosting, **0.8459** for Logistic Regression and **0.8444** for Random Forest. These differences are small relative to fold-to-fold variability.
- **Holdout.** HistGradientBoosting scored **0.8438 ROC-AUC** and **0.6556 AP**. At the locked **0.24** cutoff, it targeted **615** accounts, with **50.73% precision**, **83.42% recall** and **0.6309 F1**. The confusion matrix has **732 TN, 303 FP, 62 FN and 312 TP**.
- **Campaign scenario.** Applying the assumed 25% save rate, eight additional months at $70/month and $35 per contact yields **$22,155 simulated net benefit**. The dataset contains no campaign outcomes or measured incremental profit. The original test-selected 0.23 policy had 84.22% recall and targeted 627 accounts under the same assumptions. [Full comparison and limitations](AUDIT_REPORT.md#experimental-results)

## Reproduce and review

1. From the repository root, create a Python 3.12 environment and install `requirements.txt`. Start JupyterLab and run notebooks 01 through 04 in order, using a fresh kernel for each. The README includes PowerShell and PostgreSQL commands. [Run locally](README.md#run-locally)
2. Verify that notebook 01 reports 7,043 unique IDs and 11 blank charge values. Confirm that notebook 02 exports 7,043 rows and 24 columns and notebook 03 reproduces **$456,116.60** in total recorded monthly charges.
3. Check the ranking in `reports/model_metrics_summary.csv` and the selected policy in `reports/holdout_metrics.csv`. Compute recall as 312 ÷ 374, precision as 312 ÷ 615, and simulated benefit as 312 × $140 − 615 × $35.
4. Load the processed CSV into a fresh PostgreSQL database and run the queries. Compare SQL 02 against notebook 03. The audit executed all queries in PostgreSQL 18.3 single-user mode and all notebook code in fresh Python 3.12.7 processes. A fresh isolated install, interactive Jupyter kernel startup and the networked `psql` route remain unverified.

## Limitations to carry into a portfolio discussion

The original experiment used the same holdout to select a model and cutoff. The corrected selection procedure uses development data, and the historical exposure still limits the strength of the evaluation. Use a new labeled time period or independent cohort to establish generalization. Feature timestamps, probability calibration and campaign uplift remain unverified. The tenure rates describe label prevalence at the snapshot. Estimating future first-year churn risk requires follow-up observations. An experiment with a control group would be needed to estimate the incremental effect of retention outreach.

## Independent coding exercises

1. Rebuild the contract summary in pandas and SQL. Calculate both churn within each group and that group's share of all churn. Explain each denominator.
2. Test the cleaner with one example each of a blank charge at positive tenure, a malformed charge at zero tenure, a repeated ID and an unknown target token.
3. Implement a manual development-fold loop for Logistic Regression. Track which fold scores each row and verify exactly one out-of-fold prediction per row.
4. Rerun only the development policy sweep at 10%, 15% and 30% assumed save rates. Compare the cutoff and contact count and explain the effect of the $35 outreach cost.
5. Sketch a feature-availability checklist for tenure, total charges, contract and add-ons. Specify the scoring timestamp and the window used to label churn.

## Interview questions

1. How can fitting an encoder or scaler on the full development set bias cross-validation?
2. Which decisions leaked from the original test set, and how does the corrected workflow separate them?
3. Why does moving the cutoff change recall and contact volume while ROC-AUC stays fixed?
4. What does AP of 0.6556 tell you relative to holdout prevalence of 0.2654?
5. Why does restricting internet add-on tests to subscribers change the interpretation of Cramér's V?
6. How can Mann–Whitney detect a difference when the group medians match?
7. What assumptions turn a confusion matrix into simulated benefit, and how would you test actual incremental impact?
8. Which timestamps and split would you require to show that features precede churn and that the score generalizes over time?
