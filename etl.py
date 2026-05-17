import pandas as pd
import warnings

warnings.filterwarnings('ignore')

print("--- INICIO DEL PROCESO ETL ---")

# EXTRACCIÓN
print("\n[Google] 1/4: Extrayendo 'Global_Mobility_Report.csv'...")
try:
    df_google = pd.read_csv('Global_Mobility_Report.csv', low_memory=False)

    # TRANSFORMACIÓN
    print("[Google] 2/4: Transformando datos...")
    
    # Filtro: Nos quedamos solo con los datos a nivel de país.
    # Los datos a nivel de país son aquellos donde 'sub_region_1' es nulo (NaN).
    df_google_country = df_google[df_google['sub_region_1'].isna()].copy()

    # Limpieza de Fechas: Convertimos la columna 'date' a un objeto datetime.
    # Esto es crucial para poder cruzarla con otras tablas y analizar series de tiempo.
    df_google_country['date'] = pd.to_datetime(df_google_country['date'])

    # Selección y Renombrado de Columnas:
    # Definimos un diccionario con los nombres originales y los nuevos nombres.
    google_columns = {
        'country_region': 'country',
        'date': 'date',
        'retail_and_recreation_percent_change_from_baseline': 'google_retail_recreation',
        'grocery_and_pharmacy_percent_change_from_baseline': 'google_grocery_pharmacy',
        'parks_percent_change_from_baseline': 'google_parks',
        'transit_stations_percent_change_from_baseline': 'google_transit_stations',
        'workplaces_percent_change_from_baseline': 'google_workplaces',
        'residential_percent_change_from_baseline': 'google_residential'
    }
    
    # Seleccionamos solo las columnas que definimos en el diccionario.
    df_google_cleaned = df_google_country[google_columns.keys()]
    
    # Renombramos esas columnas.
    df_google_cleaned = df_google_cleaned.rename(columns=google_columns)

    # CARGA
    # Guardamos el DataFrame transformado en un nuevo archivo CSV.
    # index=False evita que Pandas guarde el índice del DataFrame como una columna.
    df_google_cleaned.to_csv('google_mobility_cleaned.csv', index=False)
    
    print("[Google] 3/4: Carga completada -> 'google_mobility_cleaned.csv'")
    print("[Google] 4/4: Head del resultado final:")
    print(df_google_cleaned.head())

except FileNotFoundError:
    print("[Error] No se encontró el archivo 'Global_Mobility_Report.csv'")
except Exception as e:
    print(f"[Error] Ocurrió un error procesando Google: {e}")

# EXTRACCIÓN
print("\n[Apple] 1/5: Extrayendo 'applemobilitytrends.csv'...")
try:
    df_apple = pd.read_csv('applemobilitytrends.csv', low_memory=False)

    # TRANSFORMACIÓN
    print("[Apple] 2/5: Transformando datos (Unpivot y Pivot)...")

    # Filtro: Nos quedamos solo con los datos a nivel de país.
    df_apple_country = df_apple[df_apple['geo_type'] == 'country/region'].copy()

    # Identificación de Columnas:
    # Separamos las columnas que identifican la fila (id_vars) de las que tienen valores (date_cols).
    id_cols = ['region', 'transportation_type', 'geo_type', 'alternative_name', 'sub-region', 'country']
    # Las columnas de fecha son todas las que NO están en id_cols.
    date_cols = [col for col in df_apple.columns if col not in id_cols]

    # Transformación 1: UNPIVOt
    # Convertimos el formato ancho en largo.
    # Cada columna de fecha se convertirá en una fila.
    df_apple_long = df_apple_country.melt(
        id_vars=['region', 'transportation_type'], 
        value_vars=date_cols, 
        var_name='date_str',      # Nueva columna para las fechas (aún como texto)
        value_name='mobility_value' # Nueva columna para los valores de movilidad
    )

    # Limpieza de Fechas: Convertimos la nueva columna de fecha a datetime.
    df_apple_long['date'] = pd.to_datetime(df_apple_long['date_str'])

    # Transformación 2: PIVOT
    # Ahora que está en formato largo, queremos que 'driving', 'walking' y 'transit'
    # sean columnas separadas, para tener UNA fila por país y fecha.
    df_apple_pivoted = df_apple_long.pivot_table(
        index=['region', 'date'],             # Filas
        columns='transportation_type',      # Columnas
        values='mobility_value'             # Valores
    ).reset_index() # .reset_index() convierte los índices 'region' y 'date' de nuevo en columnas.

    # Limpieza y Renombrado Final:
    # 1. Aseguramos que las 3 columnas de transporte existan (por si alguna falta en los datos)
    for col in ['driving', 'transit', 'walking']:
        if col not in df_apple_pivoted.columns:
            df_apple_pivoted[col] = pd.NA # Añade la columna con valores nulos si no existe

    # 2. Definimos los nombres finales
    apple_columns = {
        'region': 'country',
        'date': 'date',
        'driving': 'apple_driving',
        'transit': 'apple_transit',
        'walking': 'apple_walking'
    }
    
    # 3. Renombramos y seleccionamos el orden final
    df_apple_cleaned = df_apple_pivoted.rename(columns=apple_columns)
    final_apple_cols = ['country', 'date', 'apple_driving', 'apple_transit', 'apple_walking']
    df_apple_cleaned = df_apple_cleaned[final_apple_cols]

    # CARGA
    df_apple_cleaned.to_csv('apple_mobility_cleaned.csv', index=False)
    
    print("[Apple] 3/5: Carga completada -> 'apple_mobility_cleaned.csv'")
    print("[Apple] 4/5: Head del resultado final:")
    print(df_apple_cleaned.head())
    
except FileNotFoundError:
    print("[Error] No se encontró el archivo 'applemobilitytrends.csv'")
except Exception as e:
    print(f"[Error] Ocurrió un error procesando Apple: {e}")

print("\n--- FIN DEL PROCESO ETL ---")