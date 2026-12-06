# Problem Statement, KPI Definitions & Acceptance Verification — Project 25

## 1. Business Problem Statement
Mid-sized multi-warehouse retail and industrial distributors frequently lose revenue from unexpected **stock-outs** on fast-moving SKUs while simultaneously tying up working capital in **zero-sales dead stock**. Static reorder thresholds fail when supplier delivery lead times fluctuate or daily demand spikes.

**Objective:** Build an end-to-end data analytics pipeline using **Python**, **Oracle SQL / PL/SQL**, and **Power BI** to:
1. Clean raw inventory, daily sales, and purchase order logs (handling duplicates, negative stock entries, and zero-sales items).
2. Dynamically compute **Safety Stock**, **Reorder Points (ROP)**, and **Stock Cover Days** incorporating actual supplier lead-time variability.
3. Automate stock-out and reorder alerts via an **Oracle PL/SQL stored procedure**.
4. Deliver an interactive **Power BI** dashboard for procurement and warehouse managers.

---

## 2. Core Formulas & KPI Definitions

| Metric / KPI | Mathematical Formula | Business Interpretation |
| :--- | :--- | :--- |
| **Average Daily Demand ($D_{avg}$)** | $rac{\sum 	ext{Units Sold}_{90d}}{90}$ | Baseline daily consumption rate over the 90-day observation window. |
| **Max Daily Demand ($D_{max}$)** | $\max(	ext{Daily Units Sold})$ | Peak single-day demand spike observed in the 90-day period. |
| **Effective Max Lead Time ($LT_{max}$)** | $\max(LT_{	ext{contracted\_max}}, LT_{	ext{observed\_max}})$ | Worst-case supplier replenishment duration derived from PO history. |
| **Safety Stock ($SS$)** | $\lceil (D_{max} 	imes LT_{max}) - (D_{avg} 	imes LT_{avg}) ceil$ | Buffer inventory protecting against simultaneous demand surges and supplier delays. |
| **Reorder Point ($ROP$)** | $\lceil (D_{avg} 	imes LT_{avg}) + SS ceil$ | Inventory threshold at which a new Purchase Order must be triggered. |
| **Stock Cover Days** | $rac{	ext{Current Cleaned Stock}}{D_{avg}}$ | Number of days current stock will last at average daily sales velocity (`999` if $D_{avg}=0$). |

---

## 3. Key Test Cases & Acceptance Criteria Audit

| Test Case / Criterion | Implementation & Verification Result | Status |
| :--- | :--- | :--- |
| **Test Case 1: Zero Sales Items** | `SKU005`, `SKU018`, and `SKU033` recorded 0 sales in 90 days. Handled without division-by-zero errors; assigned `stock_cover_days = 999.0` and flagged as `Zero Sales / Dead Stock`. | **PASSED** |
| **Test Case 2: Negative Stock Anomalies** | `SKU012` (`-12`) and `SKU029` (`-8`) detected in raw master data. Flagged in `negative_stock_flag = True`, clipped to `0` for physical stock calculations, and logged in the Data Quality Report. | **PASSED** |
| **Test Case 3: Lead-Time Variation** | Purchase order history analyzed across 120 POs; `effective_max_lt` dynamically adjusts upward whenever observed supplier delays exceed contracted max lead times (e.g., `SKU007` adjusted from 10 to 11 days). | **PASSED** |
| **Criterion: 10-Item Hand-Check Verification** | Exported `data/processed/hand_check_10_items_verification.csv` comparing Python outputs against manual step-by-step arithmetic for `SKU001`–`SKU010` (100% exact match). | **PASSED** |
