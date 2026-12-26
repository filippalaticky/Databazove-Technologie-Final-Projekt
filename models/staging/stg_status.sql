select distinct
    statusid::int           as status_id,
    trim(status)            as status_name
from {{ source('bronze', 'status') }}
