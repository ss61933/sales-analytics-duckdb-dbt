select
    country_code, sku_id, product_name, category, brand_name, atc_code,
    effective_date as valid_from,
    cast(null as date) as valid_to,
    true as is_current,
    source_loaded_at, raw_ingested_at, source_file_name, batch_id, record_source,
    current_timestamp as dm_refreshed_at,
    {{ model_audit_columns() }}
from {{ ref('int_product_enriched') }}
