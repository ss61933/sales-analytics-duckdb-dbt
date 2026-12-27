select cast(sku_id as varchar) as sku_id, trim(atc_code) as atc_code,
       source_file_name, batch_id, cast(source_loaded_at as timestamp) as source_loaded_at,
       cast(ingested_at as timestamp) as raw_ingested_at, record_source,
       {{ model_audit_columns() }}
from {{ source('sales_raw', 'atc_germany') }}
