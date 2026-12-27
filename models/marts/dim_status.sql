-- ako jazdec skoncil preteky, SCD typ 0 (slowly changing dimension)
select
    status_id,
    status_name,
    -- "+1 Lap" znamena, ze dosiel do ciela so stratou kola
    (status_name = 'Finished' or status_name like '+%Lap%')  as is_finished
from {{ ref('stg_status') }}
