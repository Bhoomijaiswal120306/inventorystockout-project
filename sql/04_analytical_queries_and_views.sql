-- ============================================================================
-- Project 25: Inventory and Stock-Out Analysis
-- File: 04_analytical_queries_and_views.sql
-- Purpose: Analytical Views & Window-Function Queries for Power BI Reporting
-- ============================================================================

-- View 1: Executive Inventory KPI & Risk Summary View
CREATE OR REPLACE VIEW vw_inventory_kpi_dashboard AS
SELECT
    p.product_id,
    p.product_name,
    p.category,
    p.warehouse_location,
    s.supplier_name,
    p.unit_cost_inr,
    p.selling_price_inr,
    i.current_stock,
    (i.current_stock * p.unit_cost_inr) AS stock_valuation_inr,
    i.total_90d_sold,
    i.avg_daily_demand,
    i.max_daily_demand,
    i.safety_stock,
    i.reorder_point,
    i.stock_cover_days,
    i.stock_status,
    RANK() OVER (PARTITION BY p.category ORDER BY i.stock_cover_days ASC) AS category_risk_rank
FROM fact_inventory_snapshot i
JOIN dim_product p ON i.product_id = p.product_id
JOIN dim_supplier s ON p.supplier_id = s.supplier_id;

-- View 2: Supplier Lead-Time Reliability & Variance View
CREATE OR REPLACE VIEW vw_supplier_lead_time_metrics AS
SELECT
    s.supplier_id,
    s.supplier_name,
    COUNT(po.po_id) AS total_orders,
    ROUND(AVG(po.expected_lead_time), 2) AS contracted_avg_lt,
    ROUND(AVG(po.actual_lead_time), 2) AS observed_avg_lt,
    MAX(po.actual_lead_time) AS observed_max_lt,
    ROUND(AVG(po.actual_lead_time - po.expected_lead_time), 2) AS avg_delay_days,
    ROUND(SUM(CASE WHEN po.actual_lead_time <= po.expected_lead_time THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS on_time_delivery_pct
FROM dim_supplier s
LEFT JOIN fact_purchase_orders po ON s.supplier_id = po.supplier_id
GROUP BY s.supplier_id, s.supplier_name;

-- Query 1: Category-Level Stock-Out Exposure & Capital Tied Up
SELECT
    category,
    COUNT(*) AS total_skus,
    SUM(CASE WHEN stock_status IN ('Stock-Out (Critical)', 'Critical Risk (Below Safety Stock)', 'Reorder Now (Below ROP)') THEN 1 ELSE 0 END) AS at_risk_skus,
    ROUND(AVG(CASE WHEN stock_cover_days < 900 THEN stock_cover_days END), 1) AS avg_active_cover_days,
    SUM(stock_valuation_inr) AS total_inventory_value_inr
FROM vw_inventory_kpi_dashboard
GROUP BY category
ORDER BY at_risk_skus DESC;

-- Query 2: Top 10 Urgent Reorder Items with Financial Revenue-at-Risk (7-Day Horizon)
SELECT * FROM (
    SELECT
        product_id,
        product_name,
        category,
        current_stock,
        reorder_point,
        stock_cover_days,
        ROUND(GREATEST(0, (7 - stock_cover_days)) * avg_daily_demand * selling_price_inr, 2) AS revenue_at_risk_7d_inr
    FROM vw_inventory_kpi_dashboard
    WHERE total_90d_sold > 0
    ORDER BY stock_cover_days ASC
)
WHERE ROWNUM <= 10;
