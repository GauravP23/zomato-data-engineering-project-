# zomato — dbt project

The transform layer of the pipeline. dbt reads the Bronze tables in
`ZOMATO.RAW` and builds the Silver (`STAGING`) and Gold (`MARTS`) layers, plus
SCD2 history in `SNAPSHOTS`.

```
models/
├── staging/                  # Silver — one view per source (clean, type, rename)
│   ├── _sources.yml          #   RAW source definitions + source tests
│   ├── _ai_sources.yml       #   AI.REVIEW_ENRICHED source (LLM output)
│   ├── _staging.yml          #   staging model/column tests
│   └── stg_*.sql
└── marts/                    # Gold — dimensions, incremental facts, marts
    ├── _marts.yml            #   marts tests (unique/not_null/relationships/...)
    ├── dim_*.sql
    ├── fct_orders.sql
    ├── fact_order_items.sql
    └── mart_*.sql
snapshots/
└── scd_restaurants.sql       # SCD2 history of the restaurant dimension
tests/
└── assert_fct_orders_reconciles.sql   # singular count/revenue reconciliation
macros/
└── generate_schema_name.sql  # use custom schema names verbatim (staging/marts/...)
```

## Setup

```bash
cp profiles.yml.example profiles.yml   # or export SNOWFLAKE_* env vars
```

The profile reads credentials from env vars:

| Variable | Default |
|---|---|
| `SNOWFLAKE_ACCOUNT` | — (required) |
| `SNOWFLAKE_USER` | — (required) |
| `SNOWFLAKE_PASSWORD` | — (required) |
| `SNOWFLAKE_ROLE` | `DBT_ROLE` |
| `SNOWFLAKE_DATABASE` | `ZOMATO` |
| `SNOWFLAKE_WAREHOUSE` | `ZOMATO_WH` |
| `SNOWFLAKE_SCHEMA` | `STAGING` |

## Commands

```bash
dbt debug                                  # check the connection
dbt build --exclude tag:ai                 # staging + marts + tests + snapshot
dbt build --select tag:ai                  # AI mart (after enrich_reviews.py)
dbt snapshot                               # run the SCD2 snapshot only
dbt test --select assert_fct_orders_reconciles
dbt docs generate && dbt docs serve        # browse the lineage graph
```

`dbt build` runs models, tests, and snapshots in dependency order.

## Layers

- **Staging (Silver)** — typed/renamed views: messy restaurant fields parsed
  (`--` → null, `₹ 200` → 200), emails lowercased, `is_delivered` derived,
  reviews joined to their restaurant city.
- **Dimensions (Gold)** — `dim_restaurants`, `dim_customer` (age segments),
  `dim_food`, generated `dim_date`.
- **Facts (Gold, incremental)** — `fct_orders` and `fact_order_items` use
  `materialized='incremental'` with a `merge` strategy, so re-runs only touch
  new rows.
- **Marts (Gold)** — `mart_daily_city_revenue`, `mart_restaurant_performance`,
  `mart_delivery_sla`, `mart_review_insights` (tagged `ai`).
- **Snapshot (SCD2)** — `scd_restaurants` tracks restaurant attribute changes.
