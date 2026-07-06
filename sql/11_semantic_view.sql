-- ============================================================================
-- Home Health SnowDay Demo - Semantic View
-- ============================================================================
-- Creates a semantic view over Home Health's operational data for Cortex Analyst
--
-- SNOWFLAKE DIFFERENTIATOR:
--   Snowflake: Native SQL object, zero infrastructure, instant NL-to-SQL
--   Fabric: Requires Power BI semantic model (different tool, different team)
--   Databricks: No equivalent - must use notebooks or external tools
-- ============================================================================

USE ROLE ACCOUNTADMIN;
USE DATABASE HOME_HEALTH_DEMO;
USE SCHEMA ANALYTICS;
USE WAREHOUSE HOME_HEALTH_ANALYTICS_WH;

CREATE OR REPLACE SEMANTIC VIEW SV_HOME_HEALTH_OPERATIONS
  TABLES (
    CLAIMS_SUBMISSIONS AS HOME_HEALTH_DEMO.RAW_DATA.CLAIMS_SUBMISSIONS
      PRIMARY KEY (claim_id)
      WITH SYNONYMS = ('claims', 'submissions', 'billing')
      COMMENT = 'Claims submitted to payers for DME equipment',
    CLAIMS_DENIALS AS HOME_HEALTH_DEMO.RAW_DATA.CLAIMS_DENIALS
      PRIMARY KEY (denial_id)
      WITH SYNONYMS = ('denials', 'rejected claims', 'denied')
      COMMENT = 'Claims that were denied by payers',
    DENIAL_APPEALS AS HOME_HEALTH_DEMO.RAW_DATA.DENIAL_APPEALS
      PRIMARY KEY (appeal_id)
      WITH SYNONYMS = ('appeals', 'rework', 'overturned')
      COMMENT = 'Appeals filed against denied claims',
    LOCATIONS AS HOME_HEALTH_DEMO.RAW_DATA.LOCATIONS
      PRIMARY KEY (location_id)
      WITH SYNONYMS = ('centers', 'branches', 'offices', 'sites')
      COMMENT = 'Home Health operating center locations across 48 states',
    PAYER_CONTRACTS AS HOME_HEALTH_DEMO.RAW_DATA.PAYER_CONTRACTS
      PRIMARY KEY (contract_id)
      WITH SYNONYMS = ('payers', 'insurance', 'contracts')
      COMMENT = 'Insurance payer contracts and terms',
    SALES_REP_ACTIVITY AS HOME_HEALTH_DEMO.RAW_DATA.SALES_REP_ACTIVITY
      PRIMARY KEY (activity_id)
      WITH SYNONYMS = ('sales activities', 'rep visits', 'outreach', 'meetings')
      COMMENT = 'Sales representative activities and physician contacts',
    PHYSICIAN_REFERRALS AS HOME_HEALTH_DEMO.RAW_DATA.PHYSICIAN_REFERRALS
      PRIMARY KEY (referral_id)
      WITH SYNONYMS = ('referrals', 'orders', 'physician orders')
      COMMENT = 'Patient referrals from physicians for DME equipment',
    CMS_RESPIRATORY_CLAIMS AS HOME_HEALTH_DEMO.RAW_DATA.CMS_RESPIRATORY_CLAIMS
      PRIMARY KEY (cms_claim_id)
      WITH SYNONYMS = ('market data', 'CMS', 'medicare claims', 'TAM')
      COMMENT = 'CMS Medicare respiratory claims market data for territory analysis',
    CALL_DETAIL_RECORDS AS HOME_HEALTH_DEMO.RAW_DATA.CALL_DETAIL_RECORDS
      PRIMARY KEY (cdr_id)
      WITH SYNONYMS = ('calls', 'CDR', 'phone calls', 'call records')
      COMMENT = 'Call detail records from all phone systems (Avaya, Five9, RingCentral)',
    CALL_AGENT_PERFORMANCE AS HOME_HEALTH_DEMO.RAW_DATA.CALL_AGENT_PERFORMANCE
      PRIMARY KEY (agent_id)
      WITH SYNONYMS = ('agents', 'call center agents', 'agent metrics')
      COMMENT = 'Call center agent performance metrics',
    PATIENT_SATISFACTION AS HOME_HEALTH_DEMO.RAW_DATA.PATIENT_SATISFACTION
      PRIMARY KEY (survey_id)
      WITH SYNONYMS = ('surveys', 'CSAT', 'satisfaction', 'NPS')
      COMMENT = 'Post-interaction patient satisfaction surveys',
    PATIENTS AS HOME_HEALTH_DEMO.RAW_DATA.PATIENTS
      PRIMARY KEY (patient_id)
      WITH SYNONYMS = ('patients', 'members', 'beneficiaries')
      COMMENT = 'Patient master with current payer/plan and Medicare Advantage flag',
    INSURANCE_CHANGES AS HOME_HEALTH_DEMO.RAW_DATA.INSURANCE_CHANGES
      PRIMARY KEY (change_id)
      WITH SYNONYMS = ('insurance changes', 'coverage changes', 'plan changes', 'insurance turnover')
      COMMENT = 'Patient insurance/plan change events and coverage backlog',
    ELIGIBILITY_CHECKS AS HOME_HEALTH_DEMO.RAW_DATA.ELIGIBILITY_CHECKS
      PRIMARY KEY (check_id)
      WITH SYNONYMS = ('eligibility', 'eligibility checks', 'coverage verification', 'Office Ally')
      COMMENT = 'Eligibility verification transactions via the Office Ally clearinghouse',
    WORK_QUEUE_PRODUCTIVITY AS HOME_HEALTH_DEMO.RAW_DATA.WORK_QUEUE_PRODUCTIVITY
      PRIMARY KEY (item_id)
      WITH SYNONYMS = ('productivity', 'work queues', 'single pane of glass', 'CSR productivity')
      COMMENT = 'Cross-platform work-queue items for the productivity single pane of glass'
  )
  RELATIONSHIPS (
    denials_to_claims AS
      CLAIMS_DENIALS (claim_id) REFERENCES CLAIMS_SUBMISSIONS (claim_id),
    appeals_to_denials AS
      DENIAL_APPEALS (denial_id) REFERENCES CLAIMS_DENIALS (denial_id),
    claims_to_locations AS
      CLAIMS_SUBMISSIONS (location_id) REFERENCES LOCATIONS (location_id),
    denials_to_locations AS
      CLAIMS_DENIALS (location_id) REFERENCES LOCATIONS (location_id),
    sales_to_locations AS
      SALES_REP_ACTIVITY (location_id) REFERENCES LOCATIONS (location_id),
    referrals_to_locations AS
      PHYSICIAN_REFERRALS (location_id) REFERENCES LOCATIONS (location_id),
    calls_to_locations AS
      CALL_DETAIL_RECORDS (location_id) REFERENCES LOCATIONS (location_id),
    calls_to_agents AS
      CALL_DETAIL_RECORDS (agent_id) REFERENCES CALL_AGENT_PERFORMANCE (agent_id),
    changes_to_patients AS
      INSURANCE_CHANGES (patient_id) REFERENCES PATIENTS (patient_id),
    eligibility_to_patients AS
      ELIGIBILITY_CHECKS (patient_id) REFERENCES PATIENTS (patient_id),
    changes_to_locations AS
      INSURANCE_CHANGES (location_id) REFERENCES LOCATIONS (location_id),
    productivity_to_locations AS
      WORK_QUEUE_PRODUCTIVITY (location_id) REFERENCES LOCATIONS (location_id)
  )
  DIMENSIONS (
    CLAIMS_SUBMISSIONS.payer_code_dim AS payer_code
      COMMENT = 'Payer Code',
    CLAIMS_SUBMISSIONS.payer_name_dim AS payer_name
      COMMENT = 'Payer Name',
    CLAIMS_SUBMISSIONS.equipment_category_dim AS equipment_category
      COMMENT = 'Equipment Category',
    CLAIMS_SUBMISSIONS.hcpcs_code_dim AS hcpcs_code
      COMMENT = 'HCPCS Code',
    CLAIMS_SUBMISSIONS.claim_status_dim AS claim_status
      COMMENT = 'Claim Status',
    CLAIMS_SUBMISSIONS.submission_date_dim AS submission_date
      COMMENT = 'Submission Date',
    CLAIMS_DENIALS.denial_code_dim AS denial_code
      COMMENT = 'Denial Code',
    CLAIMS_DENIALS.denial_category_dim AS denial_category
      COMMENT = 'Denial Category',
    CLAIMS_DENIALS.root_cause_dim AS root_cause
      COMMENT = 'Root Cause',
    CLAIMS_DENIALS.priority_dim AS priority
      COMMENT = 'Denial Priority',
    LOCATIONS.state_dim AS state
      COMMENT = 'State',
    LOCATIONS.region_dim AS region
      COMMENT = 'Region',
    LOCATIONS.city_dim AS city
      COMMENT = 'City',
    SALES_REP_ACTIVITY.territory_dim AS territory
      COMMENT = 'Territory',
    SALES_REP_ACTIVITY.activity_type_dim AS activity_type
      COMMENT = 'Activity Type',
    SALES_REP_ACTIVITY.rep_name_dim AS rep_name
      COMMENT = 'Rep Name',
    PHYSICIAN_REFERRALS.physician_specialty_dim AS physician_specialty
      COMMENT = 'Physician Specialty',
    PHYSICIAN_REFERRALS.referral_source_dim AS referral_source
      COMMENT = 'Referral Source',
    CALL_DETAIL_RECORDS.phone_system_dim AS phone_system
      COMMENT = 'Phone System',
    CALL_DETAIL_RECORDS.call_type_dim AS call_type
      COMMENT = 'Call Type',
    CALL_DETAIL_RECORDS.direction_dim AS direction
      COMMENT = 'Call Direction',
    CALL_DETAIL_RECORDS.queue_name_dim AS queue_name
      COMMENT = 'Queue Name',
    CALL_DETAIL_RECORDS.call_date_dim AS call_date
      COMMENT = 'Call Date',
    PATIENTS.current_payer_code_dim AS current_payer_code
      COMMENT = 'Patient Current Payer',
    PATIENTS.current_plan_type_dim AS current_plan_type
      COMMENT = 'Patient Current Plan Type',
    PATIENTS.is_medicare_advantage_dim AS is_medicare_advantage
      COMMENT = 'Medicare Advantage Flag',
    PATIENTS.assigned_broker_dim AS assigned_broker
      COMMENT = 'Assigned Broker (e.g., Synapse)',
    INSURANCE_CHANGES.change_type_dim AS change_type
      COMMENT = 'Insurance Change Type',
    INSURANCE_CHANGES.detection_source_dim AS detection_source
      COMMENT = 'How the Change Was Detected',
    INSURANCE_CHANGES.change_status_dim AS status
      COMMENT = 'Insurance Change Work Status',
    INSURANCE_CHANGES.effective_date_dim AS effective_date
      COMMENT = 'Change Effective Date',
    ELIGIBILITY_CHECKS.result_dim AS result
      COMMENT = 'Eligibility Check Result',
    ELIGIBILITY_CHECKS.resource_team_dim AS resource_team
      COMMENT = 'Eligibility Team',
    ELIGIBILITY_CHECKS.clearinghouse_dim AS clearinghouse
      COMMENT = 'Clearinghouse (Office Ally)',
    ELIGIBILITY_CHECKS.check_date_dim AS check_date
      COMMENT = 'Eligibility Check Date',
    WORK_QUEUE_PRODUCTIVITY.function_area_dim AS function_area
      COMMENT = 'Function Area',
    WORK_QUEUE_PRODUCTIVITY.source_platform_dim AS source_platform
      COMMENT = 'Source Platform',
    WORK_QUEUE_PRODUCTIVITY.team_dim AS team
      COMMENT = 'Productivity Team',
    WORK_QUEUE_PRODUCTIVITY.wq_status_dim AS status
      COMMENT = 'Work Item Status'
  )
  METRICS (
    CLAIMS_SUBMISSIONS.denial_rate AS
      COUNT(CASE WHEN claim_status = 'DENIED' THEN 1 END) * 100.0 / NULLIF(COUNT(*), 0)
      COMMENT = 'Percentage of claims denied',
    CLAIMS_SUBMISSIONS.clean_claim_rate AS
      COUNT(CASE WHEN claim_status = 'PAID' AND paid_amount > 0 THEN 1 END) * 100.0 / NULLIF(COUNT(*), 0)
      COMMENT = 'Percentage of claims paid on first submission',
    CLAIMS_SUBMISSIONS.days_in_ar AS
      AVG(DATEDIFF(day, submission_date, adjudication_date))
      COMMENT = 'Average days from submission to adjudication',
    CLAIMS_SUBMISSIONS.total_billed AS
      SUM(billed_amount)
      COMMENT = 'Total billed amount in dollars',
    CLAIMS_DENIALS.total_denied_amount AS
      SUM(denied_amount)
      COMMENT = 'Total dollar amount of denied claims',
    SALES_REP_ACTIVITY.conversion_rate AS
      COUNT(CASE WHEN referral_generated THEN 1 END) * 100.0 / NULLIF(COUNT(*), 0)
      COMMENT = 'Percentage of sales activities generating referrals',
    PHYSICIAN_REFERRALS.total_referrals AS
      COUNT(*)
      COMMENT = 'Total number of physician referrals',
    PHYSICIAN_REFERRALS.referral_revenue AS
      SUM(revenue)
      COMMENT = 'Total revenue from referrals',
    CALL_DETAIL_RECORDS.average_handle_time AS
      AVG(handle_time_seconds)
      COMMENT = 'Average call handle time in seconds',
    CALL_DETAIL_RECORDS.first_call_resolution_rate AS
      COUNT(CASE WHEN first_call_resolution THEN 1 END) * 100.0 / NULLIF(COUNT(CASE WHEN NOT abandoned THEN 1 END), 0)
      COMMENT = 'Percentage of calls resolved on first contact',
    CALL_DETAIL_RECORDS.abandonment_rate AS
      COUNT(CASE WHEN abandoned THEN 1 END) * 100.0 / NULLIF(COUNT(*), 0)
      COMMENT = 'Percentage of calls abandoned before agent answer',
    CALL_DETAIL_RECORDS.average_speed_of_answer AS
      AVG(wait_time_seconds)
      COMMENT = 'Average wait time in seconds',
    CALL_DETAIL_RECORDS.service_level AS
      COUNT(CASE WHEN wait_time_seconds <= 20 THEN 1 END) * 100.0 / NULLIF(COUNT(CASE WHEN direction = 'Inbound' THEN 1 END), 0)
      COMMENT = 'Percentage of calls answered within 20 seconds',
    INSURANCE_CHANGES.coverage_backlog_count AS
      COUNT(CASE WHEN status IN ('OPEN','IN_PROGRESS') THEN 1 END)
      COMMENT = 'Count of open/in-progress insurance changes (backlog)',
    INSURANCE_CHANGES.plan_change_count AS
      COUNT(*)
      COMMENT = 'Total insurance/plan changes',
    INSURANCE_CHANGES.timely_filing_at_risk_amount AS
      SUM(CASE WHEN timely_filing_at_risk THEN revenue_at_risk ELSE 0 END)
      COMMENT = 'Revenue at risk of missing timely filing',
    INSURANCE_CHANGES.avg_days_pending AS
      AVG(days_pending)
      COMMENT = 'Average days an insurance change has been pending',
    ELIGIBILITY_CHECKS.eligibility_success_rate AS
      COUNT(CASE WHEN result = 'ELIGIBLE' THEN 1 END) * 100.0 / NULLIF(COUNT(*), 0)
      COMMENT = 'Percentage of eligibility checks returning eligible',
    ELIGIBILITY_CHECKS.eligibility_rework_rate AS
      COUNT(CASE WHEN rework_needed THEN 1 END) * 100.0 / NULLIF(COUNT(*), 0)
      COMMENT = 'Percentage of eligibility checks requiring rework',
    WORK_QUEUE_PRODUCTIVITY.productivity_sla_rate AS
      COUNT(CASE WHEN sla_met THEN 1 END) * 100.0 / NULLIF(COUNT(CASE WHEN status = 'COMPLETED' THEN 1 END), 0)
      COMMENT = 'SLA attainment rate on completed work items',
    WORK_QUEUE_PRODUCTIVITY.avg_productivity_score AS
      AVG(productivity_score)
      COMMENT = 'Average CSR productivity score'
  )

  COMMENT = 'Semantic view for Home Health DME operations covering eligibility & insurance changes, denials, sales, call center, and productivity'

  AI_VERIFIED_QUERIES (
    overall_denial_rate AS (
      QUESTION 'What is the overall denial rate?'
      SQL 'SELECT ROUND(COUNT(CASE WHEN claim_status = $$DENIED$$ THEN 1 END) * 100.0 / COUNT(*), 2) as denial_rate FROM HOME_HEALTH_DEMO.RAW_DATA.CLAIMS_SUBMISSIONS'
    ),
    denial_rate_by_payer AS (
      QUESTION 'Show denial rate by payer'
      SQL 'SELECT payer_name, COUNT(*) as total_claims, COUNT(CASE WHEN claim_status = $$DENIED$$ THEN 1 END) as denied, ROUND(COUNT(CASE WHEN claim_status = $$DENIED$$ THEN 1 END) * 100.0 / COUNT(*), 2) as denial_rate_pct FROM HOME_HEALTH_DEMO.RAW_DATA.CLAIMS_SUBMISSIONS GROUP BY payer_name ORDER BY denial_rate_pct DESC'
    ),
    top_denial_reasons AS (
      QUESTION 'What are the top denial reasons?'
      SQL 'SELECT denial_code, denial_reason, root_cause, COUNT(*) as count, SUM(denied_amount) as total_denied FROM HOME_HEALTH_DEMO.RAW_DATA.CLAIMS_DENIALS GROUP BY denial_code, denial_reason, root_cause ORDER BY count DESC LIMIT 10'
    ),
    abandoned_calls_last_month AS (
      QUESTION 'How many calls were abandoned last month?'
      SQL 'SELECT COUNT(CASE WHEN abandoned THEN 1 END) as abandoned_calls, COUNT(*) as total_calls, ROUND(COUNT(CASE WHEN abandoned THEN 1 END) * 100.0 / COUNT(*), 2) as abandonment_rate FROM HOME_HEALTH_DEMO.RAW_DATA.CALL_DETAIL_RECORDS WHERE call_date >= DATEADD(month, -1, CURRENT_DATE())'
    ),
    top_sales_reps_by_referrals AS (
      QUESTION 'Which sales reps generated the most referrals?'
      SQL 'SELECT rep_name, territory, COUNT(CASE WHEN referral_generated THEN 1 END) as referrals, COUNT(*) as activities, ROUND(COUNT(CASE WHEN referral_generated THEN 1 END) * 100.0 / COUNT(*), 2) as conversion_rate FROM HOME_HEALTH_DEMO.RAW_DATA.SALES_REP_ACTIVITY GROUP BY rep_name, territory ORDER BY referrals DESC LIMIT 10'
    ),
    insurance_change_backlog AS (
      QUESTION 'How many insurance changes are in the backlog?'
      SQL 'SELECT COUNT(*) as backlog FROM HOME_HEALTH_DEMO.RAW_DATA.INSURANCE_CHANGES WHERE status IN ($$OPEN$$, $$IN_PROGRESS$$)'
    ),
    eligibility_success_by_team AS (
      QUESTION 'What is the eligibility verification rate by team?'
      SQL 'SELECT resource_team, ROUND(COUNT(CASE WHEN result = $$ELIGIBLE$$ THEN 1 END) * 100.0 / COUNT(*), 1) as eligible_rate FROM HOME_HEALTH_DEMO.RAW_DATA.ELIGIBILITY_CHECKS GROUP BY resource_team ORDER BY eligible_rate DESC'
    ),
    insurance_changes_by_month AS (
      QUESTION 'Show insurance changes by month'
      SQL 'SELECT TO_CHAR(effective_date, $$YYYY-MM$$) as change_month, COUNT(*) as changes FROM HOME_HEALTH_DEMO.RAW_DATA.INSURANCE_CHANGES GROUP BY 1 ORDER BY 1'
    ),
    productivity_by_platform AS (
      QUESTION 'What is productivity by platform?'
      SQL 'SELECT function_area, COUNT(*) as items, ROUND(AVG(productivity_score), 1) as avg_score FROM HOME_HEALTH_DEMO.RAW_DATA.WORK_QUEUE_PRODUCTIVITY GROUP BY function_area ORDER BY items DESC'
    )
  );

GRANT SELECT ON SEMANTIC VIEW SV_HOME_HEALTH_OPERATIONS TO ROLE BILLING_ADMIN;
GRANT SELECT ON SEMANTIC VIEW SV_HOME_HEALTH_OPERATIONS TO ROLE SALES_MANAGER;
GRANT SELECT ON SEMANTIC VIEW SV_HOME_HEALTH_OPERATIONS TO ROLE CALL_CENTER_LEAD;
GRANT SELECT ON SEMANTIC VIEW SV_HOME_HEALTH_OPERATIONS TO ROLE ANALYST;
GRANT SELECT ON SEMANTIC VIEW SV_HOME_HEALTH_OPERATIONS TO ROLE EXECUTIVE;

SELECT '✅ SEMANTIC VIEW CREATED: SV_HOME_HEALTH_OPERATIONS' as status;
