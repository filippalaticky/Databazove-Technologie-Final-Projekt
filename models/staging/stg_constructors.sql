select distinct
    constructorid::int      as constructor_id,
    trim(constructorref)    as constructor_ref,
    trim(name)              as constructor_name,
    trim(nationality)       as nationality
from {{ source('bronze', 'constructors') }}
