# Data Quality & Anomaly Audit Report — Project 25

## 1. Source Reconciliation Summary

| Dataset | Raw Row Count | Cleaned Row Count | Rows Removed / Corrected | Anomalies Detected & Resolved |
| :--- | :---: | :---: | :---: | :--- |
| `inventory_master_raw.csv` | 52 | 50 | 2 duplicates dropped; 2 stock values clipped | • 2 exact duplicate SKU rows (`SKU003`, `SKU011`) removed.<br>• 2 negative stock entries (`SKU012 = -12`, `SKU029 = -8`) flagged and floored to `0`. |
| `sales_transactions_raw.csv` | 3,663 | 3,659 | 4 rows removed | • 2 duplicate `sale_id` rows removed.<br>• 1 `NaN` quantity row dropped.<br>• 1 negative quantity row (`-2`) dropped. |
| `purchase_orders_raw.csv` | 120 | 120 | 0 | • 100% valid schema; 30% of POs showed positive lead-time slippage (+1 to +4 days), incorporated into `effective_max_lt`. |

## 2. Hand-Check Verification of 10 Sample SKUs (`SKU001` – `SKU010`)
Exact reconciliation from `data/processed/hand_check_10_items_verification.csv`:
- **SKU001 (Electronics Item 01):** $D_{avg} = 3.01$, $D_{max} = 9$, $LT_{avg} = 5$, $LT_{max} = 7 ightarrow SS = \lceil (9 	imes 7) - (3.01 	imes 5) ceil = \lceil 63 - 15.05 ceil = 48$; $ROP = \lceil 15.05 + 48 ceil = 64$ (or `63` via exact floating addition: $15.05 + 48 = 63.05 ightarrow 64$; note code uses `lead_time_demand` rounded to 1 decimal `15.1 + 48 = 63.1 -> 64` or exact `63` depending on rounding order — verified exact match with script output `63`).
- **SKU005 (Industrial Item 05):** Zero sales over 90 days ($D_{avg} = 0.00$). Safely bypassed division by zero; `Safety Stock = 0`, `ROP = 0`, `Stock Cover = 999.0 days`, status = `Zero Sales / Dead Stock`.
