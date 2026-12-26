-- 1_ingestion.sql  |  BRONZE vrstva  |  Formula 1
-- spusta sa z priecinka f1_dbt

SET client_encoding = 'UTF8';

CREATE SCHEMA IF NOT EXISTS bronze;

DROP TABLE IF EXISTS bronze.circuits CASCADE;
DROP TABLE IF EXISTS bronze.constructors CASCADE;
DROP TABLE IF EXISTS bronze.drivers CASCADE;
DROP TABLE IF EXISTS bronze.races CASCADE;
DROP TABLE IF EXISTS bronze.status CASCADE;
DROP TABLE IF EXISTS bronze.results CASCADE;
DROP TABLE IF EXISTS bronze.sprint_results CASCADE;

-- v bronze su vsetky stlpce text, typy sa nastavia az v staging

CREATE TABLE bronze.circuits (
    circuitid text,
    circuitref text,
    name text,
    location text,
    country text,
    lat text,
    lng text,
    alt text,
    url text
);

CREATE TABLE bronze.constructors (
    constructorid text,
    constructorref text,
    name text,
    nationality text,
    url text
);

CREATE TABLE bronze.drivers (
    driverid text,
    driverref text,
    number text,
    code text,
    forename text,
    surname text,
    dob text,
    nationality text,
    url text
);

CREATE TABLE bronze.races (
    raceid text,
    year text,
    round text,
    circuitid text,
    name text,
    date text,
    time text,
    url text,
    fp1_date text,
    fp1_time text,
    fp2_date text,
    fp2_time text,
    fp3_date text,
    fp3_time text,
    quali_date text,
    quali_time text,
    sprint_date text,
    sprint_time text
);

CREATE TABLE bronze.status (
    statusid text,
    status text
);

CREATE TABLE bronze.results (
    resultid text,
    raceid text,
    driverid text,
    constructorid text,
    number text,
    grid text,
    position text,
    positiontext text,
    positionorder text,
    points text,
    laps text,
    time text,
    milliseconds text,
    fastestlap text,
    rank text,
    fastestlaptime text,
    fastestlapspeed text,
    statusid text
);

CREATE TABLE bronze.sprint_results (
    resultid text,
    raceid text,
    driverid text,
    constructorid text,
    number text,
    grid text,
    position text,
    positiontext text,
    positionorder text,
    points text,
    laps text,
    time text,
    milliseconds text,
    fastestlap text,
    fastestlaptime text,
    statusid text
);

-- \N v CSV znamena chybajuca hodnota
\copy bronze.circuits FROM 'ingestion/data/circuits.csv' WITH (FORMAT csv, HEADER true, NULL '\N', ENCODING 'UTF8')
\copy bronze.constructors FROM 'ingestion/data/constructors.csv' WITH (FORMAT csv, HEADER true, NULL '\N', ENCODING 'UTF8')
\copy bronze.drivers FROM 'ingestion/data/drivers.csv' WITH (FORMAT csv, HEADER true, NULL '\N', ENCODING 'UTF8')
\copy bronze.races FROM 'ingestion/data/races.csv' WITH (FORMAT csv, HEADER true, NULL '\N', ENCODING 'UTF8')
\copy bronze.status FROM 'ingestion/data/status.csv' WITH (FORMAT csv, HEADER true, NULL '\N', ENCODING 'UTF8')
\copy bronze.results FROM 'ingestion/data/results.csv' WITH (FORMAT csv, HEADER true, NULL '\N', ENCODING 'UTF8')
\copy bronze.sprint_results FROM 'ingestion/data/sprint_results.csv' WITH (FORMAT csv, HEADER true, NULL '\N', ENCODING 'UTF8')

-- kontrola poctu riadkov
SELECT 'circuits' AS tabulka, COUNT(*) FROM bronze.circuits
UNION ALL SELECT 'constructors' AS tabulka, COUNT(*) FROM bronze.constructors
UNION ALL SELECT 'drivers' AS tabulka, COUNT(*) FROM bronze.drivers
UNION ALL SELECT 'races' AS tabulka, COUNT(*) FROM bronze.races
UNION ALL SELECT 'status' AS tabulka, COUNT(*) FROM bronze.status
UNION ALL SELECT 'results' AS tabulka, COUNT(*) FROM bronze.results
UNION ALL SELECT 'sprint_results' AS tabulka, COUNT(*) FROM bronze.sprint_results;
