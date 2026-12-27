-- graf 3: suboj o titul v sezone 2021, body po kazdych pretekoch
select
    f.round,
    max(case when d.full_name = 'Max Verstappen' then f.season_points end)  as verstappen,
    max(case when d.full_name = 'Lewis Hamilton' then f.season_points end)  as hamilton
from {{ ref('fact_results') }} f
join {{ ref('dim_driver') }} d on d.driver_id = f.driver_id
where f.season = 2021
group by f.round
