# Market Basket Analysis - UK Online Retail

## Project Overview

**Business Problem:**  
Which products are frequently purchased together by UK customers in our online retail store, and how can we identify high-value product pairs to create bundles and cross-sell opportunities that increase Average Order Value (AOV)?

---

## Table of Contents

1. [Business Context](#business-context)
2. [Data Overview](#data-overview)
3. [Methodology](#methodology)
4. [Key Results](#key-results)
5. [Business Recommendations](#business-recommendations)
6. [Project Structure](#project-structure)
7. [How to Reproduce](#how-to-reproduce)
8. [Contact](#contact)

---

## Business Context

### Success Metrics

This analysis uses three key metrics to identify product relationships:

**1. Support** - How often products appear together
- Formula: `Support(A,B) = Orders containing both A and B / Total Orders`
- Threshold: ≥ 1% (appears in at least 1% of all orders)

**2. Confidence** - Probability of buying B when buying A
- Formula: `Confidence(A→B) = Support(A,B) / Support(A)`
- Threshold: ≥ 30% (at least 30% probability)

**3. Lift** - How much more likely items are bought together
- Formula: `Lift(A,B) = Support(A,B) / (Support(A) × Support(B))`
- Threshold: ≥ 1.5 (bought together more than random chance)
- Interpretation:
  - Lift = 1: No association
  - Lift > 1: Positive association
  - Lift = 72: Items bought together 72x more than random

---

## Data Overview

**Source:** [UCI Machine Learning Repository - Online Retail Dataset](https://archive.ics.uci.edu/ml/datasets/Online+Retail)

**Original Data:**
- Total transactions: 541,909
- Time period: December 2010 - December 2011
- Countries: 38 countries

**Analysis Focus:**
After initial exploration, I focused the analysis on United Kingdom customers only (91% of data). The UK represents 91% of all transactions (495k out of 541k), and limiting to one market provides:

- Cleaner product association patterns
- Stronger Lift values with less noise
- More reliable recommendations for the UK market
- Reduced bias from small-volume international orders

![Analysis Focus](../image/Analysis%20Focus.png)

**After Cleaning:**

![After Cleaning](../image/After%20Cleaning.png)

**Data Cleaning Steps:**
1. Removed cancellations (InvoiceNo starting with 'C')
2. Removed returns (Quantity ≤ 0)
3. Removed test/admin records (StockCode: POST, D, M, BANK CHARGES)
4. Removed missing product information
5. Filtered to UK customers only
6. Kept only positive unit prices

---

## Methodology

For detailed methodology and analysis pipeline, see [methodology.md](./methodology.md)

---

### Tools Used

- **Database:** PostgreSQL (data cleaning & calculations)
- **Visualization:** Microsoft Excel (dashboard & charts)

---

## Key Results

### Summary Statistics

![Summary Statistics](../image/Summary%20Statistics.png)

### Top Product Bundles (By Lift)

![Product Bundles (By Lift)](../image/Product%20Bundles%20(By%20Lift).png)

### Key Insights

**1. Matching Product Sets Drive High Lift Values**

The top associations are **matching product collections** that customers buy as complete sets:

- **Herb Markers** (Lift: 70-72) - Customers buy all 6 herb markers together
- **Regency Tea Sets** (Lift: 35-50) - Matching plates, teapots, sugar bowls
- **Poppy's Playhouse** (Lift: 34-38) - Dollhouse furniture room sets
- **Wooden Decorations** (Lift: 42-46) - Holiday decoration sets

**2. Strong Cross-Sell Opportunities**

- 93% of customers who buy Herb Marker Thyme also buy Herb Marker Rosemary

![Top 5 Cross-Sell By Confidence](../image/Top%205%20Cross-Sell%20By%20Confidence.png)

**3. Bundle Potential**

![Top 5  Product Bundles By Lift](../image/Top%205%20%20Product%20Bundles%20By%20Lift.png)

---

## Business Recommendations

### 1. Create Pre-Made Product Bundles

**High Priority:**
- **"Complete Herb Garden Marker Set"** - All 6 herb markers
  - Expected adoption: 80-92% of customers already buy multiple markers
  - Suggested discount: 10-15% for complete set
  - Projected impact: Increase basket size by 20-30%

- **"Regency Tea Set Collection"** - Matching tea plates, cups, teapot, sugar bowl
  - Lift values: 35-50 across set pieces
  - Bundle different color variations

- **"Poppy's Playhouse Complete Set"** - All room furniture sets
  - Customers buy 2-3 room sets together

### 2. Implement "Frequently Bought Together" Feature

**On Product Pages:**
- When customer views "Herb Marker Parsley", show:
  - "Customers who bought this also bought: Herb Marker Chives (82% of the time)"
  - Display top 3 related products based on Confidence scores

### 3. Cross-Sell Email Campaigns

**Automated Recommendations:**
- When customer purchases one herb marker, send email within 48 hours:
  - Subject: "Complete Your Herb Garden Set"
  - Show remaining markers with high confidence scores
  - Expected conversion: 30-50% (based on confidence metrics)

---

## Project Structure
```
market_basket_analysis/
├── data/
│   ├── raw/
│   │   ├── online_retail.csv
│   │   └── Clean_Data_UK_Only.csv
│   └── processed/
│       ├── top_100_pairs_by_lift.csv
│       ├── top_100_cross_sell_opportunities.csv
│       └── summary_statistics.csv
├── docs/
│   ├── README.md
│   └── methodology.md
├── excel/
├── image/
├── sql/
│   ├── 01_create_database.sql
│   ├── 02_import_data.sql
│   ├── 03_clean_data.sql
│   ├── 04_calculate_pairs.sql
│   └── 05_export_results.sql
└── validation/
    └── quality_checks.sql
```

---

## How to Reproduce

### Step 1: Download Data

1. Download UCI Online Retail dataset from [UCI ML Repository](https://archive.ics.uci.edu/ml/datasets/Online+Retail)
2. Save as `online_retail.xlsx`
3. Convert to CSV and place in `data/raw/`

### Step 2: Run SQL Scripts

Execute scripts in order:
```bash
cd sql/
psql market_basket_analysis < 01_create_database.sql
psql market_basket_analysis < 02_import_data.sql
psql market_basket_analysis < 03_clean_data.sql
psql market_basket_analysis < 04_calculate_pairs.sql
psql market_basket_analysis < 05_export_results.sql
```

### Step 3: Validate Results
```bash
psql market_basket_analysis < validation/quality_checks.sql
```

### Step 4: Build Dashboard

1. Open Excel
2. Import 3 CSV files from `data/processed/`
3. Create charts and pivot tables
4. Format dashboard
5. Save as `market_basket_dashboard.xlsx`

---

## Contact
 
**LinkedIn:** [https://www.linkedin.com/in/franco-welaji/](https://www.linkedin.com/in/franco-welaji/)  

---

**If you found this analysis helpful, please star this repository!**