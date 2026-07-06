-- ============================================================================
-- Home Health SnowDay Demo - Single Pane of Glass / Productivity Analytics
-- ============================================================================
-- USE CASE 5 (per Jeremy): a "single pane of glass" across all organizational
-- queues to measure function and productivity (e.g., CSR quality and
-- productivity) by unifying work items from 6+ platforms:
--   Billing System, Eligibility Portal, Denials Workqueue, Referral Intake,
--   Call Center CTI, Supply Reorder.
--
-- SNOWFLAKE DIFFERENTIATOR:
--   A normalized, unified productivity model across disparate systems - the
--   cross-platform visibility Lincare cannot get today because each queue lives
--   in its own tool.
-- ============================================================================

USE ROLE DATA_ENGINEER;
USE DATABASE HOME_HEALTH_DEMO;
USE SCHEMA ANALYTICS;
USE WAREHOUSE HOME_HEALTH_ANALYTICS_WH;

-- ----------------------------------------------------------------------------
-- 1. Unified productivity by function area / platform (the single pane)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE VIEW VW_PRODUCTIVITY_UNIFIED AS
SELECT
    w.function_area,
    w.source_platform,
    COUNT(*) as total_items,
    COUNT(CASE WHEN w.status = 'COMPLETED' THEN 1 END) as completed,
    COUNT(CASE WHEN w.status IN ('IN_PROGRESS','PENDING') THEN 1 END) as open_items,
    COUNT(CASE WHEN w.status = 'ESCALATED' THEN 1 END) as escalated,
    ROUND(COUNT(CASE WHEN w.status = 'COMPLETED' THEN 1 END) * 100.0 / NULLIF(COUNT(*), 0), 1) as completion_rate_pct,
    ROUND(AVG(w.handle_minutes), 1) as avg_handle_minutes,
    ROUND(AVG(w.productivity_score), 1) as avg_productivity_score,
    ROUND(COUNT(CASE WHEN w.sla_met THEN 1 END) * 100.0 /
          NULLIF(COUNT(CASE WHEN w.status = 'COMPLETED' THEN 1 END), 0), 1) as sla_attainment_pct
FROM RAW_DATA.WORK_QUEUE_PRODUCTIVITY w
GROUP BY w.function_area, w.source_platform
ORDER BY total_items DESC;

-- ----------------------------------------------------------------------------
-- 2. CSR productivity ranking (quality + productivity per rep)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE VIEW VW_CSR_PRODUCTIVITY_RANKING AS
SELECT
    w.csr_id,
    w.csr_name,
    w.team,
    COUNT(*) as items_handled,
    COUNT(CASE WHEN w.status = 'COMPLETED' THEN 1 END) as completed,
    ROUND(COUNT(CASE WHEN w.status = 'COMPLETED' THEN 1 END) * 100.0 / NULLIF(COUNT(*), 0), 1) as completion_rate_pct,
    ROUND(AVG(w.handle_minutes), 1) as avg_handle_minutes,
    ROUND(AVG(w.productivity_score), 1) as avg_productivity_score,
    ROUND(COUNT(CASE WHEN w.sla_met THEN 1 END) * 100.0 /
          NULLIF(COUNT(CASE WHEN w.status = 'COMPLETED' THEN 1 END), 0), 1) as sla_attainment_pct
FROM RAW_DATA.WORK_QUEUE_PRODUCTIVITY w
GROUP BY w.csr_id, w.csr_name, w.team
ORDER BY avg_productivity_score DESC;

-- ----------------------------------------------------------------------------
-- 3. Team productivity rollup
-- ----------------------------------------------------------------------------
CREATE OR REPLACE VIEW VW_TEAM_PRODUCTIVITY AS
SELECT
    w.team,
    COUNT(DISTINCT w.csr_id) as csr_count,
    COUNT(*) as total_items,
    ROUND(COUNT(*) * 1.0 / NULLIF(COUNT(DISTINCT w.csr_id), 0), 1) as items_per_csr,
    ROUND(AVG(w.productivity_score), 1) as avg_productivity_score,
    ROUND(COUNT(CASE WHEN w.sla_met THEN 1 END) * 100.0 /
          NULLIF(COUNT(CASE WHEN w.status = 'COMPLETED' THEN 1 END), 0), 1) as sla_attainment_pct
FROM RAW_DATA.WORK_QUEUE_PRODUCTIVITY w
GROUP BY w.team
ORDER BY avg_productivity_score DESC;

-- ----------------------------------------------------------------------------
-- 4. Queue backlog by platform (open + escalated)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE VIEW VW_QUEUE_BACKLOG AS
SELECT
    w.queue_name,
    w.function_area,
    COUNT(CASE WHEN w.status IN ('IN_PROGRESS','PENDING') THEN 1 END) as open_items,
    COUNT(CASE WHEN w.status = 'ESCALATED' THEN 1 END) as escalated,
    COUNT(CASE WHEN w.priority = 'HIGH' AND w.status <> 'COMPLETED' THEN 1 END) as high_priority_open
FROM RAW_DATA.WORK_QUEUE_PRODUCTIVITY w
GROUP BY w.queue_name, w.function_area
ORDER BY open_items DESC;

-- ----------------------------------------------------------------------------
-- 5. Weekly throughput trend across all platforms
-- ----------------------------------------------------------------------------
CREATE OR REPLACE VIEW VW_PRODUCTIVITY_WEEKLY_TREND AS
SELECT
    DATE_TRUNC('week', w.created_date)::DATE as week,
    w.function_area,
    COUNT(*) as items_created,
    COUNT(CASE WHEN w.status = 'COMPLETED' THEN 1 END) as items_completed
FROM RAW_DATA.WORK_QUEUE_PRODUCTIVITY w
GROUP BY 1, 2
ORDER BY 1, 2;

-- ----------------------------------------------------------------------------
-- 6. Productivity by location / state
-- ----------------------------------------------------------------------------
CREATE OR REPLACE VIEW VW_PRODUCTIVITY_BY_LOCATION AS
SELECT
    l.state,
    l.region,
    COUNT(*) as total_items,
    ROUND(AVG(w.productivity_score), 1) as avg_productivity_score,
    ROUND(COUNT(CASE WHEN w.sla_met THEN 1 END) * 100.0 /
          NULLIF(COUNT(CASE WHEN w.status = 'COMPLETED' THEN 1 END), 0), 1) as sla_attainment_pct
FROM RAW_DATA.WORK_QUEUE_PRODUCTIVITY w
JOIN RAW_DATA.LOCATIONS l ON w.location_id = l.location_id
GROUP BY l.state, l.region
ORDER BY total_items DESC;

-- Grants
GRANT SELECT ON ALL VIEWS IN SCHEMA ANALYTICS TO ROLE ANALYST;
GRANT SELECT ON ALL VIEWS IN SCHEMA ANALYTICS TO ROLE EXECUTIVE;
GRANT SELECT ON ALL VIEWS IN SCHEMA ANALYTICS TO ROLE BILLING_ADMIN;

SELECT '✅ PRODUCTIVITY / SINGLE-PANE ANALYTICS CREATED' as status;
