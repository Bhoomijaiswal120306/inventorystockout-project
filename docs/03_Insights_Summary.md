# Executive Insights & Recommendations Summary — Project 25

## 1. Key Analytical Findings
1. **42% of Catalog Requires Immediate Procurement Action:** Out of 50 total SKUs, **21 SKUs** are below their Reorder Point (`1` complete stock-out, `17` below Safety Stock, and `3` between Safety Stock and ROP).
2. **Supplier Lead-Time Slippage Drives Stock-Out Risk:** Across 120 purchase orders, average actual delivery times exceeded contracted lead times by **0.5 to 0.7 days**, with worst-case spikes up to **+4 days** (`SUP04` reaching 14 days). Static ROP formulas without `effective_max_lt` underestimate safety stock by ~18%.
3. **Capital Trapped in Dead Stock & ERP Sync Errors:** Three SKUs (`SKU005`, `SKU018`, `SKU033`) had zero sales over 90 days while holding 200+ combined units, while two SKUs (`SKU012`, `SKU029`) showed negative stock balances indicating unrecorded Goods Receipt Notes (GRNs) in the warehouse system.

## 2. Actionable Recommendations
- **Immediate Expedited Replenishment:** Trigger urgent POs via `sp_generate_stock_alerts` for all **18 Critical/Stock-Out SKUs**, prioritizing `SKU047`, `SKU003`, `SKU021`, and `SKU014` which have less than 2 days of stock cover.
- **Enforce ERP Negative-Stock Validation:** Add a database `CHECK (current_stock >= 0)` constraint and mandatory GRN scan before dispatch to prevent negative inventory records.
- **Liquidate or Redistribute Dead Stock:** Run a 15–20% promotional bundle on `SKU005`, `SKU018`, and `SKU033` to free up warehouse space and working capital.
