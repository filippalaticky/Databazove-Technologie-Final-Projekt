-- graf 5: z ktoreho miesta na starte sa vyhrava
select
    grid_position,
    count(*)                                            as wins,
    round(100.0 * count(*) / sum(count(*)) over (), 1)  as wins_percent
from {{ ref('fact_results') }}
where finish_position = 1
group by grid_position
