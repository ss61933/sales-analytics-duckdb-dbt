select country_code, sku_id, product_name, category,
       sum(net_amount) as lifetime_sales,
       sum(quantity) as lifetime_units,
       count(distinct source_file_name) as source_file_count,
       count(distinct batch_id) as source_batch_count,
       max(source_loaded_at) as latest_source_loaded_at,
       current_timestamp as reporting_refreshed_at,
       {{ model_audit_columns() }}
from {{ ref('int_sales_enriched') }}
group by country_code, sku_id, product_name, category
