-- ============================================================================
-- QUALITY CHECKS - RUN ALL THESE BEFORE MOVING TO EXCEL
-- ============================================================================

-- Check 1: Data pipeline completeness
SELECT 
    'retail_raw' AS table_name,
    COUNT(*) AS row_count
FROM retail.retail_raw

UNION ALL

SELECT 'retail_clean', COUNT(*) FROM retail.retail_clean
UNION ALL
SELECT 'product_support', COUNT(*) FROM retail.product_support
UNION ALL
SELECT 'product_pairs_filtered', COUNT(*) FROM retail.product_pairs_filtered;

-- All tables should have data

-- Check 2: No invalid metrics
SELECT 
    'Invalid Lift (< 0 or NULL)' AS issue,
    COUNT(*) AS count
FROM retail.product_pairs_filtered
WHERE lift < 0 OR lift IS NULL

UNION ALL

SELECT 
    'Invalid Confidence (< 0 or > 1 or NULL)',
    COUNT(*)
FROM retail.product_pairs_filtered
WHERE confidence_a_to_b < 0 OR confidence_a_to_b > 1 OR confidence_a_to_b IS NULL;

-- Both should be 0

-- Check 3: Top 5 pairs preview
SELECT 
    product_a_name,
    product_b_name,
    ROUND(lift, 2) AS lift,
    ROUND(confidence_a_to_b * 100, 1) AS confidence_pct,
    pair_count
FROM retail.product_pairs_filtered
ORDER BY lift DESC
LIMIT 5;

-- Check 4: Verify CSV export counts
SELECT 
    'Expected in top_lift CSV' AS check_item,
    LEAST(COUNT(*), 100)::TEXT AS expected_rows
FROM retail.product_pairs_filtered
WHERE lift >= 1.5;

-- ============================================================================
-- IF ALL CHECKS PASS, YOU'RE READY FOR PHASE 2: EXCEL DASHBOARD!
-- ============================================================================