-- ============================================================================
-- Home Health SnowDay Demo - Cortex AI Functions (Predictive + Generative)
-- ============================================================================
-- "Activate the use cases" with built-in Snowflake AI - no data movement, no
-- separate ML platform, no external LLM plumbing.
--
--   A. Cortex ML  - FORECAST insurance-change / backlog inflow (staffing)
--   B. Cortex ML  - CLASSIFICATION to predict claim denial risk (proactive)
--   C. AISQL      - AI_CLASSIFY / SENTIMENT / AI_AGG over call & survey text
--   D. Generative - draft coverage-change outreach with COMPLETE
--
-- SNOWFLAKE DIFFERENTIATOR:
--   Snowflake: ML + LLM functions run in-database next to governed data.
--   Fabric/Databricks: separate ML service + separate vector/LLM stack to wire.
-- ============================================================================

-- Cortex ML model instances (FORECAST/CLASSIFICATION) require CREATE INSTANCE on
-- the schema. Grant it to DATA_ENGINEER, then run as ACCOUNTADMIN for Cortex access.
USE ROLE ACCOUNTADMIN;
GRANT CREATE SNOWFLAKE.ML.FORECAST ON SCHEMA HOME_HEALTH_DEMO.ANALYTICS TO ROLE DATA_ENGINEER;
GRANT CREATE SNOWFLAKE.ML.CLASSIFICATION ON SCHEMA HOME_HEALTH_DEMO.ANALYTICS TO ROLE DATA_ENGINEER;
USE DATABASE HOME_HEALTH_DEMO;
USE SCHEMA ANALYTICS;
USE WAREHOUSE HOME_HEALTH_ANALYTICS_WH;

-- ============================================================================
-- A. CORTEX ML FORECAST - project insurance-change volume for staffing
--    (Use Case 1: predictive staffing for the eligibility team)
-- ============================================================================
-- ML functions read more reliably from a TABLE than a VIEW, and require
-- UPPERCASE column names referenced by the model.
CREATE OR REPLACE TABLE ANALYTICS.INSURANCE_CHANGE_DAILY AS
SELECT
    effective_date::TIMESTAMP_NTZ as CHANGE_DATE,
    COUNT(*) as DAILY_CHANGES
FROM RAW_DATA.INSURANCE_CHANGES
GROUP BY effective_date::TIMESTAMP_NTZ;

CREATE OR REPLACE SNOWFLAKE.ML.FORECAST INSURANCE_CHANGE_FORECAST(
    INPUT_DATA => TABLE(ANALYTICS.INSURANCE_CHANGE_DAILY),
    TIMESTAMP_COLNAME => 'CHANGE_DATE',
    TARGET_COLNAME => 'DAILY_CHANGES'
);

-- Forecast the next 30 days of incoming insurance changes (backlog inflow)
CALL INSURANCE_CHANGE_FORECAST!FORECAST(
    FORECASTING_PERIODS => 30,
    CONFIG_OBJECT => OBJECT_CONSTRUCT('prediction_interval', 0.9)
);

-- Persist the forecast for the dashboard
CREATE OR REPLACE TABLE ANALYTICS.INSURANCE_CHANGE_FORECAST_RESULTS AS
SELECT * FROM TABLE(RESULT_SCAN(LAST_QUERY_ID()));

-- ============================================================================
-- B. CORTEX ML CLASSIFICATION - predict claim denial risk before submission
--    (Use Cases 1 & 2: flag high-risk claims proactively)
-- ============================================================================
CREATE OR REPLACE TABLE ANALYTICS.DENIAL_TRAINING AS
SELECT
    payer_code       as PAYER_CODE,
    equipment_category as EQUIPMENT_CATEGORY,
    modifier         as MODIFIER,
    has_cmn          as HAS_CMN,
    prior_auth_obtained as PRIOR_AUTH_OBTAINED,
    billed_amount    as BILLED_AMOUNT,
    IFF(claim_status = 'DENIED', 1, 0) as IS_DENIED
FROM RAW_DATA.CLAIMS_SUBMISSIONS
SAMPLE (40000 ROWS);

CREATE OR REPLACE SNOWFLAKE.ML.CLASSIFICATION DENIAL_RISK_MODEL(
    INPUT_DATA => TABLE(ANALYTICS.DENIAL_TRAINING),
    TARGET_COLNAME => 'IS_DENIED'
);

-- Score a set of open/pending claims and keep the highest-risk ones
CREATE OR REPLACE TABLE ANALYTICS.DENIAL_RISK_SCORED AS
SELECT
    claim_id,
    payer_code,
    equipment_category,
    billed_amount,
    DENIAL_RISK_MODEL!PREDICT(
        OBJECT_CONSTRUCT(
            'PAYER_CODE', payer_code,
            'EQUIPMENT_CATEGORY', equipment_category,
            'MODIFIER', modifier,
            'HAS_CMN', has_cmn,
            'PRIOR_AUTH_OBTAINED', prior_auth_obtained,
            'BILLED_AMOUNT', billed_amount
        )
    ) as PREDICTION
FROM RAW_DATA.CLAIMS_SUBMISSIONS
WHERE claim_status IN ('PENDING','PARTIAL')
LIMIT 5000;

-- Flatten prediction (class + probability) into columns
CREATE OR REPLACE VIEW ANALYTICS.VW_DENIAL_RISK AS
SELECT
    claim_id,
    payer_code,
    equipment_category,
    billed_amount,
    PREDICTION:class::INT as predicted_denied,
    PREDICTION:probability:"1"::FLOAT as denial_probability
FROM ANALYTICS.DENIAL_RISK_SCORED
ORDER BY denial_probability DESC;

-- ============================================================================
-- C. AISQL - classify, score sentiment, and summarize unstructured text
--    (Use Cases 3 & 4: call center + productivity signal from free text)
-- ============================================================================

-- Classify patient survey comments into actionable themes
CREATE OR REPLACE VIEW ANALYTICS.VW_COMMENT_THEMES AS
SELECT
    survey_id,
    interaction_type,
    comments,
    AI_CLASSIFY(
        comments,
        ['Billing Issue','Equipment Delay','Service Praise','Wait Time Complaint','Communication Gap']
    ):labels[0]::VARCHAR as theme
FROM RAW_DATA.PATIENT_SATISFACTION
WHERE comments IS NOT NULL AND comments <> ''
LIMIT 200;

-- Sentiment score on survey comments (-1 negative .. +1 positive)
CREATE OR REPLACE VIEW ANALYTICS.VW_COMMENT_SENTIMENT AS
SELECT
    interaction_type,
    ROUND(AVG(SNOWFLAKE.CORTEX.SENTIMENT(comments)), 3) as avg_sentiment,
    COUNT(*) as comments_scored
FROM RAW_DATA.PATIENT_SATISFACTION
WHERE comments IS NOT NULL AND comments <> ''
GROUP BY interaction_type
ORDER BY avg_sentiment;

-- Aggregate LLM summary of the top complaint themes (AI_AGG)
SELECT AI_AGG(
    comments,
    'Summarize the top 3 recurring complaint themes in these home-medical-equipment patient comments in 3 concise bullet points.'
) as complaint_summary
FROM RAW_DATA.PATIENT_SATISFACTION
WHERE comments IS NOT NULL AND comments <> ''
    AND interaction_type = 'Billing Call'
LIMIT 500;

-- ============================================================================
-- D. GENERATIVE - draft a coverage-change outreach message
--    (Use Case 1: act on a detected insurance change)
-- ============================================================================
SELECT
    ic.change_id,
    ic.change_type,
    SNOWFLAKE.CORTEX.COMPLETE(
        'claude-4-sonnet',
        'You are a Lincare patient-services specialist. Write a short, friendly, '
        || 'HIPAA-appropriate outreach note (max 4 sentences) asking a patient to '
        || 'confirm their updated insurance after a detected coverage change of type: '
        || ic.change_type || '. Do not include any PHI or specific identifiers.'
    ) as draft_outreach
FROM RAW_DATA.INSURANCE_CHANGES ic
WHERE ic.status = 'OPEN'
LIMIT 5;

SELECT '✅ CORTEX AI FUNCTIONS (FORECAST + CLASSIFICATION + AISQL) READY' as status;
