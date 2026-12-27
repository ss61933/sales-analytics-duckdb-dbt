with all_products as (
    select * from {{ source('sales_raw', 'sku_master_austria') }}
    union all
    select * from {{ source('sales_raw', 'sku_master_india') }}
    union all
    select * from {{ source('sales_raw', 'sku_master_germany') }}
)
select
    upper(country_code) as country_code,
    cast(sku_id as varchar) as sku_id,
    trim(product_name) as product_name,
    trim(category) as category,
    cast(effective_date as date) as effective_date,
    cast(coalesce(source_loaded_at, loaded_at) as timestamp) as source_loaded_at,
    cast(ingested_at as timestamp) as raw_ingested_at,
    source_file_name,
    batch_id,
    record_source,
    {{ model_audit_columns() }}
from all_products
