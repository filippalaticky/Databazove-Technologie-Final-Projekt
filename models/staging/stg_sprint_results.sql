select distinct
    resultid::int           as sprint_result_id,
    raceid::int             as race_id,
    driverid::int           as driver_id,
    points::numeric(5,2)    as sprint_points
from {{ source('bronze', 'sprint_results') }}
