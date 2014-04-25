-- =====================================================
-- Banking Digital Platform - Implementation Validation
-- =====================================================

USE BankingDB;
GO

PRINT '=====================================================';
PRINT 'Banking Digital Platform - Implementation Validation';
PRINT '=====================================================';
PRINT '';

-- =====================================================
-- 1. Database Schema Validation
-- =====================================================

PRINT '1. Validating Database Schema...';
PRINT '';

-- Check if all schemas exist
DECLARE @SchemaCount INT;
SELECT @SchemaCount = COUNT(*)
FROM sys.schemas 
WHERE name IN ('BANKING', 'DIGITAL', 'PAYMENTS', 'RISK', 'FRAUD', 'REGULATORY', 'ANALYTICS', 'STG', 'LOG');

PRINT 'Schemas found: ' + CAST(@SchemaCount AS VARCHAR(10)) + '/9';

-- Check if all core tables exist
DECLARE @TableCount INT;
SELECT @TableCount = COUNT(*)
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_SCHEMA IN ('BANKING', 'DIGITAL', 'PAYMENTS', 'RISK', 'FRAUD', 'REGULATORY', 'ANALYTICS')
  AND TABLE_TYPE = 'BASE TABLE';

PRINT 'Core tables found: ' + CAST(@TableCount AS VARCHAR(10));

-- List all tables by schema
SELECT 
    TABLE_SCHEMA as SchemaName,
    COUNT(*) as TableCount
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_SCHEMA IN ('BANKING', 'DIGITAL', 'PAYMENTS', 'RISK', 'FRAUD', 'REGULATORY', 'ANALYTICS', 'STG', 'LOG')
  AND TABLE_TYPE = 'BASE TABLE'
GROUP BY TABLE_SCHEMA
ORDER BY TABLE_SCHEMA;

PRINT '';

-- =====================================================
-- 2. Sample Data Validation
-- =====================================================

PRINT '2. Validating Sample Data...';
PRINT '';

-- Check customer data
DECLARE @CustomerCount INT;
SELECT @CustomerCount = COUNT(*) FROM BANKING.Customers;
PRINT 'Customers loaded: ' + CAST(@CustomerCount AS VARCHAR(10));

-- Check account data
DECLARE @AccountCount INT;
SELECT @AccountCount = COUNT(*) FROM BANKING.Accounts;
PRINT 'Accounts loaded: ' + CAST(@AccountCount AS VARCHAR(10));

-- Check transaction data
DECLARE @TransactionCount INT;
SELECT @TransactionCount = COUNT(*) FROM BANKING.Transactions;
PRINT 'Transactions loaded: ' + CAST(@TransactionCount AS VARCHAR(10));

-- Check fraud rules
DECLARE @FraudRuleCount INT;
SELECT @FraudRuleCount = COUNT(*) FROM FRAUD.Fraud_Rules WHERE IsActive = 1;
PRINT 'Active fraud rules: ' + CAST(@FraudRuleCount AS VARCHAR(10));

PRINT '';

-- =====================================================
-- 3. Stored Procedures Validation
-- =====================================================

PRINT '3. Validating Stored Procedures...';
PRINT '';

-- Check if all stored procedures exist
SELECT 
    ROUTINE_SCHEMA as SchemaName,
    ROUTINE_NAME as ProcedureName,
    CREATED as CreatedDate
FROM INFORMATION_SCHEMA.ROUTINES
WHERE ROUTINE_TYPE = 'PROCEDURE'
  AND ROUTINE_SCHEMA IN ('ANALYTICS', 'FRAUD', 'RISK', 'REGULATORY')
ORDER BY ROUTINE_SCHEMA, ROUTINE_NAME;

PRINT '';

-- =====================================================
-- 4. Fraud Detection Engine Test
-- =====================================================

PRINT '4. Testing Fraud Detection Engine...';
PRINT '';

-- Test fraud scoring procedure
IF EXISTS (SELECT 1 FROM BANKING.Transactions WHERE TransactionID = 1)
BEGIN
    DECLARE @FraudScore DECIMAL(5,2);
    DECLARE @RiskFactors NVARCHAR(MAX);
    DECLARE @RecommendedAction NVARCHAR(50);
    
    EXEC FRAUD.sp_CalculateFraudScore 
        @TransactionID = 1,
        @FraudScore = @FraudScore OUTPUT,
        @RiskFactors = @RiskFactors OUTPUT,
        @RecommendedAction = @RecommendedAction OUTPUT;
    
    PRINT 'Fraud Detection Test Results:';
    PRINT 'Transaction ID: 1';
    PRINT 'Fraud Score: ' + CAST(@FraudScore AS VARCHAR(10));
    PRINT 'Risk Factors: ' + ISNULL(@RiskFactors, 'None');
    PRINT 'Recommended Action: ' + @RecommendedAction;
END
ELSE
BEGIN
    PRINT 'No transactions found for fraud detection test';
END

PRINT '';

-- =====================================================
-- 5. Customer Analytics Test
-- =====================================================

PRINT '5. Testing Customer Analytics...';
PRINT '';

-- Test customer 360 view
IF EXISTS (SELECT 1 FROM BANKING.Customers WHERE CustomerID = 1)
BEGIN
    PRINT 'Customer 360 View Test - Customer ID: 1';
    
    -- Get customer summary
    SELECT 
        c.CustomerNumber,
        c.FullName,
        c.CustomerType,
        c.RiskRating,
        c.CreditScore,
        COUNT(DISTINCT a.AccountID) as AccountCount,
        SUM(a.CurrentBalance) as TotalBalance
    FROM BANKING.Customers c
    LEFT JOIN BANKING.Accounts a ON c.CustomerID = a.CustomerID AND a.IsActive = 1
    WHERE c.CustomerID = 1
    GROUP BY c.CustomerNumber, c.FullName, c.CustomerType, c.RiskRating, c.CreditScore;
END
ELSE
BEGIN
    PRINT 'No customers found for analytics test';
END

PRINT '';

-- =====================================================
-- 6. Risk Assessment Test
-- =====================================================

PRINT '6. Testing Risk Assessment...';
PRINT '';

-- Test risk assessment procedure
IF EXISTS (SELECT 1 FROM BANKING.Customers WHERE CustomerID = 1)
BEGIN
    PRINT 'Running risk assessment for Customer ID: 1...';
    
    EXEC RISK.sp_AssessCustomerRisk @CustomerID = 1;
    
    -- Show latest risk assessment
    SELECT TOP 1
        ra.AssessmentDate,
        ra.CreditRisk,
        ra.OperationalRisk,
        ra.MarketRisk,
        ra.LiquidityRisk,
        ra.OverallRiskScore,
        ra.RiskRating
    FROM RISK.Risk_Assessments ra
    WHERE ra.CustomerID = 1
    ORDER BY ra.AssessmentDate DESC;
END

PRINT '';

-- =====================================================
-- 7. Performance Metrics
-- =====================================================

PRINT '7. Performance Metrics...';
PRINT '';

-- Database size information
SELECT 
    DB_NAME() as DatabaseName,
    SUM(size * 8.0 / 1024) as SizeMB
FROM sys.database_files;

-- Table row counts
SELECT 
    s.name as SchemaName,
    t.name as TableName,
    p.rows as RowCount
FROM sys.tables t
INNER JOIN sys.schemas s ON t.schema_id = s.schema_id
INNER JOIN sys.partitions p ON t.object_id = p.object_id
WHERE p.index_id IN (0, 1)
  AND s.name IN ('BANKING', 'DIGITAL', 'PAYMENTS', 'RISK', 'FRAUD', 'REGULATORY', 'ANALYTICS')
ORDER BY s.name, t.name;

PRINT '';

-- =====================================================
-- 8. Data Quality Checks
-- =====================================================

PRINT '8. Data Quality Validation...';
PRINT '';

-- Check for data quality issues
PRINT 'Data Quality Issues:';

-- Missing customer information
SELECT 'Missing Customer Email' as Issue, COUNT(*) as Count
FROM BANKING.Customers 
WHERE Email IS NULL OR Email = '';

-- Invalid transaction amounts
SELECT 'Zero Amount Transactions' as Issue, COUNT(*) as Count
FROM BANKING.Transactions 
WHERE Amount = 0;

-- Orphaned accounts
SELECT 'Orphaned Accounts' as Issue, COUNT(*) as Count
FROM BANKING.Accounts a
LEFT JOIN BANKING.Customers c ON a.CustomerID = c.CustomerID
WHERE c.CustomerID IS NULL;

-- Transactions without fraud scores
SELECT 'Transactions Missing Fraud Scores' as Issue, COUNT(*) as Count
FROM BANKING.Transactions 
WHERE FraudScore IS NULL;

PRINT '';

-- =====================================================
-- 9. Security and Compliance Checks
-- =====================================================

PRINT '9. Security and Compliance Validation...';
PRINT '';

-- Check for high-risk customers
SELECT 'High Risk Customers' as Metric, COUNT(*) as Count
FROM BANKING.Customers 
WHERE RiskRating = 'High';

-- Check for recent fraud alerts
SELECT 'Recent Fraud Alerts (Last 7 days)' as Metric, COUNT(*) as Count
FROM FRAUD.Fraud_Alerts 
WHERE AlertTimestamp >= DATEADD(DAY, -7, GETDATE());

-- Check AML monitoring coverage
SELECT 'Customers Under AML Monitoring' as Metric, COUNT(DISTINCT CustomerID) as Count
FROM REGULATORY.AML_Monitoring 
WHERE MonitoringDate >= DATEADD(DAY, -30, GETDATE());

PRINT '';

-- =====================================================
-- 10. Integration Readiness Check
-- =====================================================

PRINT '10. Integration Readiness Check...';
PRINT '';

-- Check if all required objects exist for SSIS integration
DECLARE @ReadinessScore INT = 0;

-- Check schemas
IF (SELECT COUNT(*) FROM sys.schemas WHERE name IN ('BANKING', 'DIGITAL', 'PAYMENTS', 'RISK', 'FRAUD', 'REGULATORY', 'ANALYTICS', 'STG', 'LOG')) = 9
    SET @ReadinessScore = @ReadinessScore + 20;

-- Check core tables
IF (SELECT COUNT(*) FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_SCHEMA = 'BANKING' AND TABLE_TYPE = 'BASE TABLE') >= 3
    SET @ReadinessScore = @ReadinessScore + 20;

-- Check stored procedures
IF (SELECT COUNT(*) FROM INFORMATION_SCHEMA.ROUTINES WHERE ROUTINE_TYPE = 'PROCEDURE' AND ROUTINE_SCHEMA IN ('ANALYTICS', 'FRAUD', 'RISK', 'REGULATORY')) >= 5
    SET @ReadinessScore = @ReadinessScore + 20;

-- Check sample data
IF (SELECT COUNT(*) FROM BANKING.Customers) >= 5
    SET @ReadinessScore = @ReadinessScore + 20;

-- Check fraud rules
IF (SELECT COUNT(*) FROM FRAUD.Fraud_Rules WHERE IsActive = 1) >= 5
    SET @ReadinessScore = @ReadinessScore + 20;

PRINT 'Integration Readiness Score: ' + CAST(@ReadinessScore AS VARCHAR(10)) + '/100';

IF @ReadinessScore >= 80
    PRINT 'Status: READY FOR PRODUCTION';
ELSE IF @ReadinessScore >= 60
    PRINT 'Status: READY FOR TESTING';
ELSE
    PRINT 'Status: REQUIRES ADDITIONAL SETUP';

PRINT '';
PRINT '=====================================================';
PRINT 'Banking Digital Platform Validation Complete';
PRINT '=====================================================';

-- Final summary
SELECT 
    'Banking Digital Platform' as Component,
    CASE 
        WHEN @ReadinessScore >= 80 THEN 'Production Ready'
        WHEN @ReadinessScore >= 60 THEN 'Test Ready'
        ELSE 'Setup Required'
    END as Status,
    @ReadinessScore as ReadinessScore,
    GETDATE() as ValidationDate;