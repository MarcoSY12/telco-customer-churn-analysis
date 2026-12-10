import re

import numpy as np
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
    bins = [0, 12, 24, 48, 72]
    labels = ["0-12m", "13-24m", "25-48m", "49-72m"]
    return pd.cut(tenure_series, bins=bins, labels=labels, include_lowest=True)


def clean_telco_dataframe(df_raw: pd.DataFrame) -> pd.DataFrame:
    """Apply standard cleaning steps used across EDA and modeling."""
    df = df_raw.copy()
    df.columns = [to_snake_case(col) for col in df.columns]

    str_cols = df.select_dtypes(include=["object", "string"]).columns
    for col in str_cols:
        df[col] = df[col].str.strip()

    if (df["customer_id"].fillna("") == "").any() or not df["customer_id"].is_unique:
        raise ValueError("Customer IDs must be present and unique.")

    # The IBM sample uses whitespace for cumulative charges at zero tenure.
    # An input reader may already have parsed a blank as a missing value.
    charge = df["total_charges"].astype("string")
    blank = charge.isna() | charge.eq("").fillna(False)
    zero_tenure_blank = blank & df["tenure"].eq(0)
    df["total_charges"] = pd.to_numeric(charge.mask(zero_tenure_blank, "0"), errors="raise").astype(float)

    df["tenure_group"] = assign_tenure_group(df["tenure"])
    df["num_addon_services"] = (df[ADDON_COLUMNS] == "Yes").sum(axis=1)
    if not df["churn"].isin(["Yes", "No"]).all():
        raise ValueError("Churn values must be Yes or No.")
    df["churn_flag"] = df["churn"].map({"No": 0, "Yes": 1})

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
    cleaned = df[ordered_cols]
    if cleaned.isna().any().any() or cleaned[str_cols].eq("").any().any():
        raise ValueError("Missing values or tenure outside the sample's 0–72 month range.")
    charges = cleaned[["monthly_charges", "total_charges"]]
    if (
        not np.isfinite(charges).all().all()
        or (charges["monthly_charges"] <= 0).any()
        or (charges["total_charges"] < 0).any()
    ):
        raise ValueError("Monthly charges must be positive and total charges nonnegative.")
    return cleaned
