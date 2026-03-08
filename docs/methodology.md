# Market Basket Analysis Methodology

## Overview

This document explains the technical methodology used in the Market Basket Analysis project.

---

## 1. Association Rule Mining

### What is Market Basket Analysis?

Market Basket Analysis is a data mining technique that discovers products frequently purchased together. It uses **Association Rule Mining** to find patterns in transaction data.

### Key Metrics Explained

#### Support

**Definition:** How frequently items appear together in all transactions

**Formula:**
```
Support(A,B) = (Transactions containing both A and B) / (Total Transactions)
```

**Example:**
- Total orders: 18,000
- Orders with Herb Marker Parsley AND Herb Marker Chives: 187
- Support = 187 / 18,000 = 0.0104 = 1.04%

**Interpretation:**
- Support of 1.04% means this pair appears in ~1 out of every 100 orders
- Higher support = more frequent pattern

---

#### Confidence

**Definition:** Probability of buying Product B given that Product A is purchased

**Formula:**
```
Confidence(A→B) = Support(A,B) / Support(A)
```

**Example:**
- Orders with both Parsley and Chives: 187
- Orders with only Parsley: 228
- Confidence(Parsley→Chives) = 187 / 228 = 0.82 = 82%

**Interpretation:**
- 82% of customers who buy Parsley also buy Chives
- Used for cross-sell recommendations

---

#### Lift

**Definition:** How much more likely two items are bought together compared to random chance

**Formula:**
```
Lift(A,B) = Support(A,B) / (Support(A) × Support(B))
```

**Example:**
- Support(Parsley, Chives) = 0.0104
- Support(Parsley) = 0.0127
- Support(Chives) = 0.0114
- Lift = 0.0104 / (0.0127 × 0.0114) = 72.32

**Interpretation:**
- Lift = 1: No association (random)
- Lift > 1: Positive association
- Lift = 72.32: Items bought together 72 times more than random

**Why is Lift high for matching sets?**

Herb markers are sold as matching collections. Customers don't buy randomly - they intentionally complete the set. This creates extremely high lift values (70-72), which is expected and correct for complementary product sets.

---

## 2. Data Processing Pipeline

### Stage 1: Data Extraction

**Input:** UCI Online Retail Excel file (22.6 MB)

**Process:**
1. Convert `.xlsx` to `.csv` format
2. Preserve data types (text, numeric, datetime)
3. Maintain UTF-8 encoding

**Output:** CSV file ready for database import

---

### Stage 2: Data Import

**Database:** PostgreSQL

**Process:**
```sql
CREATE TABLE retail_raw (
    InvoiceNo VARCHAR(20),
    StockCode VARCHAR(20),
    Description TEXT,
    Quantity INTEGER,
    InvoiceDate TEXT,
    UnitPrice NUMERIC(10,2),
    CustomerID VARCHAR(20),
    Country VARCHAR(100)
);

COPY retail_raw FROM 'online_retail.csv' CSV HEADER;
```

---

### Stage 3: Data Cleaning

**Filters Applied:**

1. **Country Filter:**
```sql
   WHERE Country = 'United Kingdom'
```
   - Rationale: UK represents 91% of data, reduces noise

2. **Remove Cancellations:**
```sql
   AND InvoiceNo NOT LIKE 'C%'
```
   - Cancellations don't represent actual purchases

3. **Remove Returns:**
```sql
   AND Quantity > 0
```
   - Returns create negative associations

4. **Remove Test Records:**
```sql
   AND StockCode NOT IN ('POST', 'D', 'M', 'BANK CHARGES', ...)
```
   - Administrative records aren't products

5. **Remove Invalid Data:**
```sql
   AND Description IS NOT NULL
   AND UnitPrice > 0
```

---

### Stage 4: Product Pair Generation

**Approach:** Self-join on InvoiceNo

**SQL Logic:**
```sql
SELECT 
    a.StockCode AS product_a,
    b.StockCode AS product_b,
    COUNT(DISTINCT a.InvoiceNo) AS pair_count
FROM retail_clean a
INNER JOIN retail_clean b
    ON a.InvoiceNo = b.InvoiceNo
    AND a.StockCode < b.StockCode  -- Avoid duplicates
WHERE a.StockCode != b.StockCode   -- Don't pair with itself
GROUP BY a.StockCode, b.StockCode;
```

**Why Self-Join?**
- Finds all products in the same order
- Creates all possible pairs
- Eliminates duplicate pairs (A,B) and (B,A)

**Example:**

Order #123 contains: [Parsley, Chives, Thyme]

Self-join creates pairs:
- (Parsley, Chives)
- (Parsley, Thyme)
- (Chives, Thyme)

---

### Stage 5: Metric Calculation

**Calculate Support:**
```sql
-- Individual product support
SELECT 
    StockCode,
    COUNT(DISTINCT InvoiceNo) / (SELECT COUNT(DISTINCT InvoiceNo) FROM retail_clean) AS support
FROM retail_clean
GROUP BY StockCode;

-- Product pair support
SELECT 
    product_a,
    product_b,
    pair_count / (SELECT COUNT(DISTINCT InvoiceNo) FROM retail_clean) AS support_ab
FROM product_pairs;
```

**Calculate Confidence:**
```sql
UPDATE product_pairs
SET confidence_a_to_b = support_ab / support_a,
    confidence_b_to_a = support_ab / support_b;
```

**Calculate Lift:**
```sql
UPDATE product_pairs
SET lift = support_ab / (support_a * support_b);
```

---

### Stage 6: Filtering

**Apply Minimum Thresholds:**
```sql
WHERE lift >= 1.5
  AND support_ab >= 0.01  -- 1%
  AND (confidence_a_to_b >= 0.30 OR confidence_b_to_a >= 0.30);
```

**Why These Thresholds?**

- **Lift ≥ 1.5:** Focus on positive associations
- **Support ≥ 1%:** Ensure meaningful frequency (appears in 180+ orders)
- **Confidence ≥ 30%:** Reasonable cross-sell probability

---

## 3. Validation Strategy

### Data Quality Checks

**After Import:**
- Row count verification
- NULL value analysis
- Date range check
- Sample data review

**After Cleaning:**
- Verify no cancellations remain
- Verify no negative quantities
- Verify only UK data
- Compare before/after counts

**After Calculations:**
- Lift value range check (1.5 to 100)
- Confidence range check (0 to 1)
- Support range check (0 to 1)
- No NULL values in metrics

### Business Logic Validation

**Manual Review:**
- Review top 20 pairs for business sense
- Verify matching sets appear together
- Check for unexpected associations
- Validate with domain knowledge

---

## 4. Statistical Considerations

### Why No Hypothesis Testing?

This is a **descriptive analysis** focused on pattern discovery, not inferential statistics.

### Minimum Sample Size

**Filtering Rationale:**
- Support ≥ 1% ensures ≥180 occurrences
- Reduces risk of random chance
- Focus on actionable patterns

---

## 5. Interpretation Guidelines

### Understanding High Lift Values

**Lift = 72 does NOT mean:**
-  72% of customers buy both
-  72% increase in sales

**Lift = 72 MEANS:**
- ✓ Items are bought together 72x more than if purchases were random
- ✓ Strong association exists
- ✓ Customers intentionally seek both products

### When High Lift is Expected

**Product Categories with Naturally High Lift:**
1. Matching sets (dishes, furniture, markers)
2. Complementary items (shampoo + conditioner)
3. Sequential purchases (printer + ink cartridge)
4. Collection items (book series, trading cards)

**Product Categories with Lower Lift:**
1. Staple items (bread, milk)
2. Unrelated categories
3. High-frequency individual items

---

## 6. Limitations

### Methodological Limitations

1. **Association ≠ Causation**
   - Lift shows correlation, not causality
   - Cannot determine why items are bought together

2. **No Temporal Dynamics**
   - Static snapshot in time
   - Doesn't show how patterns evolve

3. **No Customer Segmentation**
   - Treats all customers equally
   - Ignores demographic differences

4. **Frequency Bias**
   - Favors frequent items
   - May miss rare but valuable pairs

### Data Limitations

1. **Historical Data (2010-2011)**
   - May not reflect current behavior
   - Technology and trends have changed

2. **Single Market (UK)**
   - Results may not generalize
   - Cultural differences exist

3. **No External Factors**
   - Weather, promotions, marketing ignored
   - Seasonality partially present but not controlled