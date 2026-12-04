-- Singular reconciliation test: the incremental order fact must match staging
-- for every order already loaded. Returns rows only when the counts or revenue
-- totals drift, which makes `dbt test` fail.
with bounds as (

    select max(order_timestamp) as max_ts from {{ ref('fct_orders') }}

),

expected as (

    select
        count(*)              as order_count,
        coalesce(sum(sales_amount), 0) as total_sales
    from {{ ref('stg_orders') }}, bounds
    where order_timestamp <= bounds.max_ts

),

actual as (

    select
        count(*)              as order_count,
        coalesce(sum(sales_amount), 0) as total_sales
    from {{ ref('fct_orders') }}

)

select
    expected.order_count as expected_orders,
    actual.order_count   as actual_orders,
    expected.total_sales as expected_sales,
    actual.total_sales   as actual_sales
from expected, actual
where expected.order_count <> actual.order_count
   or abs(expected.total_sales - actual.total_sales) > 1
