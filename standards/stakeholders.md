# Stakeholders for the Executive summary

These are assumed personas for a portfolio project, not real stakeholders.

## Readers

- **Primary**: Group CFO / Group Finance Director.
- **Secondary**: CEO / Permanent Secretary (headline only); departmental finance directors.
- **Occasional**: finance business partners preparing for reviews.

## Decisions the page supports

1. Whether a department's DEL position needs escalating at the monthly review.
2. Whether to reallocate reserves or challenge a spending forecast.
3. Whether the full-year position is on track against the Estimate.

## Review cadence

Monthly, after each period's data release. Read in about two minutes before the finance review. The page shows the latest
full year and the current year to date as the latest release states them.

## Variance tolerance

Applies to DEL spending, actual against plan (or against the phased plan for the year to date). It sets the three-state status
measure (rule VAR-06).

| State | Band | Shown as |
|---|---|---|
| On plan | variance within ±0.5% of plan | neutral |
| Adverse | above +0.5% (over plan) | red |
| Favourable | below −0.5% (under plan) | favourable |

An underspend beyond −2% is still favourable, but the commentary flags it as a forecasting risk.

On the page the states read Over plan, On plan and Under plan, and an underspend beyond −2% reads Under plan: forecasting
risk. The band is applied to the variance rounded to 0.1%, as the page shows it: 0.51% reads 0.5% and is on plan, and
−2.01% reads −2.0% and is not flagged (DAX test 804).

## Who acts on red

The department's finance director explains the variance at the next monthly review. The Group Finance spending team lead owns
escalation.

## Owner and review

- **Dashboard owner**: Shivansh (BI developer).
- **Review date**: 1 June 2027, after the 2026-27 provisional outturn.

## Scenario labels (VAR-02)

This page labels scenarios in full words (Outturn, Plan, Prior year), not the IBCS codes AC, PL and PY, because the CEO
reads it.
