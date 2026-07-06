# Insurance Change Management SOP

**Policy Number:** INS-001
**Department:** Revenue Cycle - Coverage
**Applies to:** Eligibility, Billing, and Patient Services teams

## Purpose
Standardize how Lincare identifies, works, and resolves patient insurance/coverage changes so that claims are submitted to the correct payer within timely-filing limits, and the coverage backlog is actively managed rather than allowed to age.

## Why This Matters
A large and growing share of patients change insurance during the year. When a change is not caught before billing, the claim is rejected for eligibility, the team must chase the new coverage, and every day of delay erodes the timely-filing window and the collectable revenue.

## Types of Insurance Change
- **MA to MA (different plan)** - patient switches Medicare Advantage plans (peaks at January open enrollment).
- **Medicare to MA / MA to Medicare** - movement between traditional Medicare and Medicare Advantage.
- **Commercial to MA** - commercial member ages into or elects Medicare Advantage.
- **To Broker Model (Synapse)** - UnitedHealthcare and other payers move DME members to a broker such as **Synapse Health**. Claims sent to the original payer (e.g., UHC) are **denied** and must be resubmitted to the broker under the contracted rate.
- **Payer Termination** - coverage terminated with no immediate replacement on file.

## Detection Sources (ranked by preference)
1. **Proactive Identification** - trend/rules-based detection before a claim is submitted (preferred).
2. **Patient Notified** - patient informs Lincare of a change.
3. **Third-Party / Clearinghouse** - eligibility (271) response indicates inactive coverage.
4. **Claim Rejection** - discovered only after a denial (least preferred; highest timely-filing risk).

## Workflow
1. Detect the change and open an **Insurance Change** record (status OPEN).
2. Confirm the new payer/plan; update the patient's coverage on file.
3. Re-verify eligibility for pending services (see ELG-001).
4. Rebill the correct payer/broker; set status IN_PROGRESS, then RESOLVED.
5. If the timely-filing window cannot be met, escalate and flag `timely_filing_at_risk`.

## Backlog Management Targets
| Metric | Target |
|---|---|
| % detected proactively (not via claim rejection) | >= 60% |
| Average days pending (open + in-progress) | <= 20 days |
| Items at timely-filing risk | Trending to zero |
| Backlog cleared from January surge | Within 90 days |

## Synapse / Broker Handling
Maintain a current list of payers operating under a broker model. For Synapse-related patients, bill Synapse (not the original payer). A direct data-share of coverage/eligibility from the broker is the fastest way to eliminate the back-and-forth and prevent rejections.

## Measurement
Backlog, aging, detection-source mix, timely-filing revenue at risk, and Synapse impact are tracked in the eligibility analytics and surfaced in the operations agent and dashboard.
