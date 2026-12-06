-- ============================================================================
-- Project 25: Inventory and Stock-Out Analysis
-- File: 01_ddl_schema.sql
-- Database: Oracle SQL (19c / 21c+)
-- ============================================================================

-- Drop existing tables if re-running
BEGIN
   EXECUTE IMMEDIATE 'DROP TABLE tbl_stock_alerts CASCADE CONSTRAINTS';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
BEGIN
   EXECUTE IMMEDIATE 'DROP TABLE fact_purchase_orders CASCADE CONSTRAINTS';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
BEGIN
   EXECUTE IMMEDIATE 'DROP TABLE fact_sales_daily CASCADE CONSTRAINTS';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
BEGIN
   EXECUTE IMMEDIATE 'DROP TABLE fact_inventory_snapshot CASCADE CONSTRAINTS';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
BEGIN
   EXECUTE IMMEDIATE 'DROP TABLE dim_product CASCADE CONSTRAINTS';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
BEGIN
   EXECUTE IMMEDIATE 'DROP TABLE dim_supplier CASCADE CONSTRAINTS';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/

-- 1. Dimension: Supplier
CREATE TABLE dim_supplier (
    supplier_id        VARCHAR2(10) PRIMARY KEY,
    supplier_name      VARCHAR2(100) NOT NULL,
    avg_lead_time_days NUMBER(5,1) NOT NULL,
    max_lead_time_days NUMBER(5,1) NOT NULL
);

-- 2. Dimension: Product
CREATE TABLE dim_product (
    product_id          VARCHAR2(15) PRIMARY KEY,
    product_name        VARCHAR2(100) NOT NULL,
    category            VARCHAR2(50) NOT NULL,
    supplier_id         VARCHAR2(10) REFERENCES dim_supplier(supplier_id),
    unit_cost_inr       NUMBER(10,2) NOT NULL,
    selling_price_inr   NUMBER(10,2) NOT NULL,
    warehouse_location  VARCHAR2(50) NOT NULL
);

-- 3. Fact: Inventory Snapshot & ROP Metrics
CREATE TABLE fact_inventory_snapshot (
    snapshot_id         NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    product_id          VARCHAR2(15) REFERENCES dim_product(product_id),
    current_stock       NUMBER(10) NOT NULL,
    total_90d_sold      NUMBER(10) DEFAULT 0,
    avg_daily_demand    NUMBER(10,2) DEFAULT 0,
    max_daily_demand    NUMBER(10) DEFAULT 0,
    effective_max_lt    NUMBER(5) NOT NULL,
    safety_stock        NUMBER(10) NOT NULL,
    reorder_point       NUMBER(10) NOT NULL,
    stock_cover_days    NUMBER(10,1),
    stock_status        VARCHAR2(50),
    snapshot_date       DATE DEFAULT SYSDATE
);

-- 4. Fact: Daily Sales Transactions
CREATE TABLE fact_sales_daily (
    sale_id        VARCHAR2(20) PRIMARY KEY,
    sale_date      DATE NOT NULL,
    product_id     VARCHAR2(15) REFERENCES dim_product(product_id),
    quantity_sold  NUMBER(10) CHECK (quantity_sold > 0),
    revenue_inr    NUMBER(12,2) NOT NULL
);

-- 5. Fact: Purchase Orders (Lead-Time Tracking)
CREATE TABLE fact_purchase_orders (
    po_id               VARCHAR2(20) PRIMARY KEY,
    product_id          VARCHAR2(15) REFERENCES dim_product(product_id),
    supplier_id         VARCHAR2(10) REFERENCES dim_supplier(supplier_id),
    order_date          DATE NOT NULL,
    expected_lead_time  NUMBER(5) NOT NULL,
    actual_lead_time    NUMBER(5) NOT NULL,
    delivery_date       DATE NOT NULL,
    order_qty           NUMBER(10) NOT NULL,
    status              VARCHAR2(20)
);

-- 6. Alert Log Table Populated by PL/SQL Procedure
CREATE TABLE tbl_stock_alerts (
    alert_id              NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    product_id            VARCHAR2(15) REFERENCES dim_product(product_id),
    product_name          VARCHAR2(100),
    current_stock         NUMBER(10),
    reorder_point         NUMBER(10),
    safety_stock          NUMBER(10),
    alert_severity        VARCHAR2(30),
    recommended_order_qty NUMBER(10),
    alert_message         VARCHAR2(255),
    created_at            TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
