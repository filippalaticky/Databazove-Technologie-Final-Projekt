-- Dotazy pre grafy, spustaju sa po jednom v pgAdmin Query Tool

-- Graf 1: jazdci s najviac vitazstvami (Bar Chart)
select full_name, wins
from dbt_reporting.rpt_driver_wins
order by wins desc, full_name;

-- Graf 2: podiel timov na vitazstvach (Pie Chart)
select team, wins
from dbt_reporting.rpt_constructor_wins
order by wins desc;

-- Graf 3: suboj o titul 2021 (Line Chart)
select round, verstappen, hamilton
from dbt_reporting.rpt_title_fight_2021
order by round;

-- Graf 4: jazdci, ktori dosli do ciela, v % (Bar Chart)
select decade, finished_percent
from dbt_reporting.rpt_finish_rate
order by decade;

-- Graf 5: vitazstva podla miesta na starte (Bar Chart)
select grid_position, wins
from dbt_reporting.rpt_wins_by_grid
where grid_position <= 10
order by grid_position;
