-- graf 2: podiel timov na vitazstvach, mensie timy su spolu ako Ostatne
with wins as (
    select
        c.constructor_name,
        count(distinct f.race_id)   as wins
    from {{ ref('fact_results') }} f
    join {{ ref('dim_constructor') }} c on c.constructor_id = f.constructor_id
    where f.finish_position = 1
    group by c.constructor_id, c.constructor_name
)
select
    case when wins >= 50 then constructor_name else 'Ostatne' end   as team,
    sum(wins)::int                                                  as wins
from wins
group by team
