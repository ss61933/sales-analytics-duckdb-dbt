select
    s.country_code, s.sale_date, s.sku_id, s.quantity, s.unit_price, s.net_amount,
    s.source_file_name, s.batch_id, s.source_loaded_at, s.raw_ingested_at,
    s.record_source, p.product_name, p.category,
    {{ model_audit_columns() }}
from {{ ref('stg_sales') }} s
left join {{ ref('stg_product_master') }} p
  on s.country_code = p.country_code and s.sku_id = p.sku_id
