-- jazdci, SCD typ 1
select
    driver_id,
    first_name,
    last_name,
    first_name || ' ' || last_name  as full_name,
    code,
    driver_number,
    date_of_birth,
    nationality
from {{ ref('stg_drivers') }}
