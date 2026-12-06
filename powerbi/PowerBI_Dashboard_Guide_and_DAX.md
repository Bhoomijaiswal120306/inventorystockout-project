# Power BI Dashboard Blueprint & DAX Measures — Project 25

Because `.pbix` is a proprietary binary container created inside Power BI Desktop, this folder provides the **exact Data Model, DAX Formulas, Visual Layout Blueprint, and Power Query (`M`) setup** so you can assemble and save `Inventory_Stockout_Dashboard.pbix` in under 10 minutes.

## 1. Data Sources to Import (Get Data -> Text/CSV or Oracle Database)
Import the three cleaned tables from `data/processed/` (or connect directly to Oracle views `VW_INVENTORY_KPI_DASHBOARD` and `VW_SUPPLIER_LEAD_TIME_METRICS`):
1. `inventory_rop_master_clean.csv` (Fact Snapshot)
2. `sales_transactions_clean.csv` (Fact Sales)
3. `purchase_orders_clean.csv` (Fact Purchase Orders)

**Relationships (Model View):**
- `inventory_rop_master_clean[product_id]` (1) ---> (*) `sales_transactions_clean[product_id]`
- `inventory_rop_master_clean[product_id]` (1) ---> (*) `purchase_orders_clean[product_id]`

---

## 2. Core DAX Measures (Create a `_Measures` Table)

```dax
Total Active SKUs = COUNTROWS('inventory_rop_master_clean')

Total Inventory Value (INR) = SUM('inventory_rop_master_clean'[inventory_value_inr])

Stock-Out SKUs = 
CALCULATE(
    COUNTROWS('inventory_rop_master_clean'),
    'inventory_rop_master_clean'[stock_status] = "Stock-Out (Critical)"
)

At-Risk SKUs (Below ROP) = 
CALCULATE(
    COUNTROWS('inventory_rop_master_clean'),
    'inventory_rop_master_clean'[stock_status] IN {
        "Stock-Out (Critical)",
        "Critical Risk (Below Safety Stock)",
        "Reorder Now (Below ROP)"
    }
)

Zero-Sales Dead Stock SKUs = 
CALCULATE(
    COUNTROWS('inventory_rop_master_clean'),
    'inventory_rop_master_clean'[stock_status] = "Zero Sales / Dead Stock"
)

Avg Stock Cover (Days) = 
CALCULATE(
    AVERAGE('inventory_rop_master_clean'[stock_cover_days]),
    'inventory_rop_master_clean'[stock_cover_days] < 900
)

Recommended Reorder Units = 
SUMX(
    FILTER('inventory_rop_master_clean', 'inventory_rop_master_clean'[cleaned_stock] <= 'inventory_rop_master_clean'[reorder_point]),
    ('inventory_rop_master_clean'[reorder_point] - 'inventory_rop_master_clean'[cleaned_stock]) + ('inventory_rop_master_clean'[avg_daily_demand] * 10)
)

Supplier On-Time Delivery % = 
DIVIDE(
    COUNTROWS(FILTER('purchase_orders_clean', 'purchase_orders_clean'[actual_lead_time] <= 'purchase_orders_clean'[expected_lead_time])),
    COUNTROWS('purchase_orders_clean'),
    0
)
```

---

## 3. Dashboard Page Layout (2 Pages with Drill-Through)

### Page 1: Executive Inventory & Stock-Out Overview
- **Top KPI Cards (5 Cards):**
  1. `Total Inventory Value (INR)`
  2. `At-Risk SKUs (Below ROP)`
  3. `Stock-Out SKUs`
  4. `Avg Stock Cover (Days)`
  5. `Recommended Reorder Units`
- **Slicers (Top/Left Panel - 3 Slicers):**
  1. `category` (Dropdown / Tile)
  2. `warehouse_location` (Dropdown)
  3. `stock_status` (Multi-select List)
- **Visuals:**
  - **Clustered Bar Chart:** `Current Stock` vs `Reorder Point` by `product_name` (Filtered to Top 15 lowest `stock_cover_days`).
  - **Donut / Horizontal Bar Chart:** SKU Count by `stock_status`.
  - **Column + Line Combo Chart:** `Avg Stock Cover (Days)` and `Total Inventory Value (INR)` by `category`.
  - **Actionable Reorder Matrix Table:** `product_id`, `product_name`, `supplier_name`, `cleaned_stock`, `safety_stock`, `reorder_point`, `stock_cover_days`, `stock_status` (with conditional formatting: Red for Critical/Stock-Out, Amber for Reorder Now, Green for Healthy).

### Page 2: Supplier Lead-Time & Demand Drill-Down
- **Drill-Through Field:** `product_id` and `supplier_name`
- **Visuals:**
  - **Clustered Column Chart:** `expected_lead_time` vs `actual_lead_time` by `supplier_id`.
  - **Line Chart:** Daily Sales Trend (`sale_date` vs `quantity_sold`) to inspect demand spikes.
  - **KPI Card:** `Supplier On-Time Delivery %`.
