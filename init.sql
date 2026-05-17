-- 1. CREACIÓN DE DIMENSIONES
CREATE TABLE DimLocation (
    LocationKey SERIAL PRIMARY KEY,
    CountryName VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE DimDate (
    DateKey SERIAL PRIMARY KEY,
    FullDate DATE NOT NULL UNIQUE,
    Year INT NOT NULL,
    Month INT NOT NULL,
    Day INT NOT NULL,
    DayOfWeek INT NOT NULL,
    IsWeekend BOOLEAN NOT NULL
);

-- 1. CREACIÓN DE TABLA DE HECHOS
CREATE TABLE FactMobility (
    LocationKey INT REFERENCES DimLocation(LocationKey),
    DateKey INT REFERENCES DimDate(DateKey),
    google_retail_recreation FLOAT,
    google_grocery_pharmacy FLOAT,
    google_parks FLOAT,
    google_transit_stations FLOAT,
    google_workplaces FLOAT,
    google_residential FLOAT,
    apple_driving FLOAT,
    apple_walking FLOAT,
    apple_transit FLOAT,
    -- Define la clave primaria compuesta
    PRIMARY KEY (LocationKey, DateKey)
);


-- 2. CREACIÓN DE TABLAS DE STAGING
CREATE TABLE STG_Google (
    country VARCHAR(100),
    date DATE,
    google_retail_recreation FLOAT,
    google_grocery_pharmacy FLOAT,
    google_parks FLOAT,
    google_transit_stations FLOAT,
    google_workplaces FLOAT,
    google_residential FLOAT
);

CREATE TABLE STG_Apple (
    country VARCHAR(100),
    date DATE,
    apple_driving FLOAT,
    apple_transit FLOAT,
    apple_walking FLOAT
);


-- 3. CARGA DE DATOS CSV A STAGING
-- Usamos COPY, el comando más rápido de Postgres para CSVs.
COPY STG_Google
FROM '/data/google_mobility_cleaned.csv'
DELIMITER ',' CSV HEADER;

COPY STG_Apple
FROM '/data/apple_mobility_cleaned.csv'
DELIMITER ',' CSV HEADER;


-- 4. POPULACIÓN DE DIMENSIONES

-- Popula DimLocation:
-- Inserta todos los nombres de países únicos de ambas tablas.
INSERT INTO DimLocation (CountryName)
SELECT DISTINCT country 
FROM (
    SELECT country FROM STG_Google
    UNION
    SELECT country FROM STG_Apple
) AS AllCountries
WHERE country IS NOT NULL;

-- Popula DimDate:
-- Genera automáticamente todas las fechas desde la más antigua hasta la más nueva.
INSERT INTO DimDate (FullDate, Year, Month, Day, DayOfWeek, IsWeekend)
WITH DateRange AS (
    -- 1. Encuentra el rango de fechas de nuestros datos
    SELECT 
        MIN(date) as MinDate, 
        MAX(date) as MaxDate
    FROM (
        SELECT MIN(date) as date FROM STG_Google
        UNION
        SELECT MAX(date) as date FROM STG_Google
        UNION
        SELECT MIN(date) as date FROM STG_Apple
        UNION
        SELECT MAX(date) as date FROM STG_Apple
    ) AS Dates
)
-- 2. Genera todas las fechas en ese rango
SELECT 
    d AS FullDate,
    EXTRACT(YEAR FROM d) AS Year,
    EXTRACT(MONTH FROM d) AS Month,
    EXTRACT(DAY FROM d) AS Day,
    EXTRACT(ISODOW FROM d) AS DayOfWeek, -- Lunes (1) a Domingo (7)
    (EXTRACT(ISODOW FROM d) IN (6, 7)) AS IsWeekend
FROM (
    SELECT generate_series(MinDate, MaxDate, '1 day'::interval) AS d
    FROM DateRange
) AS GeneratedDates;


-- 5. POPULACIÓN DE TABLA DE HECHOS (FactMobility)
INSERT INTO FactMobility (
    LocationKey,
    DateKey,
    google_retail_recreation,
    google_grocery_pharmacy,
    google_parks,
    google_transit_stations,
    google_workplaces,
    google_residential,
    apple_driving,
    apple_walking,
    apple_transit
)
SELECT
    -- Obtenemos las claves (Keys) de las dimensiones
    loc.LocationKey,
    dat.DateKey,
    
    -- Métricas de Google
    g.google_retail_recreation,
    g.google_grocery_pharmacy,
    g.google_parks,
    g.google_transit_stations,
    g.google_workplaces,
    g.google_residential,
    
    -- Métricas de Apple
    a.apple_driving,
    a.apple_walking,
    a.apple_transit
FROM STG_Google AS g
FULL OUTER JOIN STG_Apple AS a 
    ON g.country = a.country AND g.date = a.date
-- Unimos con las Dimensiones para obtener las Keys
JOIN DimLocation AS loc
    -- Usamos COALESCE para manejar el FULL OUTER JOIN
    ON loc.CountryName = COALESCE(g.country, a.country)
JOIN DimDate AS dat
    ON dat.FullDate = COALESCE(g.date, a.date);


-- 6. LIMPIEZA
-- Borramos las tablas temporales que ya no necesitamos.
DROP TABLE STG_Google;
DROP TABLE STG_Apple;