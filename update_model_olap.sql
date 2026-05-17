-- ============================================================
-- 1. ENRIQUECIMIENTO DE DIMENSIONES (JERARQUÍAS)
-- ============================================================

-- Añadimos la columna 'Continent' para crear la jerarquía: Mundo > Continente > País
ALTER TABLE DimLocation ADD COLUMN Continent VARCHAR(50);

-- Actualización de continentes (Mapeo simplificado de los principales países del dataset)
-- SUDAMÉRICA
UPDATE DimLocation SET Continent = 'South America' 
WHERE CountryName IN ('Argentina', 'Bolivia', 'Brazil', 'Chile', 'Colombia', 'Ecuador', 'Paraguay', 'Peru', 'Uruguay', 'Venezuela');

-- NORTEAMÉRICA
UPDATE DimLocation SET Continent = 'North America' 
WHERE CountryName IN ('United States', 'Canada', 'Mexico');

-- EUROPA
UPDATE DimLocation SET Continent = 'Europe' 
WHERE CountryName IN ('Spain', 'Italy', 'France', 'Germany', 'United Kingdom', 'Portugal', 'Belgium', 'Netherlands', 'Sweden', 'Norway', 'Albania', 'Austria');

-- ASIA
UPDATE DimLocation SET Continent = 'Asia' 
WHERE CountryName IN ('India', 'Japan', 'South Korea', 'China', 'Turkey', 'Vietnam', 'Thailand', 'Afghanistan');

-- (Valor por defecto para el resto para evitar Nulos en el cubo)
UPDATE DimLocation SET Continent = 'Other' WHERE Continent IS NULL;


-- ============================================================
-- 2. CREACIÓN DEL CUBO OLAP (VISTA MATERIALIZADA)
-- ============================================================
-- Esta vista denormaliza el modelo estrella para facilitar el "slicing & dicing"

DROP VIEW IF EXISTS MobilityCube;

CREATE VIEW MobilityCube AS
SELECT 
    -- Dimensiones de Tiempo
    d.Year,
    d.Month,
    d.Day,
    d.DayOfWeek,
    d.IsWeekend,
    d.FullDate,
    
    -- Dimensiones de Ubicación
    l.Continent,
    l.CountryName,
    
    -- Hechos (Métricas)
    f.google_retail_recreation,
    f.google_grocery_pharmacy,
    f.google_parks,
    f.google_transit_stations,
    f.google_workplaces,
    f.google_residential,
    f.apple_driving,
    f.apple_walking,
    f.apple_transit

FROM FactMobility f
JOIN DimDate d ON f.DateKey = d.DateKey
JOIN DimLocation l ON f.LocationKey = l.LocationKey;

-- Verificación
SELECT * FROM MobilityCube LIMIT 10;