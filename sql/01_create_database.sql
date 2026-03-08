-- ============================================================================
-- SCRIPT 1: CREATE DATABASE AND TABLES
-- ============================================================================
-- Purpose: Set up the database and create the raw data table
-- ============================================================================

-- Create the database
CREATE DATABASE market_basket_analysis;

-- Create schema for organization (optional but recommended)
CREATE SCHEMA IF NOT EXISTS retail;

-- ============================================================================
-- TABLE 1: retail_raw (stores the original CSV data)
-- ============================================================================

CREATE TABLE retail.retail_raw (
    InvoiceNo VARCHAR(20),          -- Invoice number (6-digit, or starts with 'C' for cancellation)
    StockCode VARCHAR(20),          -- Product code (5-digit unique identifier)
    Description TEXT,               -- Product name
    Quantity INTEGER,               -- Quantity purchased (can be negative for returns)
    InvoiceDate TEXT,               -- Transaction date and time
    UnitPrice NUMERIC(10,2),        -- Price per unit in GBP (Sterling)
    CustomerID VARCHAR(20),         -- Customer identifier (can be NULL)
    Country VARCHAR(100)            -- Customer's country
);

-- Add comments to table (for documentation)
COMMENT ON TABLE retail.retail_raw IS 'Raw transaction data from UCI Online Retail dataset';
COMMENT ON COLUMN retail.retail_raw.InvoiceNo IS 'Invoice starting with C indicates cancellation';
COMMENT ON COLUMN retail.retail_raw.Quantity IS 'Negative values indicate returns';
COMMENT ON COLUMN retail.retail_raw.UnitPrice IS 'Price in British Pounds (GBP/Sterling)';

-- ============================================================================
-- VERIFICATION QUERY
-- ============================================================================
-- To verify it exists:

SELECT 
    table_schema,
    table_name,
    column_name,
    data_type
FROM information_schema.columns
WHERE table_schema = 'retail' 
  AND table_name = 'retail_raw'
ORDER BY ordinal_position;