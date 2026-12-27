# Local source-file layout

The CSV files in `../seeds/` simulate source deliveries from the sales domain. They are loaded directly into the `raw` schema using dbt seeds; there is no landing layer.

- Austria: monthly fact sales, SKU master and brand file
- India: monthly fact sales and SKU master
- Germany: monthly fact sales, SKU master and ATC file

Every CSV includes source file, batch, source-load, ingestion timestamp and record-source metadata for lineage exercises.
