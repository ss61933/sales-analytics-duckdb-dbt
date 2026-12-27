{% snapshot snap_product %}
{{
    config(
      target_schema='dm',
      unique_key="country_code || '-' || sku_id",
      strategy='check',
      check_cols=['product_name', 'category', 'brand_name', 'atc_code'],
      invalidate_hard_deletes=True
    )
}}
select country_code, sku_id, product_name, category, brand_name, atc_code,
       effective_date, source_loaded_at, raw_ingested_at,
       source_file_name, batch_id, record_source
from {{ ref('int_product_enriched') }}
{% endsnapshot %}
