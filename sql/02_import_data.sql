-- ============================================================================
-- SCRIPT 2: IMPORT CSV DATA INTO DATABASE
-- ============================================================================
-- Purpose: Load the CSV file into the retail_raw table
-- ============================================================================

-- ============================================================================
-- OPTION A: Using pgAdmin (Graphical Interface)
-- ============================================================================
-- 1. Right-click on table 'retail.retail_raw'
-- 2. Select "Import/Export Data"
-- 3. Choose "Import"
-- 4. Select your CSV file: data/raw/online_retail.csv
-- 5. Format: CSV
-- 6. Header: Yes (first row contains column names)
-- 7. Delimiter: Comma
-- 8. Click "OK"

-- ============================================================================
-- OPTION B: Using COPY command (Command Line)
-- ============================================================================
-- Replace '/path/to/your/folder/' with your actual path

COPY retail.retail_raw(
    InvoiceNo,
    StockCode,
    Description,
    Quantity,
    InvoiceDate,
    UnitPrice,
    CustomerID,
    Country
)
FROM '/path/to/your/folder/market_basket_analysis/data/raw/online_retail.csv'
DELIMITER ','
CSV HEADER;

-- ============================================================================
-- VERIFICATION QUERIES
-- ============================================================================

-- Check 1: Count total rows
SELECT COUNT(*) AS total_rows 
FROM retail.retail_raw;

-- Check 2: View first 10 rows
SELECT * 
FROM retail.retail_raw 
LIMIT 10;

-- Check 3: Check for NULL values in each column
SELECT 
    COUNT(*) AS total_rows,
    COUNT(InvoiceNo) AS has_invoice,
    COUNT(StockCode) AS has_stockcode,
    COUNT(Description) AS has_description,
    COUNT(Quantity) AS has_quantity,
    COUNT(InvoiceDate) AS has_date,
    COUNT(UnitPrice) AS has_price,
    COUNT(CustomerID) AS has_customer,
    COUNT(Country) AS has_country
FROM retail.retail_raw;

-- CustomerID and Description may have NULLs, others should match total_rows

-- Check 4: Sample of different record types
SELECT 
    InvoiceNo,
    StockCode,
    Description,
    Quantity,
    UnitPrice
FROM retail.retail_raw
WHERE InvoiceNo LIKE 'C%'  -- Cancellations
LIMIT 5;

SELECT 
    InvoiceNo,
    StockCode,
    Description,
    Quantity,
    UnitPrice
FROM retail.retail_raw
WHERE Quantity < 0  -- Returns
LIMIT 5;

-- ============================================================================
-- SUMMARY STATISTICS
-- ============================================================================

SELECT 
    'Total Rows' AS metric,
    COUNT(*)::TEXT AS value
FROM retail.retail_raw

UNION ALL

SELECT 
    'Unique Invoices',
    COUNT(DISTINCT InvoiceNo)::TEXT
FROM retail.retail_raw

UNION ALL

SELECT 
    'Unique Products',
    COUNT(DISTINCT StockCode)::TEXT
FROM retail.retail_raw

UNION ALL

SELECT 
    'Unique Customers',
    COUNT(DISTINCT CustomerID)::TEXT
FROM retail.retail_raw

UNION ALL

SELECT 
    'Countries',
    COUNT(DISTINCT Country)::TEXT
FROM retail.retail_raw;