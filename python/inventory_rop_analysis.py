"""
Project 25: Inventory and Stock-Out Analysis
Domain: Operations, IT and Supply Chain
Author: Bhoomi Jaiswal (2nd Year B.Tech Data Analyst Project - ABES)
Description:
    End-to-end ETL, anomaly handling (duplicates, null/negative sales, negative stock),
    lead-time variability computation, Safety Stock & Reorder Point (ROP) modeling,
    and 10-item manual verification audit.
"""

import pandas as pd
import numpy as np
import os

def run_inventory_pipeline():
    raw_dir = "../data/raw"
    proc_dir = "../data/processed"
    os.makedirs(proc_dir, exist_ok=True)

    # 1. Load Raw Datasets
    df_prod_raw = pd.read_csv(f"{raw_dir}/inventory_master_raw.csv")
    df_sales_raw = pd.read_csv(f"{raw_dir}/sales_transactions_raw.csv")
    df_po_raw = pd.read_csv(f"{raw_dir}/purchase_orders_raw.csv")

    print(f"Loaded Raw Rows -> Products: {len(df_prod_raw)}, Sales: {len(df_sales_raw)}, POs: {len(df_po_raw)}")

    # 2. Data Cleaning & Edge-Case Handling
    # A. Deduplicate Product Master
    df_prod = df_prod_raw.drop_duplicates(subset=["product_id"]).copy()

    # B. Handle Negative Stock Anomalies (Test Case 2)
    df_prod["negative_stock_flag"] = df_prod["current_stock"] < 0
    df_prod["cleaned_stock"] = df_prod["current_stock"].clip(lower=0)

    # C. Clean Sales Transactions (Remove duplicates, nulls, and negative quantities)
    df_sales = df_sales_raw.drop_duplicates(subset=["sale_id"]).copy()
    df_sales = df_sales.dropna(subset=["quantity_sold"])
    df_sales = df_sales[df_sales["quantity_sold"] > 0].copy()
    df_sales["quantity_sold"] = df_sales["quantity_sold"].astype(int)

    # 3. Demand Aggregation (90-Day Window)
    total_days = 90
    daily_sales = df_sales.groupby(["product_id", "sale_date"])["quantity_sold"].sum().reset_index()

    demand_records = []
    for pid in df_prod["product_id"]:
        sub = daily_sales[daily_sales["product_id"] == pid]
        total_sold = int(sub["quantity_sold"].sum())
        avg_daily = round(total_sold / total_days, 2)
        max_daily = int(sub["quantity_sold"].max()) if not sub.empty else 0
        demand_records.append({
            "product_id": pid,
            "total_90d_units_sold": total_sold,
            "avg_daily_demand": avg_daily,
            "max_daily_demand": max_daily
        })
    df_demand = pd.DataFrame(demand_records)

    # 4. Lead-Time Variation Calculation from Purchase Orders (Test Case 3)
    lt_stats = df_po_raw.groupby("product_id").agg(
        observed_avg_lt=("actual_lead_time", "mean"),
        observed_max_lt=("actual_lead_time", "max")
    ).reset_index()

    df_master = df_prod.merge(df_demand, on="product_id", how="left").merge(lt_stats, on="product_id", how="left")
    df_master["effective_avg_lt"] = df_master["observed_avg_lt"].fillna(df_master["avg_lead_time_days"]).round(1)
    df_master["effective_max_lt"] = np.maximum(
        df_master["max_lead_time_days"],
        df_master["observed_max_lt"].fillna(0)
    ).astype(int)

    # 5. Reorder Point (ROP) & Safety Stock Modeling
    # Formula:
    #   Lead Time Demand = Avg Daily Demand * Avg Lead Time
    #   Safety Stock     = (Max Daily Demand * Max Lead Time) - (Avg Daily Demand * Avg Lead Time)
    #   Reorder Point    = Lead Time Demand + Safety Stock
    df_master["lead_time_demand"] = (df_master["avg_daily_demand"] * df_master["avg_lead_time_days"]).round(1)
    df_master["safety_stock"] = np.ceil(
        np.maximum(
            0,
            (df_master["max_daily_demand"] * df_master["effective_max_lt"]) -
            (df_master["avg_daily_demand"] * df_master["avg_lead_time_days"])
        )
    ).astype(int)
    df_master["reorder_point"] = np.ceil(df_master["lead_time_demand"] + df_master["safety_stock"]).astype(int)

    # 6. Stock Cover Days & Status Flagging (Test Case 1: Zero Sales Items)
    df_master["stock_cover_days"] = np.where(
        df_master["avg_daily_demand"] > 0,
        (df_master["cleaned_stock"] / df_master["avg_daily_demand"]).round(1),
        999.0
    )

    def get_status(row):
        if row["negative_stock_flag"]:
            return "Data Anomaly (Negative Stock)"
        if row["total_90d_units_sold"] == 0:
            return "Zero Sales / Dead Stock"
        if row["cleaned_stock"] == 0:
            return "Stock-Out (Critical)"
        if row["cleaned_stock"] <= row["safety_stock"]:
            return "Critical Risk (Below Safety Stock)"
        if row["cleaned_stock"] <= row["reorder_point"]:
            return "Reorder Now (Below ROP)"
        return "Healthy"

    df_master["stock_status"] = df_master.apply(get_status, axis=1)
    df_master["inventory_value_inr"] = (df_master["cleaned_stock"] * df_master["unit_cost_inr"]).round(2)

    # Export Processed Outputs
    df_master.to_csv(f"{proc_dir}/inventory_rop_master_clean.csv", index=False)
    df_sales.to_csv(f"{proc_dir}/sales_transactions_clean.csv", index=False)
    df_po_raw.to_csv(f"{proc_dir}/purchase_orders_clean.csv", index=False)

    # Hand-Check 10 Sample Items Verification
    sample_10 = df_master.head(10)[[
        "product_id", "product_name", "avg_daily_demand", "max_daily_demand",
        "avg_lead_time_days", "effective_max_lt", "safety_stock",
        "reorder_point", "cleaned_stock", "stock_cover_days", "stock_status"
    ]]
    sample_10.to_csv(f"{proc_dir}/hand_check_10_items_verification.csv", index=False)
    print("\nPipeline Completed Successfully! Status Breakdown:")
    print(df_master["stock_status"].value_counts())

if __name__ == "__main__":
    run_inventory_pipeline()
