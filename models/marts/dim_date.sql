-- kalendar od prvych po posledne preteky, SCD typ 0
select
    to_char(d, 'YYYYMMDD')::int     as date_id,
    d::date                         as full_date,
    extract(day from d)::int        as day,
    extract(month from d)::int      as month,
    trim(to_char(d, 'Month'))       as month_name,
    extract(quarter from d)::int    as quarter,
    extract(year from d)::int       as year,
    (extract(year from d)::int / 10) * 10  as decade
from generate_series(
    (select min(race_date)::timestamp from {{ ref('stg_races') }}),
    (select max(race_date)::timestamp from {{ ref('stg_races') }}),
    interval '1 day'
) as g(d)