with
fish_upstream as(
    SELECT 
        DATE(accounting_date) as date
        , sale_order
        , COALESCE(
            lead_id,
            case 
                when customer_name = 'Anshari MTP' then 'a'
                when customer_name = 'Robiyanto' then 'b'
                when customer_name = 'Hamzan Jihadi' then 'c'
            end
        ) as customer_id
        , 'FISH UPSTREAM' as value_chain
        , a.product_name
        , COALESCE(
            a.product_type
            , b.product_type
        ) as product_type
        , 0 as product_qty
        , '' as product_uom
        , subquantity as weight_qty
        , 'KG' as weight_uom        
        , COALESCE(
            amount_promo*0.7560311404
            , 0
        ) as amount_promo
        , cash_selling_price*0.7560311404 as gross_revenue
    FROM mart.mart_emall_order_line a
    LEFT JOIN (
        SELECT DISTINCT 
            product_name
            , product_type
        FROM mart.mart_emall_order_line
        WHERE product_name IS NOT NULL
            and product_type IS NOT NULL
    ) AS b ON a.product_name = b.product_name
    WHERE order_status IS NULL
        AND EXTRACT(YEAR FROM accounting_date) >= 2023
    
    
    union all
    
    SELECT 
        DATE(accounting_date) as date
        , so_number as sale_order
        , customer_b2b_id as customer_id
        , 'FISH UPSTREAM' as value_chain
        , a.product_name 
        , COALESCE(
            a.product_type
            , b.product_type 
        ) as product_type
        , 0 as product_qty
        , '' as product_uom
        , subtotal_qty_kg as weight_qty
        , 'KG' as weight_uom
        , COALESCE(
            promo_cost*0.7560311404
            , 0
        ) as amount_promo
        , subtotal_selling_price*0.7560311404 as gross_revenue
    FROM `mart.mart_emall_b2b_order_line` a
    LEFT JOIN (
        SELECT DISTINCT
            product_name,
            product_type
        FROM`mart.mart_emall_b2b_order_line`
        WHERE product_name IS NOT NULL
            and product_type IS NOT NULL
    ) b on a.product_name = b.product_name
    WHERE accounting_date is not null
      AND EXTRACT(YEAR FROM accounting_date) >= 2023
    --GROUP BY DATE(accounting_date)
)
, fish_downstream as(
    SELECT
        DATE(accounting_date) as date
        , sale_order
        , COALESCE(
            buyer_outlet_id
            , case
                when buyer_outlet_name = 'PT SALAM TUNGGAL ABADI' then 'd'
                when buyer_outlet_name = 'CV MAKRO MERKURI DOMAIN' then 'e'
                when buyer_outlet_name = 'CV ANEKA BAHAGIA SEJAHTERA' then 'f'
                when buyer_outlet_name = 'CV DUA SINAR NIAGA ( MONTY )' then 'g'
                end
        ) as customer_id
        , 'FISH DOWNSTREAM' as value_chain
        , sku_name
        , product_category
        , 0 as product_qty
        , '' as product_uom
        , received_total as weight_qty
        , 'KG' as weight_uom
        , COALESCE(
            total_discount_amount*0.7560311404
            , 0
        ) as amount_promo
        , total_revenue*0.7560311404 as gross_revenue
    FROM
        mart.mart_efish_order_line
    WHERE 
        accounting_date is not null
        and EXTRACT(YEAR FROM accounting_date) >= 2023
        and sales_status != 'CANCELED'
        
)
, shrimp_upstream as(
    SELECT
        DATE(invoice_accounting_date) as date
        , sale_order
        , customer_lead_id as customer_id
        , 'SHRIMP UPSTREAM' as value_chain
        , product_name
        , product_category as product_type
        , product_qty_invoiced as product_qty
        , product_uom 
        , product_weight_invoiced as weight_qty
        , weight_uom
        , COALESCE(
            promotion_cost*0.7560311404
            , 0
        ) as amount_promo
        , gross_revenue*0.7560311404 as gross_revenue
    FROM
        mart.mart_efarm_order_line
    WHERE 
        invoice_accounting_date is not null
        and EXTRACT(YEAR FROM invoice_accounting_date) >= 2023
        and sale_order_status='SALE'
        and invoice_status = 'POSTED'
        
)
, shrimp_downstream as (
    SELECT
        DATE(accounting_date) as date
        , so_number as sale_order
        , outlet_id as buyer_outlet_id
        , 'SHRIMP DOWNSTREAM' as value_chain
        , '' as product_name
        , 'FRESH' as product_category
        , 0 as product_qty
        , '' as product_uom
        , total_qty_invoice as weight_qty
        , 'KG' as weight_uom
        , 0 as amount_promo
        , total_revenue*0.7560311404 as gross_revenue
    FROM mart.mart_eshrimp_sale_order_harvest_bill_summary
    WHERE accounting_date >= '2023-01-01' 
        and is_kabayan = false
)
, efeeder as ( 
    SELECT
        DATE(b.accounting_date) as date
        , a.order_id
        , a.farmer_id as customer_id
        , case
            when a.feeder_type = 'SHRIMP' then 'SHRIMP UPSTREAM'
            else 'FISH UPSTREAM'
            end as value_chain
        , ' ' as product_name
        , 'FEEDER' as product_type
        , 0 as product_qty
        , '' as product_uom
        , count(DISTINCT a.feeder_serial_number) as quantity
        , 'PCS' as uom
        , COALESCE(
            b.promotion_amount*0.7560311404
            , 0
        ) as amount_promo
        , b.revenue*0.7560311404 as gross_revenue
    FROM
        warehouse.fact_efeeder_unit_order a
        left join mart.mart_efeeder_order b 
            on a.order_id = b.sale_order 
    WHERE 
        b.accounting_date is not null
        and EXTRACT(YEAR FROM b.accounting_date) >= 2023
    GROUP BY 1,2,3,4,5,6,7,8,10,11,12
)
, all_trx as (
    select * from fish_upstream
    union all
    select * from fish_downstream
    union all
    select * from efeeder
    union all
    select * from shrimp_upstream
    union all
    select * from shrimp_downstream
)

select *
from all_trx
where value_chain in ('FISH UPSTREAM','FISH DOWNSTREAM') AND date <='2025-01-31'