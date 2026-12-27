select
    country_code, sale_date, date_trunc('month', sale_date)::date as sales_month,
    sku_id, quantity, unit_price, net_amount,
    source_file_name, batch_id, source_loaded_at, raw_ingested_at, record_source,
    current_timestamp as dm_refreshed_at,
    {{ model_audit_columns() }}
from {{ ref('int_sales_enriched') }}
