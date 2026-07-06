-- ============================================================================
-- Home Health SnowDay Demo - Eligibility & Insurance Change Analytics
-- ============================================================================
-- USE CASE 1 (Priority 1, per Jeremy / Carlos pivot):
--   Know when a patient's coverage changes BEFORE billing, clear the backlog,
--   protect timely-filing, and measure the eligibility team.
--
-- Drivers modeled:
--   - January Medicare Advantage open-enrollment plan-change surge
--   - UnitedHealthcare -> Synapse broker-model migration
--   - Changes often discovered only when a claim is rejected for eligibility
--
-- SNOWFLAKE DIFFERENTIATOR:
--   One governed platform blends patient coverage, eligibility checks
--   (Office Ally), insurance-change events, and claims denials - the cross-domain
--   view that is impossible when this data lives in separate silos.
-- ============================================================================

USE ROLE DATA_ENGINEER;
USE DATABASE HOME_HEALTH_DEMO;
USE SCHEMA ANALYTICS;
USE WAREHOUSE HOME_HEALTH_ANALYTICS_WH;

-- ----------------------------------------------------------------------------
-- 1. Insurance-change backlog and aging
-- ----------------------------------------------------------------------------
CREATE OR REPLACE VIEW VW_INSURANCE_CHANGE_BACKLOG AS
SELECT
    ic.status,
    ic.change_type,
    COUNT(*) as change_count,
    COUNT(CASE WHEN ic.status IN ('OPEN','IN_PROGRESS') THEN 1 END) as backlog_count,
    COUNT(CASE WHEN ic.timely_filing_at_risk THEN 1 END) as timely_filing_at_risk_count,
    ROUND(AVG(ic.days_pending), 1) as avg_days_pending,
    SUM(ic.revenue_at_risk) as total_revenue_at_risk,
    ROUND(AVG(ic.days_to_detect), 1) as avg_days_to_detect
FROM RAW_DATA.INSURANCE_CHANGES ic
GROUP BY ic.status, ic.change_type
ORDER BY backlog_count DESC;

-- Aging buckets for open/in-progress items
CREATE OR REPLACE VIEW VW_INSURANCE_CHANGE_AGING AS
SELECT
    CASE
        WHEN days_pending <= 15 THEN '0-15 days'
        WHEN days_pending <= 30 THEN '16-30 days'
        WHEN days_pending <= 60 THEN '31-60 days'
        ELSE '60+ days'
    END as aging_bucket,
    COUNT(*) as items,
    SUM(revenue_at_risk) as revenue_at_risk,
    COUNT(CASE WHEN timely_filing_at_risk THEN 1 END) as at_risk_of_timely_filing
FROM RAW_DATA.INSURANCE_CHANGES
WHERE status IN ('OPEN','IN_PROGRESS')
GROUP BY 1
ORDER BY MIN(days_pending);

-- ----------------------------------------------------------------------------
-- 2. Plan-change seasonality (the January open-enrollment surge)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE VIEW VW_INSURANCE_CHANGE_SEASONALITY AS
SELECT
    TO_CHAR(effective_date, 'YYYY-MM') as change_month,
    COUNT(*) as changes,
    COUNT(CASE WHEN change_type LIKE '%MA%' THEN 1 END) as ma_related_changes,
    COUNT(CASE WHEN is_synapse_related THEN 1 END) as synapse_related,
    SUM(revenue_at_risk) as revenue_at_risk
FROM RAW_DATA.INSURANCE_CHANGES
GROUP BY 1
ORDER BY 1;

-- ----------------------------------------------------------------------------
-- 3. Detection source - proactive vs. discovered via claim rejection
-- ----------------------------------------------------------------------------
CREATE OR REPLACE VIEW VW_INSURANCE_CHANGE_DETECTION AS
SELECT
    detection_source,
    COUNT(*) as changes,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 1) as pct_of_total,
    ROUND(AVG(days_to_detect), 1) as avg_days_to_detect,
    COUNT(CASE WHEN timely_filing_at_risk THEN 1 END) as timely_filing_at_risk,
    SUM(revenue_at_risk) as revenue_at_risk
FROM RAW_DATA.INSURANCE_CHANGES
GROUP BY detection_source
ORDER BY changes DESC;

-- ----------------------------------------------------------------------------
-- 4. Eligibility check success (Office Ally) by payer and team
-- ----------------------------------------------------------------------------
CREATE OR REPLACE VIEW VW_ELIGIBILITY_SUCCESS AS
SELECT
    e.payer_code,
    e.resource_team,
    COUNT(*) as total_checks,
    COUNT(CASE WHEN e.result = 'ELIGIBLE' THEN 1 END) as eligible,
    COUNT(CASE WHEN e.result = 'INACTIVE' THEN 1 END) as inactive,
    COUNT(CASE WHEN e.result = 'NEEDS_INFO' THEN 1 END) as needs_info,
    ROUND(COUNT(CASE WHEN e.result = 'ELIGIBLE' THEN 1 END) * 100.0 / NULLIF(COUNT(*), 0), 1) as eligible_rate_pct,
    ROUND(COUNT(CASE WHEN e.rework_needed THEN 1 END) * 100.0 / NULLIF(COUNT(*), 0), 1) as rework_rate_pct,
    ROUND(AVG(e.response_time_seconds), 1) as avg_response_seconds,
    COUNT(CASE WHEN e.plan_changed_flag THEN 1 END) as plan_changes_detected
FROM RAW_DATA.ELIGIBILITY_CHECKS e
GROUP BY e.payer_code, e.resource_team
ORDER BY total_checks DESC;

-- ----------------------------------------------------------------------------
-- 5. Eligibility staff / resource performance
-- ----------------------------------------------------------------------------
CREATE OR REPLACE VIEW VW_ELIGIBILITY_STAFF_PERFORMANCE AS
SELECT
    e.assigned_resource,
    e.resource_team,
    COUNT(*) as checks_handled,
    ROUND(COUNT(CASE WHEN e.result = 'ELIGIBLE' THEN 1 END) * 100.0 / NULLIF(COUNT(*), 0), 1) as verified_rate_pct,
    ROUND(COUNT(CASE WHEN e.rework_needed THEN 1 END) * 100.0 / NULLIF(COUNT(*), 0), 1) as rework_rate_pct,
    ROUND(AVG(e.response_time_seconds), 1) as avg_response_seconds,
    ROUND(COUNT(CASE WHEN e.auto_verified THEN 1 END) * 100.0 / NULLIF(COUNT(*), 0), 1) as auto_verified_pct
FROM RAW_DATA.ELIGIBILITY_CHECKS e
GROUP BY e.assigned_resource, e.resource_team
ORDER BY checks_handled DESC;

-- ----------------------------------------------------------------------------
-- 6. Timely-filing revenue at risk by location / state
-- ----------------------------------------------------------------------------
CREATE OR REPLACE VIEW VW_TIMELY_FILING_RISK AS
SELECT
    l.state,
    l.region,
    ic.location_id,
    l.location_name,
    COUNT(*) as open_changes,
    COUNT(CASE WHEN ic.timely_filing_at_risk THEN 1 END) as at_risk_items,
    SUM(CASE WHEN ic.timely_filing_at_risk THEN ic.revenue_at_risk ELSE 0 END) as revenue_at_risk,
    ROUND(AVG(ic.days_pending), 1) as avg_days_pending
FROM RAW_DATA.INSURANCE_CHANGES ic
JOIN RAW_DATA.LOCATIONS l ON ic.location_id = l.location_id
WHERE ic.status IN ('OPEN','IN_PROGRESS')
GROUP BY l.state, l.region, ic.location_id, l.location_name
ORDER BY revenue_at_risk DESC;

-- ----------------------------------------------------------------------------
-- 7. Synapse / broker-model migration impact
-- ----------------------------------------------------------------------------
CREATE OR REPLACE VIEW VW_SYNAPSE_IMPACT AS
SELECT
    TO_CHAR(effective_date, 'YYYY-MM') as change_month,
    COUNT(*) as synapse_changes,
    COUNT(CASE WHEN detection_source = 'Claim Rejection' THEN 1 END) as found_via_rejection,
    SUM(revenue_at_risk) as revenue_at_risk,
    ROUND(AVG(days_to_detect), 1) as avg_days_to_detect
FROM RAW_DATA.INSURANCE_CHANGES
WHERE is_synapse_related
GROUP BY 1
ORDER BY 1;

-- ----------------------------------------------------------------------------
-- 8. Insurance-change -> denial linkage (eligibility-driven denials)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE VIEW VW_ELIGIBILITY_DRIVEN_DENIALS AS
SELECT
    d.payer_name,
    d.denial_code,
    d.denial_reason,
    COUNT(*) as denials,
    SUM(d.denied_amount) as denied_amount
FROM RAW_DATA.CLAIMS_DENIALS d
WHERE d.root_cause = 'Eligibility'
GROUP BY d.payer_name, d.denial_code, d.denial_reason
ORDER BY denials DESC;

-- Grants
GRANT SELECT ON ALL VIEWS IN SCHEMA ANALYTICS TO ROLE BILLING_ADMIN;
GRANT SELECT ON ALL VIEWS IN SCHEMA ANALYTICS TO ROLE ANALYST;
GRANT SELECT ON ALL VIEWS IN SCHEMA ANALYTICS TO ROLE EXECUTIVE;

SELECT '✅ ELIGIBILITY & INSURANCE-CHANGE ANALYTICS CREATED' as status;
