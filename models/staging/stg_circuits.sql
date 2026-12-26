select distinct
    circuitid::int          as circuit_id,
    trim(circuitref)        as circuit_ref,
    trim(name)              as circuit_name,
    trim(location)          as city,
    trim(country)           as country,
    lat::numeric            as latitude,
    lng::numeric            as longitude,
    alt::int                as altitude
from {{ source('bronze', 'circuits') }}
