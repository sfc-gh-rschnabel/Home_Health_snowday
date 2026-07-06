# Eligibility Verification Policy

**Policy Number:** ELG-001
**Department:** Revenue Cycle - Eligibility
**Applies to:** Eligibility, Intake, and Authorization teams

## Purpose
Establish a consistent process for verifying patient insurance eligibility **before** services are delivered or billed, so that coverage changes are caught proactively rather than discovered on a rejected claim. Timely, accurate eligibility verification is the single most effective control for reducing eligibility-driven denials (CARC CO-22, CO-31, CO-109) and protecting revenue against timely-filing limits.

## Scope
All patients with an upcoming service, delivery, or recurring supply order must have active coverage confirmed for the servicing payer.

## Eligibility Check Process
1. Pull the patient's **payer on file** and the **upcoming service (HCPCS)**.
2. Submit an electronic eligibility request (270) through the **Office Ally** clearinghouse.
3. Record the response (271) result as one of:
   - **ELIGIBLE** - coverage active for the payer and service.
   - **INACTIVE** - coverage terminated or moved to another payer (triggers Insurance Change workflow, see INS-001).
   - **NEEDS_INFO** - additional information required before a determination.
   - **PENDING** - awaiting payer response.
4. When a check returns **INACTIVE** with a detected plan change, open an Insurance Change record and route to the assigned resource for rework.

## Clearinghouse
- Primary clearinghouse: **Office Ally**. Lincare is not locked into a single vendor; alternate clearinghouses already integrated with the analytics platform are preferred to reduce swivel-chair work.

## Targets and KPIs
| Metric | Target |
|---|---|
| Eligible (first-pass verified) rate | >= 85% |
| Rework rate (INACTIVE + NEEDS_INFO) | <= 15% |
| Average clearinghouse response time | <= 30 seconds |
| Checks completed before service date | 100% for scheduled deliveries |

## Seasonality
Verification volume spikes each **January** following Medicare Advantage open enrollment. Staffing plans must account for the January surge; predictive forecasting is used to project the incoming volume.

## Measurement
Eligibility team and individual resource performance are measured on verified rate, rework rate, response time, and plan-changes detected. Results feed the eligibility analytics and the operations agent.
