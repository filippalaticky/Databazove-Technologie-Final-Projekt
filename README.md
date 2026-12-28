# Výsledky Formuly 1: ELT proces v PostgreSQL a dbt

Záverečný projekt z predmetu Databázové technológie. Z výsledkov pretekov Formuly 1 z rokov 1950 až 2024 sme vytvorili malý dátový sklad. Surové CSV súbory sa nahrajú do PostgreSQL, pomocou dbt sa vyčistia a poskladajú do hviezdicovej schémy a nad ňou je 5 grafov.

**Obsah**

1. [Úvod a popis zdrojových dát](#1-úvod-a-popis-zdrojových-dát)
2. [Návrh dimenzionálneho modelu](#2-návrh-dimenzionálneho-modelu)
3. [ELT proces pomocou dbt](#3-elt-proces-pomocou-dbt)
4. [Vizualizácia dát](#4-vizualizácia-dát)
5. [Štruktúra a spustenie projektu](#5-štruktúra-a-spustenie-projektu)
6. [Použitie AI](#6-použitie-ai)

---

## 1. Úvod a popis zdrojových dát

### Prečo Formula 1

Hľadali sme reálne dáta, ktoré majú viac prepojených tabuliek a dajú sa z nich spraviť fakty aj dimenzie. Výsledky F1 toto spĺňajú. Navyše sa na nich dajú dobre ukázať window functions, lebo body sa počas sezóny postupne sčítavajú.

Dataset je z Kaggle: [Formula 1 World Championship (1950 - 2024)](https://www.kaggle.com/datasets/rohanrao/formula-1-world-championship-1950-2020).

### Biznis proces a zameranie analýzy

Dáta zachytávajú **vyhodnotenie pretekov**: kto štartoval, za ktorý tím, z akého miesta, ako skončil a koľko bodov získal. V analýze nás zaujímalo:

- ktorí jazdci a tímy vyhrávali najviac,
- ako prebiehal súboj o titul v sezóne 2021,
- či sa zmenila spoľahlivosť áut,
- ako veľmi pomáha dobré miesto na štarte.

### Typy údajov

V dátach sú čísla (body, poradie, počet kôl), texty (mená, názvy tímov a okruhov), dátumy (deň pretekov, dátum narodenia) a časy. Chýbajúca hodnota je v CSV zapísaná ako `\N`.

### Zdrojové tabuľky

Dataset má 14 CSV súborov, použili sme 7 z nich.

| Tabuľka | Riadkov | Čo obsahuje a načo slúži |
|---|---:|---|
| `results` | 26 759 | výsledok jazdca v pretekoch: štart, cieľ, body, kolá. Hlavná tabuľka, z nej sú fakty |
| `sprint_results` | 360 | výsledky šprintov, kratších pretekov, ktoré sa jazdia od roku 2021 a tiež sa za ne dávajú body |
| `races` | 1 125 | preteky: sezóna, poradie v sezóne, dátum a okruh |
| `drivers` | 861 | jazdci: meno, dátum narodenia, národnosť |
| `constructors` | 212 | tímy (konštruktéri) a ich národnosť |
| `circuits` | 77 | okruhy: názov, mesto, krajina, nadmorská výška |
| `status` | 139 | ako jazdec skončil, napr. v cieli, porucha motora, nehoda |

Zvyšných 7 tabuliek sme nepoužili, lebo ich naša analýza nepotrebovala: `qualifying` (kvalifikácia), `lap_times` (časy kôl), `pit_stops` (zastávky v boxoch), `driver_standings` a `constructor_standings` (priebežné poradie jazdcov a tímov), `constructor_results` (body tímov) a `seasons` (zoznam sezón).

### ERD pôvodnej štruktúry

<p align="center">
  <img src="F1_ERD.png" alt="ERD zdrojových dát" width="800">
  <br>
  <em>Obrázok 1: ERD zdrojových tabuliek</em>
</p>

---

## 2. Návrh dimenzionálneho modelu

Zvolili sme **hviezdicovú schému (star schema)** s jednou tabuľkou faktov a piatimi dimenziami.

<p align="center">
  <img src="F1_star_schema.png" alt="Hviezdicová schéma" width="800">
  <br>
  <em>Obrázok 2: Hviezdicová schéma</em>
</p>

### Tabuľka faktov `fact_results`

Jeden riadok je **jeden výsledok jazdca v jedných pretekoch**.

- **Primárny kľúč:** `result_id`
- **Cudzie kľúče:** `driver_id`, `constructor_id`, `circuit_id`, `status_id`, `date_id`
- **Hlavné metriky:** `points` (body z pretekov), `sprint_points` (body zo šprintu), `total_points` (spolu), `grid_position` (štart), `finish_position` (cieľ), `laps` (kolá)
- **Metriky z window functions:** `season_points`, `previous_position`

Primárny kľúč nemôže byť dvojica preteky a jazdec, lebo v starších sezónach si jazdci počas pretekov mohli vymeniť auto a mali potom viac výsledkov.

### Dimenzie

Všetky dimenzie majú k tabuľke faktov vzťah 1:N, napríklad jeden jazdec má veľa výsledkov.

| Dimenzia | Obsah | SCD | Prečo |
|---|---|:---:|---|
| `dim_driver` | meno, kód, číslo, dátum narodenia, národnosť | Typ 1 | pri oprave údaja stačí aktuálna hodnota |
| `dim_constructor` | názov a národnosť tímu | Typ 1 | rovnako ako pri jazdcoch |
| `dim_circuit` | názov okruhu, mesto, krajina, nadmorská výška | Typ 1 | premenovaný okruh sa prepíše novým názvom |
| `dim_status` | spôsob ukončenia a či jazdec došiel do cieľa | Typ 0 | význam stavov sa nemení |
| `dim_date` | deň, mesiac, štvrťrok, rok, desaťročie | Typ 0 | dátum sa nemení |

Typ 2 sme nepoužili. Dataset je jednorazový export a nie je v ňom, ako sa údaje menili v čase, takže by sme nemali z čoho robiť históriu.

---

## 3. ELT proces pomocou dbt

Dáta prechádzajú vrstvami:

| Vrstva | Schéma v databáze | Obsah |
|---|---|---|
| Bronze | `bronze` | surové dáta z CSV, všetko ako text |
| Silver | `dbt_silver` | staging modely, vyčistené dáta so správnymi typmi |
| Gold | `dbt_gold` | dimenzie a tabuľka faktov |
| Reporting | `dbt_reporting` | pripravené údaje pre grafy |

### 3.1 Extract

Zdrojové CSV sú súčasťou projektu v priečinku `ingestion/data`. Skript `ingestion/1_ingestion.sql` vytvorí v databáze `f1` schému `bronze` a súbory do nej nahrá príkazom `\copy`:

```sql
\copy bronze.results FROM 'ingestion/data/results.csv' WITH (FORMAT csv, HEADER true, NULL '\N', ENCODING 'UTF8')
```

`NULL '\N'` zabezpečí, že sa z označenia chýbajúcej hodnoty stane skutočný `NULL`. Všetky stĺpce sú v bronze typu `text`, aby import nespadol na nečakanej hodnote. Na konci skript vypíše počty riadkov na kontrolu.

Z bronze čítajú **staging modely**. Každá zdrojová tabuľka má jeden a zdroje sú zapísané v `models/sources.yml`, takže sa na ne dá odkazovať cez `source()`:

```sql
select distinct
    constructorid::int      as constructor_id,
    trim(constructorref)    as constructor_ref,
    trim(name)              as constructor_name,
    trim(nationality)       as nationality
from {{ source('bronze', 'constructors') }}
```

Staging modely sú pohľady (`view`), lebo len upravujú dáta z bronze a netreba ich ukladať druhýkrát.

### 3.2 Load

Dimenzie a fakty sú v `models/marts` a ukladajú sa ako tabuľky. Nastavené je to v `dbt_project.yml`:

```yaml
    marts:              # GOLD vrstva (hviezdicova schema)
      +schema: gold
      +materialized: table
```

Naplnia sa príkazom `dbt build`. Ten modely spustí v správnom poradí podľa `ref()` a hneď spustí aj testy. Pri každom spustení sa tabuľky vytvoria nanovo, takže nevzniknú duplicitné riadky.

Tabuľka faktov sa napĺňa spojením troch staging modelov. `left join` ponechá aj preteky, ktoré šprint nemali:

```sql
    from {{ ref('stg_results') }} r
    join {{ ref('stg_races') }} ra on ra.race_id = r.race_id
    left join {{ ref('stg_sprint_results') }} s
        on s.race_id = r.race_id and s.driver_id = r.driver_id
```

**Validácia.** V `models/schema.yml` je 23 testov:

- `unique` a `not_null` na kľúčoch dimenzií a faktov,
- `relationships`, či každý cudzí kľúč z faktov existuje v dimenzii.

```yaml
      - name: date_id
        data_tests:
          - not_null
          - relationships:
              arguments:
                to: ref('dim_date')
                field: date_id
```

Práve tento test nám odhalil chybu. V `dim_date` chýbal posledný deň, 8. 12. 2024, lebo sa kalendár generoval s časovým pásmom a pre zmeny času sa posunul. Pomohlo pretypovať hranice na `timestamp`.

Koncoročné body jazdcov sme porovnali aj s oficiálnym poradím z datasetu (`driver_standings.csv`). Od sezóny 1991 sa zhodujú. V starších sezónach sa do šampionátu nerátali všetky výsledky, preto sa tam súčet môže líšiť.

### 3.3 Transform

**Čistenie, casty a deduplikácia** prebiehajú v staging vrstve:

```sql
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
```

- `::int` a `::date` zmenia text na správny typ,
- `trim` odstráni medzery na okrajoch,
- `distinct` odstráni úplne rovnaké riadky. V tomto datasete žiadne neboli, počty v bronze a silver sú rovnaké.

**Dimenzie.** Väčšina iba vyberá stĺpce zo stagingu. V `dim_status` sme pridali stĺpec `is_finished`, ktorý hovorí, či jazdec došiel do cieľa. Stav `+1 Lap` znamená, že došiel so stratou jedného kola:

```sql
select
    status_id,
    status_name,
    -- "+1 Lap" znamena, ze dosiel do ciela so stratou kola
    (status_name = 'Finished' or status_name like '+%Lap%')  as is_finished
from {{ ref('stg_status') }}
```

Dimenzia `dim_date` nie je zo zdrojových dát. Vygenerovali sme súvislý kalendár od prvých po posledné preteky:

```sql
from generate_series(
    (select min(race_date)::timestamp from {{ ref('stg_races') }}),
    (select max(race_date)::timestamp from {{ ref('stg_races') }}),
    interval '1 day'
) as g(d)
```

**Window functions** sú v tabuľke faktov dve:

```sql
    -- body jazdca v sezone po tychto pretekoch
    sum(total_points) over (
        partition by driver_id, season
        order by round, result_id
    )                                               as season_points,
    -- umiestnenie jazdca v jeho predchadzajucich pretekoch
    lag(position_order) over (
        partition by driver_id
        order by date_id, result_id
    )                                               as previous_position
```

- `SUM OVER` priebežne sčítava body jazdca. S každou sezónou začína od nuly.
- `LAG` vráti hodnotu z predchádzajúceho riadku, teda ako jazdec skončil naposledy.

### 3.4 Graf závislostí

Graf vygenerovalo dbt (`dbt docs generate`). Vidno na ňom cestu dát od zdrojov vľavo až po reporting vpravo.

<p align="center">
  <img src="lineage_graph.png" alt="Graf závislostí modelov" width="900">
  <br>
  <em>Obrázok 3: Graf závislostí modelov</em>
</p>

---

## 4. Vizualizácia dát

Pre každý graf je v `models/reporting` samostatný model, ktorý údaje pripraví. Grafy sme vytvorili v pgAdmin Query Tool cez Graph Visualiser. Všetky dotazy sú v `analyses/analytic_queries.sql`.

### Graf 1: Jazdci s najviac víťazstvami

```sql
select full_name, wins
from dbt_reporting.rpt_driver_wins
order by wins desc, full_name;
```

<p align="center">
  <img src="analyses/graf1.png" alt="Jazdci s najviac víťazstvami">
</p>

Najviac pretekov vyhral Lewis Hamilton (105), druhý je Michael Schumacher (91) a tretí Max Verstappen (63). Prví dvaja majú pred ostatnými výrazný náskok. Rovnaký počet víťazstiev ako desiaty Jim Clark (25) má aj Niki Lauda, do prvej desiatky sa nezmestil iba pre abecedné poradie.

### Graf 2: Podiel tímov na víťazstvách

```sql
select team, wins
from dbt_reporting.rpt_constructor_wins
order by wins desc;
```

<p align="center">
  <img src="analyses/graf2.png" alt="Podiel tímov na víťazstvách">
</p>

Najúspešnejším tímom je Ferrari s 248 víťazstvami, čo je 22 % všetkých pretekov. Päť najlepších tímov vyhralo spolu asi 71 % pretekov. Tímy s menej ako 50 víťazstvami sú spolu v skupine Ostatne. Dataset vedie niektoré tímy zvlášť podľa dodávateľa motora, preto sa čísla môžu trochu líšiť od oficiálnych.

### Graf 3: Súboj o titul v sezóne 2021

```sql
select round, verstappen, hamilton
from dbt_reporting.rpt_title_fight_2021
order by round;
```

<p align="center">
  <img src="analyses/graf3.png" alt="Súboj o titul 2021">
</p>

Graf používa stĺpec `season_points`, teda window function `SUM OVER`. Verstappen a Hamilton sa vo vedení viackrát vystriedali a pred posledným pretekom mali obaja presne 369,5 bodu. Titul nakoniec získal Verstappen, 395,5 ku 387,5 bodu.

### Graf 4: Koľko jazdcov dôjde do cieľa

```sql
select decade, finished_percent
from dbt_reporting.rpt_finish_rate
order by decade;
```

<p align="center">
  <img src="analyses/graf4.png" alt="Percento jazdcov v cieli podľa desaťročí">
</p>

Do 90. rokov prišla do cieľa približne polovica jazdcov, najmenej v 80. rokoch (44,1 %). Od roku 2000 podiel výrazne rastie a v 20. rokoch je to už 85,7 %. Pravdepodobne je to tým, že autá sú spoľahlivejšie. Jazdcov, ktorí sa nekvalifikovali alebo odstúpili pred štartom, sme nepočítali.

### Graf 5: Víťazstvá podľa miesta na štarte

```sql
select grid_position, wins
from dbt_reporting.rpt_wins_by_grid
where grid_position <= 10
order by grid_position;
```

<p align="center">
  <img src="analyses/graf5.png" alt="Víťazstvá podľa miesta na štarte">
</p>

Miesto na štarte veľmi rozhoduje. Z prvého miesta pochádza 481 víťazstiev (42,6 %) a z prvých troch miest spolu 78,5 %. Vyhrať sa dá aj odzadu, no spoza desiateho miesta sa to podarilo iba 28-krát.

---

## 5. Štruktúra a spustenie projektu

```text
├── dbt_project.yml            # nastavenie projektu a materializácií
├── analyses/
│   ├── analytic_queries.sql   # dotazy pre grafy
│   └── graf1.png - graf5.png  # grafy z pgAdminu
├── models/
│   ├── sources.yml            # zdrojové tabuľky v bronze
│   ├── schema.yml             # testy dimenzií a faktov
│   ├── staging/               # silver vrstva
│   ├── marts/                 # gold vrstva, dimenzie a fakty
│   └── reporting/             # modely pre grafy
├── ingestion/
│   ├── 1_ingestion.sql        # import do bronze cez \copy
│   └── data/                  # zdrojové CSV
├── F1_ERD.png
├── F1_star_schema.png
├── lineage_graph.png
└── README.md
```

### Čo treba mať

- PostgreSQL 16 alebo novší (použili sme 18.6) a `psql`
- Python 3.12
- `dbt-core` 1.12 a adaptér `dbt-postgres` 1.11, ďalšie dbt balíky netreba

### Spustenie

**1. Inštalácia dbt (Windows)**

```powershell
py -3.12 -m venv venv
venv\Scripts\activate
pip install "dbt-core<2" dbt-postgres
```

**2. Pripojenie k databáze**

V koreni projektu treba vytvoriť súbor `profiles.yml`. V repozitári nie je, lebo obsahuje heslo:

```yaml
f1_dbt:
  target: dev
  outputs:
    dev:
      type: postgres
      host: localhost
      port: 5432
      user: postgres
      password: "VASE_HESLO"
      dbname: f1
      schema: dbt
      threads: 4
```

**3. Import dát, modely a testy**

Príkazy sa spúšťajú z koreňa projektu:

```powershell
psql -U postgres -c "CREATE DATABASE f1;"
psql -U postgres -d f1 -f ingestion/1_ingestion.sql
dbt debug
dbt build
```

Na konci má `dbt build` vypísať `PASS=41 ERROR=0`.

---

## 6. Použitie AI

Pri vypracovaní projektu bol použitý model generatívnej umelej inteligencie **Claude Sonnet 5.6** ako pomocný nástroj pri riešení najnáročnejších technických častí projektu. Jeho pomoc bola využitá predovšetkým pri návrhu faktovej tabuľky `fact_results`, pochopení granularity dátového modelu, implementácii analytických SQL dotazov využívajúcich window functions (`SUM() OVER`, `LAG()`), riešení časovej dimenzie a časových pásiem a pri tvorbe komplexnejších analytických reportov. AI slúžila najmä na vysvetľovanie princípov, objasňovanie postupov a konzultáciu možných riešení v oblastiach, ktorým sme spočiatku úplne nerozumeli. Finálna implementácia jednotlivých častí projektu bola realizovaná nami. AI nebola použitá na samostatné vygenerovanie celého kódu ani projektu.


---

**Autori:** Filip Palatický a Daniel Ďurčovič
