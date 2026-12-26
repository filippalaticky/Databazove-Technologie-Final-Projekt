-- jeden riadok = jeden vysledok jazdca v pretekoch
with results as (
    select
        r.result_id,
        r.race_id,
        to_char(ra.race_date, 'YYYYMMDD')::int      as date_id,
        r.driver_id,
        r.constructor_id,
        ra.circuit_id,
        r.status_id,
        ra.season,
        ra.round,
        r.grid_position,
        r.finish_position,
        r.position_order,
        r.laps,
        r.points,
        coalesce(s.sprint_points, 0)                as sprint_points,
        r.points + coalesce(s.sprint_points, 0)     as total_points
    from {{ ref('stg_results') }} r
    join {{ ref('stg_races') }} ra on ra.race_id = r.race_id
    left join {{ ref('stg_sprint_results') }} s
        on s.race_id = r.race_id and s.driver_id = r.driver_id
)
select
    *,
    -- body jazdca v sezone po tychto pretekoch
    sum(total_points) over (
        partition by driver_id, season
        order by round, result_id
    )                                               as season_points,
    -- umiestnenie jazdca v jeho predchadzajucich pretekoch
    lag(position_order) over (
        partition by driver_id
        order by date_id, result_id
    )                                               as previous_position
from results
