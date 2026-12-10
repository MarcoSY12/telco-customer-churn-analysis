# Independent technical audit

**Audit date** 10 December 2026 (WIB)

## Executive summary

The original modeling notebook used the test rows to select both the classifier and the 0.23 campaign cutoff, then reported performance from those same rows. The corrected workflow selects the classifier by five-fold stratified cross-validation and the cutoff by out-of-fold scores, both within the 5,634-account development set. It selected **HistGradientBoosting at 0.24**.

On the 1,409-account historical holdout, the locked policy achieved **0.843846 ROC-AUC**, **0.655607 average precision**, **50.73% precision** and **83.42% recall**. At the stated campaign assumptions, it produced **$22,155 in simulated net benefit**. The corrected workflow reserves the holdout for final scoring. The original analysis already exposed these rows, so independent temporal or external validation remains open.

## Repository baseline and scope

The local audit started from a clean copy of commit `e54cea68d861055873ba751e641ad75c04f02da6`. GitHub main was one README-only commit ahead at `2193facb37d389bd687467136f7aa391c5f9ceee`, and the follow-up comparison still shows one README-only commit ahead. The published README already acknowledged test reuse. The source, notebooks, datasets, SQL and outputs were identical across those two commits. The original tree was rerun in a separate scratch copy before changing the writable checkout. The project retains its structure, three candidate models and stratified 80/20 split with seed 42. [Local audit baseline on GitHub](https://github.com/MarcoSY12/telco-customer-churn-analysis/commit/e54cea68d861055873ba751e641ad75c04f02da6) · [Published baseline](https://github.com/MarcoSY12/telco-customer-churn-analysis/commit/2193facb37d389bd687467136f7aa391c5f9ceee)

## Findings and applied corrections

**High** findings materially affect evaluation or the scope of the claims. **Medium** findings change interpretation or create a risk of silent error. **Low** findings concern edge cases or operational safety in the supplied workflow.

| Area | Severity | Original evidence | Correction or current status |
| --- | --- | --- | --- |
| Model and cutoff selection | High | Notebook 04 sorted candidate models by `test_roc_auc`, swept cutoffs against `y_test`, and reported the winning cutoff on those rows. | Use mean fold ROC-AUC to select the classifier and its development out-of-fold scores to select the cutoff. Refit on all development rows after locking both decisions. |
| Feature timing | High limitation | The snapshot lacks a prediction date and timestamped feature history. Tenure, contract, service status and cumulative charges may reflect account state at label time. | Explicitly allowlist model inputs. Exclude account ID, both target columns and the descriptive tenure bucket. Treat the result as internal snapshot classification. |
| Pipeline and candidate fitting | Medium | Scaling and encoding already ran inside cross-validation. The candidate pipelines shared a mutable transformer for final fits. Those fits used the same rows and features, so the original metrics reproduced. | Clone the transformer for each model and the pipeline for each fold and final fit. Keep the original fixed classifier configurations. |
| Cleaning and target encoding | Medium | The original reusable cleaner dropped duplicate IDs while the notebook asserted uniqueness. Malformed zero-tenure charges could be coerced to zero and unexpected target text could map to the negative class. | Notebook 02 calls the shared cleaner. Require unique nonblank IDs and valid target tokens. Apply the zero-charge rule only to blank zero-tenure entries and fail on invalid charges or unexpected missing values. |
| Dataset provenance | Medium | The project cited IBM and Kaggle without recording a checksum or shipping IBM's upstream license. | Verify the raw Git blob against IBM, include its Apache-2.0 license and describe the cleaned derivative. This verifies the IBM copy. The Kaggle archive and terms remain unverified. |
| Chi-square and Cramér's V | Medium | The original all-account add-on tests counted `No internet service` while the related chart used internet subscribers. Default continuity correction was also applied to 2×2 tables. | Use Pearson chi-square without continuity correction and compute V from the same statistic. Restrict the four tested add-ons to eligible internet subscribers and record the minimum expected count. |
| Mann–Whitney and multiple testing | Medium | Original outputs reported U, medians and unadjusted p-values. The narrative could be read as a median test. | Report tie-corrected, two-sided U, rank-biserial effect sizes and descriptive medians. Apply the Benjamini–Yekutieli correction to all 18 exploratory tests. Interpret U as a distributional comparison. |
| Revenue proxy and campaign scenario | Medium | Notebook 03 and SQL 02 called recorded charges lost MRR. Notebook 04 extrapolated the test-set scenario maximum fivefold. | Label recorded monthly charges as an MRR exposure proxy. State the campaign assumptions, report the simulation on the scored sample and remove the full-base projection. |
| Figures and metric names | Medium | The original narrative interpreted within-label density as changes in churn rates. It labeled average precision as PR-AUC and referred to fitted coefficients as churn drivers. | Identify density, rate denominators and average precision explicitly. Describe modeled associations and show the development cutoff sweep separately from the holdout confusion matrix. |
| SQL safety and edge cases | Low | Creating the original schema dropped an existing table. Some shares divided by zero if there were no churned accounts. Ties in the shortlist lacked stable ordering. | Use a fresh database, protect zero denominators and sort tied priorities by account ID. Label the shortlist as an unvalidated heuristic. |
| Reproducibility | Medium | Dependency ranges were open-ended and the session lacked a working Jupyter loopback connection. | Pin the directly tested versions and document the fresh-process execution path and outstanding environment checks. |

## Dataset and analysis evidence

- **Raw integrity.** The 7,043 × 21 CSV has 7,043 unique IDs and zero exact duplicate rows. Eleven whitespace-only values in TotalCharges occur at zero tenure. There were 22 duplicate profiles beyond the first occurrence after dropping the ID and 40 after also dropping the target. These profiles correspond to separate account IDs and remain in the analysis. The raw Git blob is `3de7a612d1609f25f21a455bda77948729369002`. [IBM source CSV](https://github.com/IBM/telco-customer-churn-on-icp4d/blob/master/data/Telco-Customer-Churn.csv) · [IBM repository license](https://github.com/IBM/telco-customer-churn-on-icp4d/blob/master/LICENSE)
- **Processed integrity.** The 7,043 × 24 cleaned output has zero missing values and duplicate IDs. Its Git blob, `4123499c0ef1a884149b51005fcd5b2f5d395c24`, matches the published file. It adds tenure groups, counts active internet add-ons and encodes the target. [Data dictionary and checksum](data/README.md)
- **Split and modeling.** Development contains 1,495 churned and 4,139 retained accounts. The historical holdout contains 374 churned and 1,035 retained accounts. Account IDs are disjoint. Twelve exact raw predictor profiles overlap, involving 13 holdout rows with distinct IDs. The sample lacks household identifiers to assess dependence. The three candidate configurations were fixed. The audit found no documented original hyperparameter search. [Threshold tuning guidance](https://scikit-learn.org/stable/modules/classification_threshold.html)
- **Association tests.** All expected contingency counts exceed five, with a minimum of 180.98. Sixteen of 18 adjusted tests reject at 5% in this exploratory family. Gender and phone service have adjusted p-values of 1.0. Contract has V 0.410. Online Security and Tech Support change from original V 0.347 and 0.343 to **0.281** and **0.274** within the 5,517 eligible internet accounts. The churned-versus-retained rank-biserial effects for tenure and monthly charges are **−0.480** and **+0.242**, respectively. The add-on count has the same median of two in both classes and a rank-biserial effect of −0.077. [Chi-square results](reports/chi_square_results.csv) · [Mann–Whitney results](reports/mann_whitney_results.csv)

## Experimental results

The original rerun reproduced all values in the published model metrics CSV to the displayed precision. In the corrected workflow, only the selected classifier is scored on the holdout. Average precision (AP) is the metric calculated by the code and the holdout prevalence is 0.2654. [Development metrics](reports/model_metrics_summary.csv) · [Holdout metrics](reports/holdout_metrics.csv)

| Candidate | Original development ROC-AUC | Original holdout ROC-AUC / AP | Corrected development ROC-AUC | Corrected development AP |
| --- | ---: | ---: | ---: | ---: |
| HistGradientBoosting | 0.8461 ± 0.0114 | 0.8438 / 0.6556 | 0.8461 ± 0.0114 | 0.6610 |
| Logistic Regression | 0.8459 ± 0.0124 | 0.8425 / 0.6353 | 0.8459 ± 0.0124 | 0.6611 |
| Random Forest | 0.8444 ± 0.0108 | 0.8435 / 0.6587 | 0.8444 ± 0.0108 | 0.6570 |

| HistGradientBoosting policy on 1,409 rows | TN | FP | FN | TP | Contacts | Accuracy | Precision | Recall | F1 | Simulated net benefit |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Historical test-selected 0.23 | 723 | 312 | 59 | 315 | 627 | 73.67% | 50.24% | 84.22% | 0.6294 | $22,155 |
| Development-selected **0.24** | 732 | 303 | 62 | 312 | 615 | 74.10% | 50.73% | 83.42% | 0.6309 | $22,155 |
| Reference 0.50 | 932 | 103 | 175 | 199 | 302 | 80.27% | 65.89% | 53.21% | 0.5888 | $17,290 |
| No outreach | 1035 | 0 | 374 | 0 | 0 | 73.46% | 0.00% | 0.00% | 0.0000 | $0 |

Actual sample observations are **1,869 churned accounts (26.54%)** and **$139,130.85 of $456,116.60 in recorded monthly charges (30.50%)** associated with those accounts. The charges measure exposure at the snapshot. The campaign simulation separately assumes $35 per outreach, a 25% save rate among targeted true churners and eight additional months at $70 per month per saved account. At 0.24 the calculation is 312 × $140 − 615 × $35. Relative to the historical 0.23 policy, 12 fewer contacts save $420 in modeled contact costs and three fewer true positives reduce modeled retained revenue by $420. Actual incremental revenue, costs, margins and profit remain unmeasured.

## Verification, limitations and publication

| Item | Status |
| --- | --- |
| Notebook execution | All four notebooks completed in order in both versions using a fresh Python 3.12.7 process per notebook. Follow-up inspection confirmed saved execution counts and zero stored errors in the corrected notebooks. Standard Jupyter kernel loopback was unavailable in the audit environment. |
| Artifacts | The four notebooks, nine figures and development, holdout and statistical CSVs are present. The report figures and the documented cutoff are consistent with the saved outputs. |
| Dependencies | The original audit verified the installed direct versions recorded in `requirements.txt` and ran `pip check`. A fresh isolated install remains untested. |
| PostgreSQL | Both versions of the schema, CSV import and all nine analytical queries executed on PostgreSQL 18.3 in single-user mode. Counts and charge totals agreed with the Python analysis. Networked `psql` remains unverified here. |
| External and causal validation | The historical holdout was exposed in the original experiment. An independent cohort or labeled time period is needed to establish generalization. Pre-churn feature timing, probability calibration and actual campaign incrementality remain open. |
| Git and publication | GitHub main contains a README-only commit absent from this local branch. Reconcile that commit before publishing the reviewed changes. Include the new documentation, license notice and generated CSV reports in the publication changeset. The ignore rules cover virtual environments, Python bytecode, notebook checkpoints and editor files. |

No commits were created during the audit and GitHub was used read-only.
