-- graf 4: kolko % jazdcov doslo do ciela podla desatroci
select
    dd.decade,
    count(*)                                                            as starts,
    round(100.0 * count(*) filter (where s.is_finished) / count(*), 1)  as finished_percent
from {{ ref('fact_results') }} f
join {{ ref('dim_date') }} dd on dd.date_id = f.date_id
join {{ ref('dim_status') }} s on s.status_id = f.status_id
-- kto sa nekvalifikoval alebo odstupil, ten nestartoval
where s.status_name not in ('Did not qualify', 'Did not prequalify', 'Withdrew')
group by dd.decade
