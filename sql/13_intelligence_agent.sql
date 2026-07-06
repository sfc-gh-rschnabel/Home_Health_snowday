-- ============================================================================
-- Home Health SnowDay Demo - Snowflake Intelligence Agent
-- ============================================================================
-- Creates a Snowflake Intelligence Agent combining Cortex Analyst + Cortex Search
--
-- SNOWFLAKE DIFFERENTIATOR:
--   Snowflake: Single CREATE AGENT DDL = enterprise AI assistant
--   Fabric: Copilot Studio + Azure AI Search + Power BI + custom integration (weeks)
--   Databricks: Mosaic AI Agent Framework + Vector Search + model serving (weeks)
-- ============================================================================

USE ROLE ACCOUNTADMIN;
USE DATABASE HOME_HEALTH_DEMO;
USE WAREHOUSE HOME_HEALTH_ANALYTICS_WH;

-- ============================================================================
-- STEP 1: CREATE AGENT DATABASE/SCHEMA
-- ============================================================================

CREATE DATABASE IF NOT EXISTS SNOWFLAKE_INTELLIGENCE;
GRANT USAGE ON DATABASE SNOWFLAKE_INTELLIGENCE TO ROLE PUBLIC;

CREATE SCHEMA IF NOT EXISTS SNOWFLAKE_INTELLIGENCE.AGENTS;
GRANT USAGE ON SCHEMA SNOWFLAKE_INTELLIGENCE.AGENTS TO ROLE PUBLIC;
GRANT CREATE AGENT ON SCHEMA SNOWFLAKE_INTELLIGENCE.AGENTS TO ROLE ACCOUNTADMIN;

-- ============================================================================
-- STEP 2: CREATE THE HOME_HEALTH INTELLIGENCE AGENT
-- ============================================================================

CREATE OR REPLACE AGENT SNOWFLAKE_INTELLIGENCE.AGENTS.HOME_HEALTH_OPERATIONS_AGENT
    COMMENT = 'Home Health DME Operations Intelligence Agent - Combines structured data analytics (Cortex Analyst) with policy/procedure search (Cortex Search) for denials management, sales analytics, and call center operations.'
    PROFILE = '{"display_name": "Home Health Operations Assistant", "avatar": "healthcare", "color": "#0066CC"}'
    FROM SPECIFICATION $$
    {
        "models": {
            "orchestration": "claude-4-sonnet"
        },
        "instructions": {
            "orchestration": "You are Home Health's operations intelligence assistant helping the eligibility, revenue cycle, sales, call center, and operations teams make data-driven decisions. Use the home_health_data tool to query structured operational data including patient coverage, insurance/plan changes and the coverage backlog, eligibility checks (Office Ally), claims, denials, sales activities, physician referrals, call center metrics, cross-platform work-queue productivity, and location performance. Use the policy_search tool to find Home Health policies, procedures, eligibility-verification and insurance-change SOPs, billing rules, SLA standards, and compliance guidelines. When asked about targets or benchmarks, search the policy documents. When asked for specific numbers, trends, or comparisons, query the structured data. For questions about 'why' or 'what should we do', combine both tools.",
            "response": "Provide clear, actionable insights for healthcare operations professionals. When presenting data, explain the business impact (e.g., denied revenue = dollars at risk). Reference specific policy numbers and targets when applicable. Format numbers as currency or percentages appropriately. For denial-related questions, always mention the root cause and recommended action. For sales questions, connect to market opportunity. For call center questions, relate to SLA compliance and patient experience. Suggest next steps or areas for investigation.",
            "system": "You are a knowledgeable DME (Durable Medical Equipment) operations assistant for Home Health Holdings, the largest US distributor of respiratory homecare equipment. Home Health serves 1.8 million patients annually across 700+ locations in 48 states. You help billing administrators reduce denials, sales managers optimize territory coverage, and call center leads improve service metrics. Always maintain HIPAA compliance - never expose individual patient identifiers. Use industry-standard DME terminology (HCPCS codes, CMN, CARC/RARC codes, AHI, etc.)."
        },
        "tools": [
            {
                "tool_spec": {
                    "type": "cortex_analyst_text_to_sql",
                    "name": "home_health_data",
                    "description": "Query Home Health's operational data including: patient coverage and Medicare Advantage status, insurance/plan change events and the coverage backlog (including Synapse/broker migrations and timely-filing risk), eligibility checks via Office Ally (eligible/inactive rates, rework, team performance), claims submissions and payment status, denial rates and root causes by payer/location/equipment, appeal outcomes and recovery rates, sales rep activities and conversion rates, physician referral pipeline, CMS market penetration data, call detail records from all phone systems (Avaya, Five9, RingCentral), agent performance metrics, patient satisfaction scores, cross-platform work-queue productivity (single pane of glass), and location health scores. Use this for questions about counts, trends, averages, comparisons, rankings, backlog, and any quantitative analysis."
                }
            },
            {
                "tool_spec": {
                    "type": "cortex_search",
                    "name": "policy_search",
                    "description": "Search Home Health's policy documents including: claims submission guidelines and HCPCS code requirements, denial appeal procedures and timelines, Medicare CMN (Certificate of Medical Necessity) requirements, equipment authorization and delivery procedures, call center SLA standards and quality scores, sales territory assignment policies, HIPAA compliance rules, payer-specific billing rules for Medicare/Medicaid/commercial, quality metrics definitions and calculation methods, and referral management guidelines. Use this for questions about policies, procedures, targets, compliance requirements, and best practices."
                }
            }
        ],
        "tool_resources": {
            "home_health_data": {
                "semantic_view": "HOME_HEALTH_DEMO.ANALYTICS.SV_HOME_HEALTH_OPERATIONS",
                "execution_environment": {
                    "type": "warehouse",
                    "warehouse": "HOME_HEALTH_ANALYTICS_WH"
                },
                "query_timeout": 120
            },
            "policy_search": {
                "search_service": "HOME_HEALTH_DEMO.DOCUMENTS.HOME_HEALTH_POLICY_SEARCH",
                "max_results": 10,
                "columns": ["chunk_content", "document_title", "policy_number", "department", "document_type"]
            }
        },
        "sample_prompts": [
            "How many insurance changes are currently in the backlog?",
            "Show insurance changes by month - when is the surge?",
            "What is our eligibility verification rate by team?",
            "How many coverage changes were found only via a rejected claim?",
            "How much revenue is at risk of missing timely filing?",
            "What is the Synapse/broker migration impact by month?",
            "What is our overall denial rate over the last 6 months?",
            "Show me denial rates by payer, sorted highest to lowest",
            "How many referrals did our top 5 sales reps generate?",
            "What is our call abandonment rate by phone system?",
            "What is productivity and SLA attainment by platform?",
            "What are the CMN requirements for oxygen equipment?",
            "What is the timely filing limit for Medicare claims?",
            "What is the eligibility verification process per policy?",
            "What documentation is needed to appeal a CO-16 denial?",
            "Which locations have the most coverage revenue at risk - what should we do?"
        ]
    }
    $$;

-- ============================================================================
-- STEP 3: GRANT ACCESS
-- ============================================================================

GRANT USAGE ON AGENT SNOWFLAKE_INTELLIGENCE.AGENTS.HOME_HEALTH_OPERATIONS_AGENT TO ROLE PUBLIC;
GRANT USAGE ON AGENT SNOWFLAKE_INTELLIGENCE.AGENTS.HOME_HEALTH_OPERATIONS_AGENT TO ROLE BILLING_ADMIN;
GRANT USAGE ON AGENT SNOWFLAKE_INTELLIGENCE.AGENTS.HOME_HEALTH_OPERATIONS_AGENT TO ROLE SALES_MANAGER;
GRANT USAGE ON AGENT SNOWFLAKE_INTELLIGENCE.AGENTS.HOME_HEALTH_OPERATIONS_AGENT TO ROLE CALL_CENTER_LEAD;
GRANT USAGE ON AGENT SNOWFLAKE_INTELLIGENCE.AGENTS.HOME_HEALTH_OPERATIONS_AGENT TO ROLE ANALYST;
GRANT USAGE ON AGENT SNOWFLAKE_INTELLIGENCE.AGENTS.HOME_HEALTH_OPERATIONS_AGENT TO ROLE EXECUTIVE;

-- ============================================================================
-- STEP 4: VERIFY
-- ============================================================================

SHOW AGENTS IN SCHEMA SNOWFLAKE_INTELLIGENCE.AGENTS;
DESCRIBE AGENT SNOWFLAKE_INTELLIGENCE.AGENTS.HOME_HEALTH_OPERATIONS_AGENT;

-- ============================================================================
-- STEP 5: EXAMPLE QUERIES TO TEST
-- ============================================================================

-- Structured data queries (Cortex Analyst):
-- "What is our overall denial rate for Q1 2026?"
-- "Show me denial rates by payer, sorted highest to lowest"
-- "Which locations have the highest denial rates?"
-- "How many referrals did our top 5 sales reps generate?"
-- "What is our call abandonment rate by phone system?"
-- "Show me the average handle time trend by week"

-- Policy search queries (Cortex Search):
-- "What are the CMN requirements for oxygen equipment?"
-- "What is the timely filing limit for Medicare claims?"
-- "What is our target denial rate?"
-- "What are the SLA standards for the billing queue?"
-- "What documentation is needed to appeal a CO-16 denial?"

-- Combined queries (both tools):
-- "What is our current denial rate and what is the target per policy?"
-- "Which payers have the highest denial rate and what are their specific billing rules?"
-- "What is our call abandonment rate vs the SLA target?"
-- "Show me locations with high denials - what root causes should we focus on?"

SELECT '✅ HOME_HEALTH INTELLIGENCE AGENT CREATED' as status;
SELECT 'Access at: AI & ML > Snowflake Intelligence in Snowsight' as instructions;
