-- PostgreSQL schema for cleaned telco customer churn dataset
-- Source file: data/processed/telco_churn_cleaned.csv

DROP TABLE IF EXISTS customer_churn;

CREATE TABLE customer_churn (
    customer_id         VARCHAR(16) PRIMARY KEY,
    gender              VARCHAR(10) NOT NULL,
    senior_citizen      SMALLINT NOT NULL CHECK (senior_citizen IN (0, 1)),
    partner             VARCHAR(5) NOT NULL,
    dependents          VARCHAR(5) NOT NULL,
    tenure              INTEGER NOT NULL CHECK (tenure >= 0),
    tenure_group        VARCHAR(10) NOT NULL,
    phone_service       VARCHAR(5) NOT NULL,
    multiple_lines      VARCHAR(25) NOT NULL,
    internet_service    VARCHAR(20) NOT NULL,
    online_security     VARCHAR(25) NOT NULL,
    online_backup       VARCHAR(25) NOT NULL,
    device_protection   VARCHAR(25) NOT NULL,
    tech_support        VARCHAR(25) NOT NULL,
    streaming_tv        VARCHAR(25) NOT NULL,
    streaming_movies    VARCHAR(25) NOT NULL,
    num_addon_services  SMALLINT NOT NULL CHECK (num_addon_services BETWEEN 0 AND 6),
    contract            VARCHAR(20) NOT NULL,
    paperless_billing   VARCHAR(5) NOT NULL,
    payment_method      VARCHAR(35) NOT NULL,
    monthly_charges     NUMERIC(8, 2) NOT NULL,
    total_charges       NUMERIC(10, 2) NOT NULL,
    churn               VARCHAR(5) NOT NULL,
    churn_flag          SMALLINT NOT NULL CHECK (churn_flag IN (0, 1))
);

CREATE INDEX idx_churn_contract ON customer_churn (contract);
CREATE INDEX idx_churn_internet ON customer_churn (internet_service);
CREATE INDEX idx_churn_tenure_group ON customer_churn (tenure_group);

-- Example bulk load in psql:
-- \copy customer_churn FROM 'data/processed/telco_churn_cleaned.csv' WITH (FORMAT csv, HEADER true);
