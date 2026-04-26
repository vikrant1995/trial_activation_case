{{
    config(
        materialized = 'table',
        description  = 'One row per trialling organisation. Tracks completion of each trial goal.'
    )
}}

/*
  mart_trial_goals
  ──────────────────────────────────────────────────────────────────────────────
  One row per trialling organisation.

  Tracks whether each of the three trial goals has been completed during the
  trial window, and when it was first completed.

  Goal 1  Schedule Created      Scheduling.Shift.Created ≥ 1
            Table-stakes entry point. An org that never creates a shift has not
            engaged with the product at all.

  Goal 2  Employee Engaged      Mobile.Schedule.Loaded ≥ 1
            Captures whether the scheduling loop extended beyond the admin —
            i.e. an employee actually viewed their schedule. Signals real
            organisational adoption vs a single admin exploring.

  Goal 3  Advanced Workflow     First occurrence of any of:
              Scheduling.Shift.Approved
              Scheduling.Template.ApplyModal.Applied
              PunchClock.PunchedIn
              Scheduling.OpenShiftRequest.Created
            Signals depth of adoption: the org moved beyond basic scheduling
            into an operational workflow (approvals, templates, time-tracking,
            or employee self-service). Where Planday's core value lives.

  Source: {{ ref('stg_trial_events') }}
  ──────────────────────────────────────────────────────────────────────────────
*/

with events as (

    select
        organization_id,
        activity_name,
        timestamp,
        trial_start,
        trial_end,
        converted,
        converted_at
    from {{ ref('stg_trial_events') }}
    -- restrict to events that occurred within the organisation's own trial window
    where timestamp between trial_start and trial_end

),

org_spine as (

    -- one row per organisation, carries static trial metadata
    select distinct
        organization_id,
        trial_start,
        trial_end,
        converted,
        converted_at
    from events

),

-- ── Goal 1: at least one shift created ───────────────────────────────────────

goal_1 as (

    select
        organization_id,
        min(timestamp) as completed_at
    from events
    where activity_name = 'Scheduling.Shift.Created'
    group by 1

),

-- ── Goal 2: at least one employee schedule view ───────────────────────────────

goal_2 as (

    select
        organization_id,
        min(timestamp) as completed_at
    from events
    where activity_name = 'Mobile.Schedule.Loaded'
    group by 1

),

-- ── Goal 3: first advanced workflow action ────────────────────────────────────
-- Retain the specific action that satisfied the goal for downstream analysis.

goal_3_candidates as (

    select
        organization_id,
        activity_name,
        timestamp,
        row_number() over (
            partition by organization_id
            order by     timestamp
        ) as rn
    from events
    where activity_name in (
        'Scheduling.Shift.Approved',
        'Scheduling.Template.ApplyModal.Applied',
        'PunchClock.PunchedIn',
        'Scheduling.OpenShiftRequest.Created'
    )

),

goal_3 as (

    select
        organization_id,
        timestamp     as completed_at,
        activity_name as trigger_action
    from goal_3_candidates
    where rn = 1

),

-- ── Final assembly ────────────────────────────────────────────────────────────

final as (

    select
        o.organization_id,
        o.trial_start,
        o.trial_end,
        o.converted,
        o.converted_at,

        -- ── Goal 1: Schedule Created ──────────────────────────────────────────
        g1.completed_at is not null                            as goal_1_shift_created,
        g1.completed_at                                        as goal_1_completed_at,
        datediff('day', o.trial_start, g1.completed_at)        as goal_1_days_into_trial,

        -- ── Goal 2: Employee Engaged ──────────────────────────────────────────
        g2.completed_at is not null                            as goal_2_employee_engaged,
        g2.completed_at                                        as goal_2_completed_at,
        datediff('day', o.trial_start, g2.completed_at)        as goal_2_days_into_trial,

        -- ── Goal 3: Advanced Workflow ─────────────────────────────────────────
        g3.completed_at is not null                            as goal_3_advanced_workflow,
        g3.completed_at                                        as goal_3_completed_at,
        g3.trigger_action                                      as goal_3_trigger_action,
        datediff('day', o.trial_start, g3.completed_at)        as goal_3_days_into_trial,

        -- ── Summary ───────────────────────────────────────────────────────────
        (
            case when g1.completed_at is not null then 1 else 0 end
            + case when g2.completed_at is not null then 1 else 0 end
            + case when g3.completed_at is not null then 1 else 0 end
        )                                                      as goals_completed_count

    from      org_spine   o
    left join goal_1      g1 on o.organization_id = g1.organization_id
    left join goal_2      g2 on o.organization_id = g2.organization_id
    left join goal_3      g3 on o.organization_id = g3.organization_id

)

select * from final
