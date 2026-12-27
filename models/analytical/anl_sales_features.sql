select country_code, sku_id,
       count(*) as transaction_line_count,
       sum(quantity) as total_units,
       avg(net_amount) as avg_line_sales,
       max(sale_date) as last_sale_date,
       count(distinct source_file_name) as source_file_count,
       count(distinct batch_id) as source_batch_count,
       max(source_loaded_at) as latest_source_loaded_at,
       current_timestamp as analytical_refreshed_at,
       {{ model_audit_columns() }}
from {{ ref('int_sales_enriched') }}
group by country_code, sku_id
