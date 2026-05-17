-- ============================================================
-- OPERACIÓN 1: ROLL-UP (Agrupar hacia arriba)
-- ============================================================
-- Subimos de nivel País -> Continente y de Día -> Mes
-- Objetivo: Ver tendencias macro de movilidad residencial.

SELECT 
    Continent,
    Year,
    Month,
    ROUND(AVG(google_residential)::numeric, 2) as Avg_Residential_Stay
FROM MobilityCube
GROUP BY Continent, Year, Month
ORDER BY Continent, Year, Month;


-- ============================================================
-- OPERACIÓN 2: DRILL-DOWN (Desglosar hacia abajo)
-- ============================================================
-- Bajamos el nivel de Continente -> País para un periodo específico.
-- Objetivo: Analizar el impacto del inicio de la pandemia (Marzo 2020) en Sudamérica.

SELECT 
    CountryName,
    FullDate,
    google_workplaces as Work_Mobility_Index
FROM MobilityCube
WHERE Continent = 'South America'
  AND Year = 2020 
  AND Month = 3
ORDER BY CountryName, Day;


-- ============================================================
-- OPERACIÓN 3: SLICE (Rebanar)
-- ============================================================
-- Fijamos una dimensión en un valor único.
-- Objetivo: Analizar el comportamiento de "Parques" SOLO los Fines de Semana.

SELECT 
    Continent,
    CountryName,
    ROUND(AVG(google_parks)::numeric, 2) as Avg_Park_Mobility
FROM MobilityCube
WHERE IsWeekend = TRUE -- Slice: Solo fines de semana
GROUP BY Continent, CountryName
ORDER BY Avg_Park_Mobility DESC;


-- ============================================================
-- OPERACIÓN 4: DICE (Dados)
-- ============================================================
-- Recortamos un sub-cubo específico en múltiples dimensiones.
-- Objetivo: Comparar Europa vs Sudamérica en el primer trimestre de 2020.

SELECT 
    Continent,
    Month,
    ROUND(AVG(google_transit_stations)::numeric, 2) as Avg_Transit_Use
FROM MobilityCube
WHERE Continent IN ('Europe', 'South America') -- Eje 1
  AND Year = 2020 
  AND Month BETWEEN 1 AND 3 -- Eje 2
GROUP BY Continent, Month
ORDER BY Continent, Month;