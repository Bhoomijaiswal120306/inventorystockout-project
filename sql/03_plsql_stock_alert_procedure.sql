-- ============================================================================
-- Project 25: Inventory and Stock-Out Analysis
-- File: 03_plsql_stock_alert_procedure.sql
-- Purpose: Automated PL/SQL Stored Procedure to flag Stock-Outs, Safety Stock
--          Breaches, Reorder Point Triggers, and Zero-Sales Dead Stock.
-- ============================================================================

CREATE OR REPLACE PROCEDURE sp_generate_stock_alerts AS
    CURSOR c_inventory IS
        SELECT
            i.product_id,
            p.product_name,
            p.category,
            i.current_stock,
            i.total_90d_sold,
            i.avg_daily_demand,
            i.safety_stock,
            i.reorder_point,
            i.stock_cover_days
        FROM fact_inventory_snapshot i
        JOIN dim_product p ON i.product_id = p.product_id;

    v_severity      VARCHAR2(30);
    v_rec_qty       NUMBER(10);
    v_message       VARCHAR2(255);
    v_alert_count   NUMBER := 0;
BEGIN
    -- Clear previous run alerts
    DELETE FROM tbl_stock_alerts;

    FOR rec IN c_inventory LOOP
        v_severity := NULL;
        v_rec_qty  := 0;

        -- Edge Case 1: Zero Sales / Dead Stock
        IF rec.total_90d_sold = 0 THEN
            v_severity := 'DEAD_STOCK';
            v_rec_qty  := 0;
            v_message  := 'Zero sales in last 90 days. Review for markdown or warehouse reallocation.';

        -- Case 2: Complete Stock-Out (0 Units)
        ELSIF rec.current_stock = 0 THEN
            v_severity := 'CRITICAL_STOCKOUT';
            -- Order enough to reach ROP + 15 days of demand buffer
            v_rec_qty  := CEIL((rec.reorder_point - rec.current_stock) + (rec.avg_daily_demand * 15));
            v_message  := 'STOCK-OUT! Immediate expedited PO required.';

        -- Case 3: Below Safety Stock
        ELSIF rec.current_stock <= rec.safety_stock THEN
            v_severity := 'HIGH_RISK_SAFETY_BREACH';
            v_rec_qty  := CEIL((rec.reorder_point - rec.current_stock) + (rec.avg_daily_demand * 10));
            v_message  := 'Stock breached Safety Stock threshold (' || rec.safety_stock || ' units).';

        -- Case 4: Below Reorder Point (ROP)
        ELSIF rec.current_stock <= rec.reorder_point THEN
            v_severity := 'REORDER_TRIGGER';
            v_rec_qty  := CEIL((rec.reorder_point - rec.current_stock) + (rec.avg_daily_demand * 10));
            v_message  := 'Stock at or below Reorder Point (' || rec.reorder_point || ' units). Raise standard PO.';
        END IF;

        IF v_severity IS NOT NULL THEN
            INSERT INTO tbl_stock_alerts (
                product_id, product_name, current_stock, reorder_point,
                safety_stock, alert_severity, recommended_order_qty, alert_message
            ) VALUES (
                rec.product_id, rec.product_name, rec.current_stock, rec.reorder_point,
                rec.safety_stock, v_severity, v_rec_qty, v_message
            );
            v_alert_count := v_alert_count + 1;
        END IF;
    END LOOP;

    COMMIT;
    DBMS_OUTPUT.PUT_LINE('Stock Alert Procedure Completed. Total Alerts Generated: ' || v_alert_count);
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('Error in sp_generate_stock_alerts: ' || SQLERRM);
        RAISE;
END sp_generate_stock_alerts;
/

-- Execute Procedure & Inspect Generated Alerts
SET SERVEROUTPUT ON;
EXEC sp_generate_stock_alerts;

SELECT alert_severity, COUNT(*) AS sku_count, SUM(recommended_order_qty) AS total_units_to_order
FROM tbl_stock_alerts
GROUP BY alert_severity
ORDER BY sku_count DESC;
