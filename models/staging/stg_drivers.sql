select distinct
    driverid::int                                   as driver_id,
    trim(driverref)                                 as driver_ref,
    number::int                                     as driver_number,
    trim(code)                                      as code,
    trim(forename)                                  as first_name,
    trim(surname)                                   as last_name,
    dob::date                                       as date_of_birth,
    trim(nationality)                               as nationality
from {{ source('bronze', 'drivers') }}
