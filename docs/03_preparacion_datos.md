# 03 · Preparación de datos

Los 9 CSV se cargan tal cual en el esquema `raw` de PostgreSQL 16 (Docker). Todas las columnas son texto; la limpieza y los tipos se aplican después.

## Requisitos
- Docker Desktop.
- CSV extraídos en `data/raw/` (ver `docs/02_datos.md`).

## Levantar y cargar
```powershell
Copy-Item .env.example .env    # solo la primera vez; ajustar la contraseña
docker compose up -d --wait
```
La primera vez, PostgreSQL ejecuta en orden los scripts de `sql/staging/`:
1. `01_esquema_raw.sql`: crea el esquema `raw` y una tabla por CSV.
2. `02_carga_raw.sql`: carga cada CSV con `COPY` desde `data/raw/` (montado de solo lectura).

El mismo arranque ejecuta también `03_limpieza.sql` (ver `docs/04_calidad.md`).

## Recrear la base desde cero
```powershell
docker compose down -v; docker compose up -d --wait
```

## Validar
```powershell
Get-Content tests\validar_conteos.sql -Raw | docker compose exec -T db psql -U olist -d olist
```
Compara las filas de cada tabla con las esperadas (todas deben decir `OK`):

| Tabla | Filas |
|---|---|
| orders | 99,441 |
| order_payments | 103,886 |
| order_items | 112,650 |
| customers | 99,441 |
| sellers | 3,095 |
| products | 32,951 |
| category_translation | 71 |
| order_reviews | 99,224 |
| geolocation | 1,000,163 |

## Notas
- `COPY ... FORMAT csv` respeta comillas y saltos de línea: los comentarios de reseñas con varias líneas quedan en un solo registro.
- Los prefijos postales se guardan como texto y conservan el cero inicial.
- `product_category_name_translation.csv` trae BOM; al omitir la cabecera no afecta.
- `geolocation` se carga completa, con sus duplicados y puntos fuera de Brasil.
