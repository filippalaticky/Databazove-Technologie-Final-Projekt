-- okruhy, SCD typ 1
select
    circuit_id,
    circuit_name,
    city,
    country,
    altitude
from {{ ref('stg_circuits') }}
