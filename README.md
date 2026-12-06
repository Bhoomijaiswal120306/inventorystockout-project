# Project 25: Inventory and Stock-Out Analysis

**Domain:** Operations, IT and Supply Chain  
**Tech Stack:** Python (`pandas`, `numpy`, `matplotlib`, `seaborn`), Oracle SQL & PL/SQL, Power BI  

## Overview
An end-to-end supply chain analytics solution designed to prevent stock-outs, optimize safety stock buffers against supplier lead-time variability, detect ERP inventory anomalies, and automate procurement alerts.

## Repository Structure
```text
Project_25_Inventory_Stockout_Analysis/
├── data/
│   ├── raw/
│   │   ├── inventory_master_raw.csv          # Raw SKU master (includes duplicate & negative stock test cases)
│   │   ├── sales_transactions_raw.csv        # 90-day daily POS sales transactions
│   │   └── purchase_orders_raw.csv           # 120 supplier PO logs with actual lead-time variance
│   └── processed/
│       ├── inventory_rop_master_clean.csv    # Cleaned master with Safety Stock, ROP & Cover Days
│       ├── sales_transactions_clean.csv      # Deduplicated, validated sales records
│       ├── purchase_orders_clean.csv         # Validated PO records
│       └── hand_check_10_items_verification.csv # 10-SKU manual audit verification table
├── python/
│   ├── inventory_rop_analysis.py             # Modular Python ETL & ROP modeling script
│   └── Project_25_Inventory_Analysis.ipynb   # Interactive Jupyter Notebook
├── sql/
│   ├── 01_ddl_schema.sql                     # Oracle Star-Schema DDL (Tables & Constraints)
│   ├── 02_load_data.sql                      # Oracle SQL INSERT statements for instant setup
│   ├── 03_plsql_stock_alert_procedure.sql    # PL/SQL Stored Procedure (sp_generate_stock_alerts)
│   └── 04_analytical_queries_and_views.sql   # Analytical Views & Window-Function Queries
├── powerbi/
│   └── PowerBI_Dashboard_Guide_and_DAX.md    # Complete DAX measures, relationships & visual blueprint
├── docs/
│   ├── 01_Problem_Statement_and_KPIs.md      # Business scope, formulas & test-case matrix
│   ├── 02_Data_Quality_Report.md             # Reconciliation & anomaly audit report
│   └── 03_Insights_Summary.md                # Executive findings & supply chain recommendations
├── images/
│   ├── inventory_dashboard_charts.png        # 4-panel executive dashboard visual preview
│   └── star_schema_diagram.png               # Star Schema ER diagram
└── README.md
```

## Quick Start Guide
1. **Run Python Pipeline:**
   ```bash
   cd python
   python inventory_rop_analysis.py
   ```
2. **Deploy Oracle Database & PL/SQL Alerts:**
   Execute `sql/01_ddl_schema.sql` -> `sql/02_load_data.sql` -> `sql/03_plsql_stock_alert_procedure.sql` -> `sql/04_analytical_queries_and_views.sql` in Oracle SQL Developer or SQL*Plus.
3. **Build Power BI Dashboard:**
   Import `data/processed/*.csv` into Power BI Desktop and copy the DAX measures from `powerbi/PowerBI_Dashboard_Guide_and_DAX.md`.
