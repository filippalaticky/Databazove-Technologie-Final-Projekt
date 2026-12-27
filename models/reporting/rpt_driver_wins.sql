-- graf 1: jazdci s najviac vitazstvami
select
    d.full_name,
    count(*)    as wins
from {{ ref('fact_results') }} f
join {{ ref('dim_driver') }} d on d.driver_id = f.driver_id
where f.finish_position = 1
group by d.driver_id, d.full_name
order by wins desc, d.full_name
limit 10
