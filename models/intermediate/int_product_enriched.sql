select
    p.country_code, p.sku_id, p.product_name, p.category,
    case when p.country_code = 'AT' then b.brand_name else null end as brand_name,
    case when p.country_code = 'DE' then a.atc_code else null end as atc_code,
    p.effective_date, p.source_loaded_at, p.raw_ingested_at,
    p.source_file_name, p.batch_id, p.record_source,
    {{ model_audit_columns() }}
from {{ ref('stg_product_master') }} p
left join {{ ref('stg_brand_austria') }} b on p.sku_id = b.sku_id
left join {{ ref('stg_atc_germany') }} a on p.sku_id = a.sku_id
