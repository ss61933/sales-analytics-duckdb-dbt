with all_sales as (
    select * from {{ source('sales_raw', 'fact_sales_austria') }}
    union all
    select * from {{ source('sales_raw', 'fact_sales_india') }}
    union all
    select * from {{ source('sales_raw', 'fact_sales_germany') }}
)
select
    upper(country_code) as country_code,
    cast(sale_date as date) as sale_date,
    cast(sku_id as varchar) as sku_id,
    cast(quantity as integer) as quantity,
    cast(unit_price as double) as unit_price,
    cast(net_amount as double) as net_amount,
    source_file_name,
    batch_id,
    cast(source_loaded_at as timestamp) as source_loaded_at,
    cast(ingested_at as timestamp) as raw_ingested_at,
    record_source,
    {{ model_audit_columns() }}
from all_sales
