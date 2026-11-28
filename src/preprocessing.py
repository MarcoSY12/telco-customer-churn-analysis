import re
import pandas as pd

ADDON_COLUMNS = [
    "online_security",
    "online_backup",
    "device_protection",
    "tech_support",
    "streaming_tv",
    "streaming_movies",
]


def to_snake_case(name: str) -> str:
    """Convert CamelCase / PascalCase column headers to snake_case."""
    name = re.sub(r"([a-z0-9])([A-Z])", r"\1_\2", name.strip())
    name = re.sub(r"([A-Z]+)([A-Z][a-z])", r"\1_\2", name)
    return name.lower()


def assign_tenure_group(tenure_series: pd.Series) -> pd.Series:
    bins = [-1, 12, 24, 48, 72]
    labels = ["0-12m", "13-24m", "25-48m", "49-72m"]
    return pd.cut(tenure_series, bins=bins, labels=labels).astype(str)


def clean_telco_dataframe(df_raw: pd.DataFrame) -> pd.DataFrame:
    """Apply standard cleaning steps used across EDA and modeling."""
    df = df_raw.copy()
    df.columns = [to_snake_case(col) for col in df.columns]

    str_cols = df.select_dtypes(include="object").columns
    for col in str_cols:
        df[col] = df[col].str.strip()

    # Drop exact duplicate account records if any exist while preserving unique customer_ids
    df = df.drop_duplicates(subset=["customer_id"]).reset_index(drop=True)

    # New signups (tenure == 0) have blank strings in total_charges prior to first invoice
    df["total_charges"] = pd.to_numeric(df["total_charges"], errors="coerce")
    df.loc[df["tenure"] == 0, "total_charges"] = df.loc[
        df["tenure"] == 0, "total_charges"
    ].fillna(0.0)

    df["tenure_group"] = assign_tenure_group(df["tenure"])
    df["num_addon_services"] = (df[ADDON_COLUMNS] == "Yes").sum(axis=1)
    df["churn_flag"] = (df["churn"] == "Yes").astype(int)

    ordered_cols = [
        "customer_id",
        "gender",
        "senior_citizen",
        "partner",
        "dependents",
        "tenure",
        "tenure_group",
        "phone_service",
        "multiple_lines",
        "internet_service",
        "online_security",
        "online_backup",
        "device_protection",
        "tech_support",
        "streaming_tv",
        "streaming_movies",
        "num_addon_services",
        "contract",
        "paperless_billing",
        "payment_method",
        "monthly_charges",
        "total_charges",
        "churn",
        "churn_flag",
    ]
    return df[ordered_cols]
