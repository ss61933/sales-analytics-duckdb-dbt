select country_code, sales_month,
       sum(net_amount) as total_sales,
       sum(quantity) as units_sold,
       count(*) as transaction_lines,
       count(distinct source_file_name) as source_file_count,
       count(distinct batch_id) as source_batch_count,
       max(source_loaded_at) as latest_source_loaded_at,
       current_timestamp as reporting_refreshed_at,
       {{ model_audit_columns() }}
from {{ ref('fct_sales') }}
group by country_code, sales_month
