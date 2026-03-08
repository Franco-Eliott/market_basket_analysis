-- ============================================================================
-- SCRIPT 5: EXPORT RESULTS TO CSV
-- ============================================================================
-- Purpose: Export top pairs and summary statistics for Excel dashboard
-- ============================================================================

-- ============================================================================
-- EXPORT 1: Top 100 Product Pairs by Lift (for bundles)
-- ============================================================================

COPY (
    SELECT 
        product_a_code,
        product_a_name,
        product_b_code,
        product_b_name,
        pair_count AS times_bought_together,
        ROUND(lift, 2) AS lift,
        ROUND(confidence_a_to_b * 100, 1) AS confidence_a_to_b_percent,
        ROUND(confidence_b_to_a * 100, 1) AS confidence_b_to_a_percent,
        ROUND(support_ab * 100, 2) AS support_percent,
        'Bundle Opportunity' AS recommendation_type
    FROM retail.product_pairs_filtered
    ORDER BY lift DESC
    LIMIT 100
)
TO '/path/to/your/folder/market_basket_analysis/data/processed/top_100_pairs_by_lift.csv'
WITH (FORMAT CSV, HEADER TRUE, DELIMITER ',');

-- ============================================================================
-- EXPORT 2: Top 100 Product Pairs by Confidence (for cross-sell)
-- ============================================================================

COPY (
    SELECT 
        product_a_code,
        product_a_name,
        product_b_code,
        product_b_name,
        pair_count AS times_bought_together,
        ROUND(lift, 2) AS lift,
        ROUND(confidence_a_to_b * 100, 1) AS confidence_percent,
        ROUND(support_ab * 100, 2) AS support_percent,
        'Cross-Sell: When customer buys ' || product_a_name || ', recommend ' || product_b_name AS recommendation
    FROM retail.product_pairs_filtered
    ORDER BY confidence_a_to_b DESC
    LIMIT 100
)
TO '/path/to/your/folder/market_basket_analysis/data/processed/top_100_cross_sell_opportunities.csv'
WITH (FORMAT CSV, HEADER TRUE, DELIMITER ',');

-- ============================================================================
-- EXPORT 3: Summary Statistics
-- ============================================================================

COPY (
    SELECT 
        'Total Transactions' AS metric,
        COUNT(*)::TEXT AS value
    FROM retail.retail_clean
    
    UNION ALL
    
    SELECT 
        'Total Orders (Unique Invoices)',
        COUNT(DISTINCT InvoiceNo)::TEXT
    FROM retail.retail_clean
    
    UNION ALL
    
    SELECT 
        'Total Products (Unique StockCodes)',
        COUNT(DISTINCT StockCode)::TEXT
    FROM retail.retail_clean
    
    UNION ALL
    
    SELECT 
        'Total Customers',
        COUNT(DISTINCT CustomerID)::TEXT
    FROM retail.retail_clean
    
    UNION ALL
    
    SELECT 
        'Market Focus',
        'United Kingdom Only'
    
    UNION ALL
    
    SELECT 
        'Average Basket Size (items per order)',
        ROUND(AVG(items_per_order), 1)::TEXT
    FROM (
        SELECT InvoiceNo, COUNT(*) AS items_per_order
        FROM retail.retail_clean
        GROUP BY InvoiceNo
    ) basket_sizes
    
    UNION ALL
    
    SELECT 
        'Total Revenue (GBP)',
        '£' || TO_CHAR(ROUND(SUM(line_total_gbp), 2), 'FM999,999,999.00')
    FROM retail.retail_clean
    
    UNION ALL
    
    SELECT 
        'Average Order Value (GBP)',
        '£' || TO_CHAR(ROUND(AVG(order_total), 2), 'FM999.00')
    FROM (
        SELECT InvoiceNo, SUM(line_total_gbp) AS order_total
        FROM retail.retail_clean
        GROUP BY InvoiceNo
    ) order_totals
    
    UNION ALL
    
    SELECT 
        'Valid Product Pairs Found',
        COUNT(*)::TEXT
    FROM retail.product_pairs_filtered
    
    UNION ALL
    
    SELECT 
        'Pairs with Lift > 3 (Strong Bundle Candidates)',
        COUNT(*)::TEXT
    FROM retail.product_pairs_filtered
    WHERE lift > 3
    
    UNION ALL
    
    SELECT 
        'Pairs with Confidence > 50% (Strong Cross-Sell)',
        COUNT(*)::TEXT
    FROM retail.product_pairs_filtered
    WHERE confidence_a_to_b > 0.50 OR confidence_b_to_a > 0.50
)
TO '/path/to/your/folder/market_basket_analysis/data/processed/summary_statistics.csv'
WITH (FORMAT CSV, HEADER TRUE, DELIMITER ',');

-- If COPY command doesn't work, use this method
-- Run each query below and manually save results as CSV from pgAdmin:
-- Right-click query results → "Save results to file"

-- Query 1: Top pairs by Lift
SELECT 
    product_a_code,
    product_a_name,
    product_b_code,
    product_b_name,
    pair_count AS times_bought_together,
    ROUND(lift, 2) AS lift,
    ROUND(confidence_a_to_b * 100, 1) AS confidence_a_to_b_percent,
    ROUND(confidence_b_to_a * 100, 1) AS confidence_b_to_a_percent,
    ROUND(support_ab * 100, 2) AS support_percent
FROM retail.product_pairs_filtered
ORDER BY lift DESC
LIMIT 100;

-- Save as: top_100_pairs_by_lift.csv

-- Query 2: Top pairs by Confidence  
SELECT 
    product_a_code,
    product_a_name,
    product_b_code,
    product_b_name,
    pair_count AS times_bought_together,
    ROUND(lift, 2) AS lift,
    ROUND(confidence_a_to_b * 100, 1) AS confidence_percent,
    ROUND(support_ab * 100, 2) AS support_percent
FROM retail.product_pairs_filtered
ORDER BY confidence_a_to_b DESC
LIMIT 100;

-- Save as: top_100_cross_sell_opportunities.csv

-- Query 3: Summary statistics (run the full UNION query above)

-- Save as: summary_statistics.csv