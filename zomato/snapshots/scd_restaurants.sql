-- SCD2 history for the restaurant dimension.
-- Tracks name / city / cuisine / rating / cost changes over time. dbt writes
-- this to ZOMATO.SNAPSHOTS via the custom generate_schema_name macro.
{% snapshot scd_restaurants %}

{{
    config(
        target_schema='snapshots',
        unique_key='restaurant_id',
        strategy='check',
        check_cols=['restaurant_name', 'city', 'cuisine', 'rating', 'cost_for_two'],
    )
}}

select
    restaurant_id,
    restaurant_name,
    city,
    cuisine,
    rating,
    rating_count,
    cost_for_two
from {{ ref('dim_restaurants') }}

{% endsnapshot %}
