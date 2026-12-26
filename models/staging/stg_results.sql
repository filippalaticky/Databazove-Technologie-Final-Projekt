select distinct
    resultid::int               as result_id,
    raceid::int                 as race_id,
    driverid::int               as driver_id,
    constructorid::int          as constructor_id,
    grid::int                   as grid_position,
    position::int               as finish_position,     -- null = nedokoncil
    positionorder::int          as position_order,
    points::numeric(5,2)        as points,
    laps::int                   as laps,
    milliseconds::int           as race_time_ms,
    fastestlapspeed::numeric    as fastest_lap_speed,
    statusid::int               as status_id
from {{ source('bronze', 'results') }}
