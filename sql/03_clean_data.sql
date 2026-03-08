-- ============================================================================
-- SCRIPT 3: CLEAN DATA
-- ============================================================================
-- Purpose: Remove bad records and keep only UK transactions
-- ============================================================================

-- ============================================================================
-- STEP 1: Create the clean table (UK ONLY)
-- ============================================================================

CREATE TABLE retail.retail_clean AS
WITH clean_column AS (
	SELECT 
	    InvoiceNo,
	    UPPER(StockCode) AS StockCode,
	    TRIM(Description) AS Description,  -- Remove extra spaces
	    Quantity,
	    InvoiceDate,
	    UnitPrice,
	    CustomerID,
	    Country,
	    -- Add calculated fields
	    (Quantity * UnitPrice) AS line_total_gbp,  -- Revenue per line item in Sterling
	    TO_TIMESTAMP(invoicedate, 'MM/DD/YYYY')::DATE AS invoice_date_only  -- Date without time for grouping
	FROM retail.retail_raw
	WHERE 
		-- Keep only United Kingdom
	    Country = 'United Kingdom'
		 
	    -- Remove cancellations (InvoiceNo starts with 'C')
	    AND InvoiceNo NOT LIKE 'C%'
	
		-- Remove test/admin (InvoiceNo starts with 'A')
	    AND InvoiceNo NOT LIKE 'A%'
	    
	    -- Remove returns (negative or zero quantity)
	    AND Quantity > 0
	    
	    -- Remove test/admin records (known non-product codes)
	    AND StockCode NOT IN ('B', 'D', 'm', 'M', 'S', 'CRUK', 'POST', 'BANK CHARGES', 'DOT', 'AMAZONFEE', 'C2') 
	    AND StockCode NOT LIKE 'gift%' -- remove gift vouchers. These are not normal products.
	    
	    -- Remove records with missing product information
	    AND Description IS NOT NULL
	    
	    -- Remove records with invalid prices
	    AND UnitPrice > 0
)

SELECT DISTINCT * -- This keeps only unique rows
FROM clean_column

-- Add index for faster queries
CREATE INDEX idx_clean_invoice ON retail.retail_clean(InvoiceNo);
CREATE INDEX idx_clean_stockcode ON retail.retail_clean(StockCode);
CREATE INDEX idx_clean_date ON retail.retail_clean(invoice_date_only);

-- Add comments
COMMENT ON TABLE retail.retail_clean IS 'Cleaned transaction data - UK only - ready for analysis';
COMMENT ON COLUMN retail.retail_clean.line_total_gbp IS 'Revenue in British Pounds (GBP)';

-- ============================================================================
-- VERIFICATION QUERIES - RUN THESE TO CHECK DATA QUALITY
-- ============================================================================

-- Check 1: Row count comparison
SELECT 
    'Raw Data (All Countries)' AS dataset,
    COUNT(*) AS row_count
FROM retail.retail_raw

UNION ALL

SELECT 
    'Raw Data (UK Only)',
    COUNT(*)
FROM retail.retail_raw
WHERE Country = 'United Kingdom'

UNION ALL

SELECT 
    'Clean Data (UK Only)',
    COUNT(*)
FROM retail.retail_clean

UNION ALL

SELECT 
    'Removed Records',
    (SELECT COUNT(*) FROM retail.retail_raw WHERE Country = 'United Kingdom') - 
    (SELECT COUNT(*) FROM retail.retail_clean);


-- Check 2: Verify ONLY UK remains
SELECT DISTINCT Country
FROM retail.retail_clean;
-- Should return only: United Kingdom

-- Check 3: Verify no bad records remain
SELECT 
    'Cancellations' AS check_type,
    COUNT(*) AS found
FROM retail.retail_clean
WHERE InvoiceNo LIKE 'C%'

UNION ALL

SELECT 
    'Negative Quantity',
    COUNT(*)
FROM retail.retail_clean
WHERE Quantity <= 0

UNION ALL

SELECT 
    'Zero Price',
    COUNT(*)
FROM retail.retail_clean
WHERE UnitPrice <= 0

UNION ALL

SELECT 
    'NULL Description',
    COUNT(*)
FROM retail.retail_clean
WHERE Description IS NULL

UNION ALL

SELECT 
    'Non-UK Records',
    COUNT(*)
FROM retail.retail_clean
WHERE Country != 'United Kingdom'

UNION ALL

-- check how many exact duplicates exist:
SELECT 
    'Exact Duplicates',
    COUNT(*)
FROM (
    SELECT *,
        COUNT(*) OVER (
            PARTITION BY invoiceno, stockcode, description,
                        quantity, invoicedate, unitprice,
                        customerid, country,
                        line_total_gbp, invoice_date_only
        ) AS dup_count
    FROM retail.retail_clean
) t
WHERE dup_count > 1;


-- All should return 0

-- Check 4: Date range
SELECT 
    MIN(invoice_date_only) AS first_date,
    MAX(invoice_date_only) AS last_date,
    COUNT(DISTINCT invoice_date_only) AS total_days
FROM retail.retail_clean;

-- Check 5: Summary statistics for UK clean data
SELECT 
    COUNT(*) AS total_transactions,
    COUNT(DISTINCT InvoiceNo) AS unique_invoices,
    COUNT(DISTINCT StockCode) AS unique_products,
    COUNT(DISTINCT CustomerID) AS unique_customers,
    ROUND(AVG(Quantity), 2) AS avg_quantity,
    ROUND(AVG(UnitPrice), 2) AS avg_price_gbp,
    ROUND(AVG(line_total_gbp), 2) AS avg_line_total_gbp
FROM retail.retail_clean;

-- Check 6: Top 10 products in UK by transaction count
WITH product_stats AS (
    SELECT 
        StockCode,
        COUNT(*) AS transaction_count,
        ROUND(AVG(UnitPrice), 2) AS avg_price_gbp,
        SUM(Quantity) AS total_quantity_sold
    FROM retail.retail_clean
    GROUP BY StockCode),
Description AS (
	SELECT StockCode, MIN(Description) AS Description
    FROM retail.retail_clean
    GROUP BY StockCode
)

SELECT 
    ps.StockCode,
    d.Description,
    ps.transaction_count,
    ps.avg_price_gbp,
    ps.total_quantity_sold
FROM product_stats ps
LEFT JOIN Description d 
ON ps.StockCode = d.StockCode
ORDER BY ps.transaction_count DESC
LIMIT 10;


-- Compare UK vs All Countries
-- This shows why focusing on UK is a good decision
SELECT 
    Country,
    COUNT(*) AS transaction_count,
    ROUND(COUNT(*)::NUMERIC * 100 / SUM(COUNT(*)) OVER (), 1) AS percentage
FROM retail.retail_raw
GROUP BY Country
ORDER BY transaction_count DESC
LIMIT 10;
