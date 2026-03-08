-- ============================================================================
-- SCRIPT 4: CALCULATE PRODUCT PAIRS AND METRICS
-- ============================================================================
-- Purpose: Find products bought together and calculate Support, Confidence, Lift
-- ============================================================================

-- ============================================================================
-- STEP 1: Calculate total number of unique orders
-- ============================================================================

CREATE TABLE retail.order_stats AS
SELECT 
    COUNT(DISTINCT InvoiceNo) AS total_orders
FROM retail.retail_clean;

-- Check:
SELECT * FROM retail.order_stats;

-- ============================================================================
-- STEP 2: Calculate individual product support
-- ============================================================================
-- Support(A) = How many orders contain product A / Total orders

CREATE TABLE retail.product_support AS
WITH product_support AS (
    SELECT 
        StockCode,
        COUNT(DISTINCT InvoiceNo) AS orders_with_product,
        COUNT(DISTINCT InvoiceNo)::NUMERIC / (SELECT total_orders FROM retail.order_stats) AS support
    FROM retail.retail_clean
    GROUP BY StockCode
)

SELECT 
    ps.StockCode,
    d.Description,
    ps.orders_with_product,
    ps.support
FROM product_support ps
LEFT JOIN (
    SELECT StockCode, MIN(Description) AS Description
    FROM retail.retail_clean
    GROUP BY StockCode
) d ON ps.StockCode = d.StockCode;


-- Add index for faster joins
CREATE INDEX idx_product_support_code ON retail.product_support(StockCode);

-- Check: View top 20 products by support
SELECT 
    StockCode,
    Description,
    orders_with_product,
    ROUND(support * 100, 2) AS support_percent
FROM retail.product_support
ORDER BY support DESC
LIMIT 20;

-- ============================================================================
-- STEP 3: Create product pairs (self-join on InvoiceNo)
-- ============================================================================
-- This finds all products bought together in the same order

CREATE TABLE retail.product_pairs_raw AS
SELECT 
    a.InvoiceNo,
    a.StockCode AS product_a_code,
    a.Description AS product_a_name,
    b.StockCode AS product_b_code,
    b.Description AS product_b_name
FROM retail.retail_clean a
INNER JOIN retail.retail_clean b
    ON a.InvoiceNo = b.InvoiceNo
    AND a.StockCode < b.StockCode  -- Avoid duplicates (A,B) and (B,A)
WHERE a.StockCode != b.StockCode;  -- Don't pair product with itself

-- Check: How many pairs were found?
SELECT COUNT(*) AS total_pair_transactions
FROM retail.product_pairs_raw;

-- ============================================================================
-- STEP 4: Calculate pair statistics
-- ============================================================================

CREATE TABLE retail.product_pairs AS
WITH pair_stats AS (
    SELECT 
        product_a_code,
        product_b_code,
        COUNT(DISTINCT InvoiceNo) AS pair_count, -- How many times bought together
        COUNT(DISTINCT InvoiceNo)::NUMERIC / (SELECT total_orders FROM retail.order_stats) AS support_ab
    FROM retail.product_pairs_raw
    GROUP BY product_a_code, product_b_code),
Description AS (
	SELECT StockCode, MIN(Description) AS Description
    FROM retail.retail_clean
    GROUP BY StockCode
)

SELECT 
    ps.product_a_code,
    da.description AS product_a_name,
    ps.product_b_code,
    db.description AS product_b_name,
    ps.pair_count,
    ps.support_ab
FROM pair_stats ps
LEFT JOIN Description da 
ON ps.product_a_code = da.stockcode
LEFT JOIN Description db 
ON ps.product_b_code = db.stockcode;


-- ============================================================================
-- STEP 5: Add Support(A), Support(B), Confidence, and Lift
-- ============================================================================

ALTER TABLE retail.product_pairs
ADD COLUMN support_a NUMERIC,
ADD COLUMN support_b NUMERIC,
ADD COLUMN confidence_a_to_b NUMERIC,
ADD COLUMN confidence_b_to_a NUMERIC,
ADD COLUMN lift NUMERIC;

-- Update with calculations
UPDATE retail.product_pairs p
SET 
    support_a = (SELECT support FROM retail.product_support WHERE StockCode = p.product_a_code),
    support_b = (SELECT support FROM retail.product_support WHERE StockCode = p.product_b_code);

-- Calculate Confidence
-- Confidence(A→B) = Support(A,B) / Support(A)
UPDATE retail.product_pairs
SET 
    confidence_a_to_b = support_ab / NULLIF(support_a, 0),
    confidence_b_to_a = support_ab / NULLIF(support_b, 0);

-- Calculate Lift
-- Lift = Support(A,B) / (Support(A) * Support(B))
UPDATE retail.product_pairs
SET lift = support_ab / NULLIF(support_a * support_b, 0);

-- ============================================================================
-- STEP 6: Filter by minimum thresholds
-- ============================================================================

CREATE TABLE retail.product_pairs_filtered AS
SELECT *
FROM retail.product_pairs
WHERE 
    lift >= 1.5           -- Products bought together more than random
    AND support_ab >= 0.01  -- Appears in at least 1% of orders
    AND (confidence_a_to_b >= 0.30 OR confidence_b_to_a >= 0.30)  -- At least 30% probability
ORDER BY lift DESC;

-- Add indexes
CREATE INDEX idx_pairs_lift ON retail.product_pairs_filtered(lift DESC);
CREATE INDEX idx_pairs_conf_ab ON retail.product_pairs_filtered(confidence_a_to_b DESC);
CREATE INDEX idx_pairs_conf_ba ON retail.product_pairs_filtered(confidence_b_to_a DESC);

-- ============================================================================
-- VERIFICATION QUERIES
-- ============================================================================

-- Check 1: How many valid pairs found?
SELECT COUNT(*) AS valid_pairs
FROM retail.product_pairs_filtered;

-- Check 2: Statistics on metrics
SELECT 
    MIN(lift) AS min_lift,
    MAX(lift) AS max_lift,
    ROUND(AVG(lift), 2) AS avg_lift,
    MIN(confidence_a_to_b) AS min_confidence,
    MAX(confidence_a_to_b) AS max_confidence,
    ROUND(AVG(support_ab), 4) AS avg_support
FROM retail.product_pairs_filtered;

-- Check 3: Top 10 pairs by Lift
SELECT 
    product_a_name,
    product_b_name,
    pair_count AS times_bought_together,
    ROUND(lift, 2) AS lift,
    ROUND(confidence_a_to_b * 100, 1) AS confidence_a_to_b_pct,
    ROUND(confidence_b_to_a * 100, 1) AS confidence_b_to_a_pct,
    ROUND(support_ab * 100, 2) AS support_pct
FROM retail.product_pairs_filtered
ORDER BY lift DESC
LIMIT 10;

-- Check 4: Top 10 pairs by Confidence (best for cross-sell)
SELECT 
    product_a_name,
    product_b_name,
    pair_count AS times_bought_together,
    ROUND(lift, 2) AS lift,
    ROUND(confidence_a_to_b * 100, 1) AS confidence_a_to_b_pct,
    ROUND(support_ab * 100, 2) AS support_pct
FROM retail.product_pairs_filtered
ORDER BY confidence_a_to_b DESC
LIMIT 10;