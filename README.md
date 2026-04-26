# Trial Activation Analysis — Planday

Senior Data Analyst task submission by Vikrant Kumar.

Dataset: 170,526 behavioural events across 966 organisations on 30-day trials (Jan–Mar 2024).

---

## Structure

```
├── Senior DA task.csv          Raw event data
│
├── q1_goals_definition/        Q1 — Trial goal definition & behavioural analysis
│   ├── trial_goals_final.ipynb
│   ├── Trial Analysis - Goals Definition - Planday.pdf
│   └── charts/
│
├── q2_sql_models/              Q2 — dbt mart models
│   └── models/marts/
│       ├── mart_trial_goals.sql
│       └── mart_trial_activation.sql
│
└── q3_product_metrics/         Q3 — Product metrics framework (AARRR)
    ├── trial_activation_metrics.ipynb
    ├── Trial Analysis - Product Metrics - Planday.pdf
    └── charts_q3/
```

## Questions

**Q1 — Goals Definition**
Exploratory analysis of trial behaviour to define three activation goals: shift creation, employee schedule view, and an advanced workflow action. Includes lift analysis, logistic regression, and random forest to validate goal selection.

**Q2 — SQL Models**
Two dbt marts in the Snowflake dialect. `mart_trial_goals` tracks goal completion per organisation; `mart_trial_activation` derives the activation flag, timestamp, and days-to-activation. `mart_trial_activation` depends on `mart_trial_goals`.

**Q3 — Product Metrics**
AARRR-structured metrics notebook covering acquisition cohorts, activation funnel, engagement patterns, within-trial retention, and the relationship between activation and conversion.
