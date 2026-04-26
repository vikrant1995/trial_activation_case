{{
    config(
        materialized = 'table',
        description  = 'One row per trialling organisation. Activation = all three trial goals completed.'
    )
}}

/*
  mart_trial_activation
  ──────────────────────────────────────────────────────────────────────────────
  One row per trialling organisation.

  An organisation is "activated" when it has completed all three trial goals:
    1. Schedule Created       (goal_1_shift_created)
    2. Employee Engaged       (goal_2_employee_engaged)
    3. Advanced Workflow      (goal_3_advanced_workflow)

  Activation timestamp  = the moment the last outstanding goal was completed.
  days_to_activation    = days from trial_start to that moment.

  Intended uses
  ─────────────────────────────────────────────────────────────────────────────
  • Conversion analysis   : compare activated vs non-activated organisations
  • Funnel reporting      : drop-off between goal 1 → 2 → 3
  • Time-to-activate      : surface fast vs slow activators
  • Sales / CS alerting   : flag trials at risk (goal_1 only, stalled on day N)

  Depends on: mart_trial_goals
  ──────────────────────────────────────────────────────────────────────────────
*/

with trial_goals as (

    select * from {{ ref('mart_trial_goals') }}

),

final as (

    select
        organization_id,
        trial_start,
        trial_end,
        converted,
        converted_at,

        -- ── Activation flag ───────────────────────────────────────────────────
        -- True only when all three goals have been completed within the trial.
        (
            goal_1_shift_created
            and goal_2_employee_engaged
            and goal_3_advanced_workflow
        )                                                      as is_activated,

        -- ── Activation timestamp ──────────────────────────────────────────────
        -- The moment the last goal was satisfied. NULL for non-activated orgs.
        case
            when goal_1_shift_created
             and goal_2_employee_engaged
             and goal_3_advanced_workflow
            then greatest(
                goal_1_completed_at,
                goal_2_completed_at,
                goal_3_completed_at
            )
        end                                                    as activated_at,

        -- ── Days from trial start to activation ───────────────────────────────
        case
            when goal_1_shift_created
             and goal_2_employee_engaged
             and goal_3_advanced_workflow
            then datediff(
                'day',
                trial_start,
                greatest(
                    goal_1_completed_at,
                    goal_2_completed_at,
                    goal_3_completed_at
                )
            )
        end                                                    as days_to_activation,

        -- ── Goal completion detail (for funnel / drill-down) ──────────────────
        goals_completed_count,

        goal_1_shift_created,
        goal_1_completed_at,
        goal_1_days_into_trial,

        goal_2_employee_engaged,
        goal_2_completed_at,
        goal_2_days_into_trial,

        goal_3_advanced_workflow,
        goal_3_completed_at,
        goal_3_trigger_action,
        goal_3_days_into_trial

    from trial_goals

)

select * from final
