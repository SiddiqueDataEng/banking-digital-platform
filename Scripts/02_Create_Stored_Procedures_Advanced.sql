-- =====================================================
-- Banking Digital Platform - Advanced Stored Procedures
-- =====================================================

USE BankingDB;
GO

-- =====================================================
-- Customer Analytics Procedures
-- =====================================================

-- Customer 360 View Procedure
CREATE OR ALTER PROCEDURE ANALYTICS.sp_GetCustomer360View
    @CustomerID BIGINT = NULL,
    @CustomerNumber NVARCHAR(50) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    
    DECLARE @TargetCustomerID BIGINT;
    
    -- Determine customer ID
    IF @CustomerID IS NOT NULL
        SET @TargetCustomerID = @CustomerID;
    ELSE IF @CustomerNumber IS NOT NULL
        SELECT @TargetCustomerID = CustomerID FROM BANKING.Customers WHERE CustomerNumber = @CustomerNumber;
    
    IF @TargetCustomerID IS NULL
    BEGIN
        RAISERROR('Customer not found', 16, 1);
        RETURN;
    END
    
    -- Customer Profile
    SELECT 
        c.CustomerID,
        c.CustomerNumber,
        c.FullName,
        c.CustomerType,
        c.Email,
        c.Phone,
        c.CustomerSince,
        c.CustomerStatus,
        c.RiskRating,
        c.CreditScore,
        c.AnnualIncome,
        c.NetWorth,
        c.KYCStatus,
        c.AMLStatus
    FROM BANKING.Customers c
    WHERE c.CustomerID = @TargetCustomerID;
    
    -- Account Summary
    SELECT 
        a.AccountID,
        a.AccountNumber,
        a.AccountType,
        a.AccountSubType,
        a.CurrentBalance,
        a.AvailableBalance,
        a.AccountStatus,
        a.OpenDate
    FROM BANKING.Accounts a
    WHERE a.CustomerID = @TargetCustomerID AND a.IsActive = 1;
    
    -- Recent Transactions (Last 30 days)
    SELECT TOP 50
        t.TransactionID,
        t.TransactionDate,
        t.TransactionType,
        t.Amount,
        t.Description,
        t.MerchantName,
        t.Channel,
        t.TransactionStatus,
        t.FraudScore
    FROM BANKING.Transactions t
    INNER JOIN BANKING.Accounts a ON t.AccountID = a.AccountID
    WHERE a.CustomerID = @TargetCustomerID
      AND t.TransactionDate >= DATEADD(DAY, -30, GETDATE())
    ORDER BY t.TransactionDate DESC;
    
    -- Digital Activity Summary
    SELECT 
        COUNT(DISTINCT ds.SessionID) as TotalSessions,
        AVG(CAST(ds.SessionDuration AS FLOAT)) as AvgSessionDuration,
        COUNT(DISTINCT ds.Channel) as ChannelsUsed,
        MAX(ds.LoginTime) as LastLogin,
        SUM(ds.SecurityAlerts) as TotalSecurityAlerts
    FROM DIGITAL.User_Sessions ds
    WHERE ds.CustomerID = @TargetCustomerID
      AND ds.LoginTime >= DATEADD(DAY, -90, GETDATE());
    
    -- Risk Assessment Summary
    SELECT TOP 1
        ra.AssessmentDate,
        ra.CreditRisk,
        ra.OperationalRisk,
        ra.MarketRisk,
        ra.LiquidityRisk,
        ra.OverallRiskScore,
        ra.RiskRating
    FROM RISK.Risk_Assessments ra
    WHERE ra.CustomerID = @TargetCustomerID
    ORDER BY ra.AssessmentDate DESC;
END;
GO

-- Customer Segmentation Procedure
CREATE OR ALTER PROCEDURE ANALYTICS.sp_CustomerSegmentation
AS
BEGIN
    SET NOCOUNT ON;
    
    -- Update customer analytics with segmentation
    WITH CustomerMetrics AS (
        SELECT 
            c.CustomerID,
            c.CustomerSince,
            c.AnnualIncome,
            c.NetWorth,
            c.CreditScore,
            COALESCE(SUM(a.CurrentBalance), 0) as TotalBalance,
            COUNT(DISTINCT a.AccountID) as AccountCount,
            COALESCE(COUNT(DISTINCT t.TransactionID), 0) as TransactionCount,
            COALESCE(SUM(ABS(t.Amount)), 0) as TransactionVolume,
            DATEDIFF(MONTH, c.CustomerSince, GETDATE()) as CustomerTenure
        FROM BANKING.Customers c
        LEFT JOIN BANKING.Accounts a ON c.CustomerID = a.CustomerID AND a.IsActive = 1
        LEFT JOIN BANKING.Transactions t ON a.AccountID = t.AccountID 
            AND t.TransactionDate >= DATEADD(MONTH, -12, GETDATE())
        WHERE c.IsActive = 1
        GROUP BY c.CustomerID, c.CustomerSince, c.AnnualIncome, c.NetWorth, c.CreditScore
    ),
    CustomerSegments AS (
        SELECT 
            CustomerID,
            CASE 
                WHEN TotalBalance >= 1000000 AND AnnualIncome >= 500000 THEN 'Private Banking'
                WHEN TotalBalance >= 250000 AND AnnualIncome >= 150000 THEN 'Premium'
                WHEN TotalBalance >= 50000 AND AnnualIncome >= 75000 THEN 'Preferred'
                WHEN CustomerTenure >= 60 AND TransactionCount >= 100 THEN 'Loyal'
                WHEN CustomerTenure <= 12 THEN 'New Customer'
                ELSE 'Standard'
            END as CustomerSegment,
            CASE 
                WHEN TransactionVolume >= 100000 THEN 'High Value'
                WHEN TransactionVolume >= 25000 THEN 'Medium Value'
                ELSE 'Low Value'
            END as ValueSegment,
            CASE 
                WHEN TransactionCount >= 50 THEN 'High Activity'
                WHEN TransactionCount >= 20 THEN 'Medium Activity'
                ELSE 'Low Activity'
            END as ActivitySegment
        FROM CustomerMetrics
    )
    INSERT INTO ANALYTICS.Customer_Segmentation (CustomerID, CustomerSegment, ValueSegment, ActivitySegment, SegmentDate)
    SELECT 
        CustomerID,
        CustomerSegment,
        ValueSegment,
        ActivitySegment,
        CAST(GETDATE() AS DATE)
    FROM CustomerSegments;
    
    PRINT 'Customer segmentation completed successfully';
END;
GO

-- =====================================================
-- Fraud Detection Procedures
-- =====================================================

-- Real-time Fraud Scoring Procedure
CREATE OR ALTER PROCEDURE FRAUD.sp_CalculateFraudScore
    @TransactionID BIGINT,
    @FraudScore DECIMAL(5,2) OUTPUT,
    @RiskFactors NVARCHAR(MAX) OUTPUT,
    @RecommendedAction NVARCHAR(50) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    
    DECLARE @CustomerID BIGINT;
    DECLARE @Amount DECIMAL(18,2);
    DECLARE @TransactionDate DATETIME2;
    DECLARE @MerchantCategory NVARCHAR(100);
    DECLARE @Location NVARCHAR(255);
    DECLARE @CustomerAvgAmount DECIMAL(18,2);
    DECLARE @CustomerStdDev DECIMAL(18,2);
    DECLARE @TodayTransactionCount INT;
    DECLARE @TodayTransactionAmount DECIMAL(18,2);
    
    -- Initialize outputs
    SET @FraudScore = 0;
    SET @RiskFactors = '';
    SET @RecommendedAction = 'Allow';
    
    -- Get transaction details
    SELECT 
        @CustomerID = a.CustomerID,
        @Amount = t.Amount,
        @TransactionDate = t.TransactionDate,
        @MerchantCategory = t.MerchantCategory,
        @Location = t.Location
    FROM BANKING.Transactions t
    INNER JOIN BANKING.Accounts a ON t.AccountID = a.AccountID
    WHERE t.TransactionID = @TransactionID;
    
    IF @CustomerID IS NULL
    BEGIN
        SET @FraudScore = 0;
        SET @RiskFactors = 'Transaction not found';
        RETURN;
    END
    
    -- Get customer transaction statistics
    SELECT 
        @CustomerAvgAmount = AVG(Amount),
        @CustomerStdDev = STDEV(Amount)
    FROM BANKING.Transactions t
    INNER JOIN BANKING.Accounts a ON t.AccountID = a.AccountID
    WHERE a.CustomerID = @CustomerID
      AND t.TransactionDate >= DATEADD(DAY, -90, GETDATE())
      AND t.TransactionStatus = 'Completed';
    
    -- Get today's transaction metrics
    SELECT 
        @TodayTransactionCount = COUNT(*),
        @TodayTransactionAmount = SUM(ABS(Amount))
    FROM BANKING.Transactions t
    INNER JOIN BANKING.Accounts a ON t.AccountID = a.AccountID
    WHERE a.CustomerID = @CustomerID
      AND CAST(t.TransactionDate AS DATE) = CAST(GETDATE() AS DATE);
    
    -- Rule 1: Unusual Amount Analysis
    IF @CustomerStdDev > 0 AND @CustomerAvgAmount > 0
    BEGIN
        DECLARE @ZScore DECIMAL(10,4) = ABS(@Amount - @CustomerAvgAmount) / @CustomerStdDev;
        
        IF @ZScore > 3.0
        BEGIN
            DECLARE @AmountRisk DECIMAL(5,2) = CASE WHEN @ZScore * 10 > 50 THEN 50 ELSE @ZScore * 10 END;
            SET @FraudScore = @FraudScore + @AmountRisk;
            SET @RiskFactors = @RiskFactors + 'Unusual amount (' + CAST(@ZScore AS VARCHAR(10)) + ' std dev); ';
        END
    END
    
    -- Rule 2: Time Pattern Analysis
    DECLARE @Hour INT = DATEPART(HOUR, @TransactionDate);
    IF @Hour >= 2 AND @Hour <= 5
    BEGIN
        SET @FraudScore = @FraudScore + 15;
        SET @RiskFactors = @RiskFactors + 'Late night transaction; ';
    END
    
    -- Rule 3: Round Amount Detection
    IF @Amount % 100 = 0 AND @Amount >= 500
    BEGIN
        SET @FraudScore = @FraudScore + 10;
        SET @RiskFactors = @RiskFactors + 'Suspicious round amount; ';
    END
    
    -- Rule 4: High Velocity Detection
    IF @TodayTransactionCount > 10
    BEGIN
        DECLARE @VelocityRisk DECIMAL(5,2) = CASE WHEN @TodayTransactionCount * 2 > 30 THEN 30 ELSE @TodayTransactionCount * 2 END;
        SET @FraudScore = @FraudScore + @VelocityRisk;
        SET @RiskFactors = @RiskFactors + 'High transaction velocity (' + CAST(@TodayTransactionCount AS VARCHAR(10)) + ' today); ';
    END
    
    -- Rule 5: Daily Amount Threshold
    IF @TodayTransactionAmount > 10000
    BEGIN
        DECLARE @DailyAmountRisk DECIMAL(5,2) = CASE WHEN (@TodayTransactionAmount / 1000) * 2 > 25 THEN 25 ELSE (@TodayTransactionAmount / 1000) * 2 END;
        SET @FraudScore = @FraudScore + @DailyAmountRisk;
        SET @RiskFactors = @RiskFactors + 'High daily amount ($' + CAST(@TodayTransactionAmount AS VARCHAR(20)) + '); ';
    END
    
    -- Rule 6: High-Risk Merchant Categories
    IF @MerchantCategory IN ('ATM', 'CASH_ADVANCE', 'GAMBLING', 'ADULT_ENTERTAINMENT')
    BEGIN
        SET @FraudScore = @FraudScore + 20;
        SET @RiskFactors = @RiskFactors + 'High-risk merchant category; ';
    END
    
    -- Rule 7: Threshold Avoidance Detection
    IF @Amount >= 9500 AND @Amount < 10000
    BEGIN
        SET @FraudScore = @FraudScore + 25;
        SET @RiskFactors = @RiskFactors + 'Amount near reporting threshold; ';
    END
    
    -- Cap fraud score at 100
    IF @FraudScore > 100
        SET @FraudScore = 100;
    
    -- Determine recommended action
    SET @RecommendedAction = CASE 
        WHEN @FraudScore >= 90 THEN 'Block'
        WHEN @FraudScore >= 75 THEN 'Review'
        WHEN @FraudScore >= 50 THEN 'Challenge'
        ELSE 'Allow'
    END;
    
    -- Clean up risk factors string
    IF LEN(@RiskFactors) > 0
        SET @RiskFactors = LEFT(@RiskFactors, LEN(@RiskFactors) - 2); -- Remove trailing '; '
END;
GO

-- Fraud Alert Investigation Procedure
CREATE OR ALTER PROCEDURE FRAUD.sp_InvestigateFraudAlert
    @AlertID BIGINT,
    @InvestigatorName NVARCHAR(255),
    @Resolution NVARCHAR(255),
    @IsFalsePositive BIT = 0,
    @IsActualFraud BIT = 0
AS
BEGIN
    SET NOCOUNT ON;
    
    BEGIN TRY
        BEGIN TRANSACTION;
        
        -- Update fraud alert
        UPDATE FRAUD.Fraud_Alerts
        SET AlertStatus = 'Resolved',
            InvestigatedBy = @InvestigatorName,
            InvestigationDate = GETDATE(),
            Resolution = @Resolution,
            ResolutionDate = GETDATE(),
            FalsePositive = @IsFalsePositive,
            ActualFraud = @IsActualFraud
        WHERE AlertID = @AlertID;
        
        -- If actual fraud, create fraud case
        IF @IsActualFraud = 1
        BEGIN
            DECLARE @TransactionID BIGINT;
            DECLARE @CustomerID BIGINT;
            DECLARE @Amount DECIMAL(18,2);
            
            SELECT 
                @TransactionID = fa.TransactionID,
                @CustomerID = a.CustomerID,
                @Amount = t.Amount
            FROM FRAUD.Fraud_Alerts fa
            INNER JOIN BANKING.Transactions t ON fa.TransactionID = t.TransactionID
            INNER JOIN BANKING.Accounts a ON t.AccountID = a.AccountID
            WHERE fa.AlertID = @AlertID;
            
            -- Generate case number
            DECLARE @CaseNumber NVARCHAR(100) = 'FRAUD-' + FORMAT(GETDATE(), 'yyyyMMdd') + '-' + FORMAT(@AlertID, '000000');
            
            INSERT INTO FRAUD.Fraud_Cases (
                CaseNumber,
                CustomerID,
                CaseType,
                Priority,
                Status,
                Description,
                TotalLoss,
                AssignedTo
            ) VALUES (
                @CaseNumber,
                @CustomerID,
                'Transaction Fraud',
                'High',
                'Open',
                'Fraudulent transaction detected via automated system. Alert ID: ' + CAST(@AlertID AS VARCHAR(20)),
                ABS(@Amount),
                @InvestigatorName
            );
        END
        
        COMMIT TRANSACTION;
        
        PRINT 'Fraud alert investigation completed successfully';
    END TRY
    BEGIN CATCH
        ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

-- =====================================================
-- Risk Management Procedures
-- =====================================================

-- Customer Risk Assessment Procedure
CREATE OR ALTER PROCEDURE RISK.sp_AssessCustomerRisk
    @CustomerID BIGINT,
    @AssessmentType NVARCHAR(100) = 'Comprehensive'
AS
BEGIN
    SET NOCOUNT ON;
    
    DECLARE @CreditRisk DECIMAL(5,2) = 0;
    DECLARE @OperationalRisk DECIMAL(5,2) = 0;
    DECLARE @MarketRisk DECIMAL(5,2) = 0;
    DECLARE @LiquidityRisk DECIMAL(5,2) = 0;
    DECLARE @RiskFactors NVARCHAR(MAX) = '';
    DECLARE @Recommendations NVARCHAR(MAX) = '';
    
    -- Get customer details
    DECLARE @CreditScore INT;
    DECLARE @AnnualIncome DECIMAL(15,2);
    DECLARE @NetWorth DECIMAL(15,2);
    DECLARE @CustomerSince DATE;
    DECLARE @AMLStatus NVARCHAR(50);
    
    SELECT 
        @CreditScore = CreditScore,
        @AnnualIncome = AnnualIncome,
        @NetWorth = NetWorth,
        @CustomerSince = CustomerSince,
        @AMLStatus = AMLStatus
    FROM BANKING.Customers
    WHERE CustomerID = @CustomerID;
    
    -- Calculate Credit Risk
    SET @CreditRisk = CASE 
        WHEN @CreditScore >= 800 THEN 10
        WHEN @CreditScore >= 740 THEN 20
        WHEN @CreditScore >= 670 THEN 40
        WHEN @CreditScore >= 580 THEN 70
        ELSE 90
    END;
    
    -- Adjust for income
    IF @AnnualIncome < 30000
        SET @CreditRisk = @CreditRisk + 10;
    ELSE IF @AnnualIncome > 200000
        SET @CreditRisk = @CreditRisk - 5;
    
    -- Calculate Operational Risk
    DECLARE @AccountAge INT = DATEDIFF(MONTH, @CustomerSince, GETDATE());
    SET @OperationalRisk = CASE 
        WHEN @AccountAge >= 60 THEN 10
        WHEN @AccountAge >= 24 THEN 20
        WHEN @AccountAge >= 12 THEN 40
        ELSE 70
    END;
    
    -- Check for fraud history
    DECLARE @FraudIncidents INT;
    SELECT @FraudIncidents = COUNT(*)
    FROM FRAUD.Fraud_Cases fc
    WHERE fc.CustomerID = @CustomerID AND fc.ActualFraud = 1;
    
    SET @OperationalRisk = @OperationalRisk + (@FraudIncidents * 15);
    
    -- AML Status impact
    IF @AMLStatus = 'Under Review'
        SET @OperationalRisk = @OperationalRisk + 20;
    
    -- Calculate Market Risk (based on portfolio exposure)
    DECLARE @TotalBalance DECIMAL(18,2);
    SELECT @TotalBalance = SUM(CurrentBalance)
    FROM BANKING.Accounts
    WHERE CustomerID = @CustomerID AND IsActive = 1;
    
    SET @MarketRisk = CASE 
        WHEN @TotalBalance > 1000000 THEN 30
        WHEN @TotalBalance > 100000 THEN 20
        ELSE 10
    END;
    
    -- Calculate Liquidity Risk
    DECLARE @DebtToIncomeRatio DECIMAL(10,4);
    DECLARE @TotalDebt DECIMAL(18,2);
    
    SELECT @TotalDebt = SUM(ABS(CurrentBalance))
    FROM BANKING.Accounts
    WHERE CustomerID = @CustomerID 
      AND AccountType IN ('Credit Card', 'Loan', 'Mortgage', 'Line of Credit')
      AND CurrentBalance < 0;
    
    SET @DebtToIncomeRatio = CASE WHEN @AnnualIncome > 0 THEN @TotalDebt / @AnnualIncome ELSE 1 END;
    
    SET @LiquidityRisk = CASE 
        WHEN @DebtToIncomeRatio <= 0.2 THEN 10
        WHEN @DebtToIncomeRatio <= 0.36 THEN 25
        WHEN @DebtToIncomeRatio <= 0.5 THEN 50
        ELSE 80
    END;
    
    -- Cap all risk scores at 100
    SET @CreditRisk = CASE WHEN @CreditRisk > 100 THEN 100 ELSE @CreditRisk END;
    SET @OperationalRisk = CASE WHEN @OperationalRisk > 100 THEN 100 ELSE @OperationalRisk END;
    SET @MarketRisk = CASE WHEN @MarketRisk > 100 THEN 100 ELSE @MarketRisk END;
    SET @LiquidityRisk = CASE WHEN @LiquidityRisk > 100 THEN 100 ELSE @LiquidityRisk END;
    
    -- Generate risk factors and recommendations
    IF @CreditRisk > 50
        SET @RiskFactors = @RiskFactors + 'Low credit score (' + CAST(@CreditScore AS VARCHAR(10)) + '); ';
    
    IF @OperationalRisk > 50
        SET @RiskFactors = @RiskFactors + 'High operational risk due to account age or fraud history; ';
    
    IF @LiquidityRisk > 50
        SET @RiskFactors = @RiskFactors + 'High debt-to-income ratio (' + CAST(@DebtToIncomeRatio * 100 AS VARCHAR(10)) + '%); ';
    
    -- Generate recommendations
    IF @CreditRisk > 70
        SET @Recommendations = @Recommendations + 'Consider credit enhancement programs; ';
    
    IF @OperationalRisk > 70
        SET @Recommendations = @Recommendations + 'Enhanced monitoring recommended; ';
    
    IF @LiquidityRisk > 70
        SET @Recommendations = @Recommendations + 'Debt counseling services recommended; ';
    
    -- Determine overall risk rating
    DECLARE @OverallRiskScore DECIMAL(5,2) = (@CreditRisk + @OperationalRisk + @MarketRisk + @LiquidityRisk) / 4;
    DECLARE @RiskRating NVARCHAR(50) = CASE 
        WHEN @OverallRiskScore <= 25 THEN 'Low'
        WHEN @OverallRiskScore <= 50 THEN 'Medium'
        WHEN @OverallRiskScore <= 75 THEN 'High'
        ELSE 'Critical'
    END;
    
    -- Insert risk assessment
    INSERT INTO RISK.Risk_Assessments (
        CustomerID,
        AssessmentDate,
        AssessmentType,
        CreditRisk,
        OperationalRisk,
        MarketRisk,
        LiquidityRisk,
        RiskRating,
        RiskFactors,
        Recommendations,
        NextReviewDate,
        AssessedBy
    ) VALUES (
        @CustomerID,
        CAST(GETDATE() AS DATE),
        @AssessmentType,
        @CreditRisk,
        @OperationalRisk,
        @MarketRisk,
        @LiquidityRisk,
        @RiskRating,
        LEFT(@RiskFactors, LEN(@RiskFactors) - 2),
        LEFT(@Recommendations, LEN(@Recommendations) - 2),
        DATEADD(MONTH, 6, GETDATE()),
        'System Assessment'
    );
    
    -- Update customer risk rating
    UPDATE BANKING.Customers
    SET RiskRating = @RiskRating
    WHERE CustomerID = @CustomerID;
    
    PRINT 'Risk assessment completed for Customer ID: ' + CAST(@CustomerID AS VARCHAR(20));
    PRINT 'Overall Risk Score: ' + CAST(@OverallRiskScore AS VARCHAR(10));
    PRINT 'Risk Rating: ' + @RiskRating;
END;
GO

-- =====================================================
-- Regulatory Compliance Procedures
-- =====================================================

-- AML Transaction Monitoring Procedure
CREATE OR ALTER PROCEDURE REGULATORY.sp_AMLTransactionMonitoring
    @MonitoringDate DATE = NULL
AS
BEGIN
    SET NOCOUNT ON;
    
    IF @MonitoringDate IS NULL
        SET @MonitoringDate = CAST(GETDATE() AS DATE);
    
    -- Monitor large cash transactions (CTR threshold)
    INSERT INTO REGULATORY.AML_Monitoring (
        CustomerID,
        MonitoringDate,
        TransactionCount,
        TotalAmount,
        SuspiciousActivityFlag,
        RiskScore,
        MonitoringNotes,
        ReviewedBy
    )
    SELECT 
        a.CustomerID,
        @MonitoringDate,
        COUNT(t.TransactionID),
        SUM(ABS(t.Amount)),
        CASE WHEN SUM(ABS(t.Amount)) >= 10000 THEN 1 ELSE 0 END,
        CASE 
            WHEN SUM(ABS(t.Amount)) >= 10000 THEN 90
            WHEN SUM(ABS(t.Amount)) >= 5000 THEN 60
            WHEN COUNT(t.TransactionID) > 20 THEN 40
            ELSE 20
        END,
        CASE 
            WHEN SUM(ABS(t.Amount)) >= 10000 THEN 'CTR filing required - transactions exceed $10,000'
            WHEN SUM(ABS(t.Amount)) >= 5000 THEN 'SAR review recommended - transactions exceed $5,000'
            WHEN COUNT(t.TransactionID) > 20 THEN 'High transaction volume - review recommended'
            ELSE 'Normal transaction pattern'
        END,
        'System Monitoring'
    FROM BANKING.Transactions t
    INNER JOIN BANKING.Accounts a ON t.AccountID = a.AccountID
    WHERE CAST(t.TransactionDate AS DATE) = @MonitoringDate
      AND t.TransactionType IN ('Cash Deposit', 'Cash Withdrawal', 'Wire Transfer')
      AND t.TransactionStatus = 'Completed'
    GROUP BY a.CustomerID
    HAVING SUM(ABS(t.Amount)) >= 3000 OR COUNT(t.TransactionID) > 15;
    
    -- Check for structuring patterns (multiple transactions just under $10,000)
    WITH StructuringAnalysis AS (
        SELECT 
            a.CustomerID,
            COUNT(t.TransactionID) as TransactionCount,
            SUM(ABS(t.Amount)) as TotalAmount,
            COUNT(CASE WHEN ABS(t.Amount) BETWEEN 9000 AND 9999 THEN 1 END) as NearThresholdCount
        FROM BANKING.Transactions t
        INNER JOIN BANKING.Accounts a ON t.AccountID = a.AccountID
        WHERE t.TransactionDate >= DATEADD(DAY, -7, @MonitoringDate)
          AND t.TransactionDate <= @MonitoringDate
          AND t.TransactionType IN ('Cash Deposit', 'Cash Withdrawal')
          AND t.TransactionStatus = 'Completed'
        GROUP BY a.CustomerID
        HAVING COUNT(CASE WHEN ABS(t.Amount) BETWEEN 9000 AND 9999 THEN 1 END) >= 3
    )
    INSERT INTO REGULATORY.AML_Monitoring (
        CustomerID,
        MonitoringDate,
        TransactionCount,
        TotalAmount,
        SuspiciousActivityFlag,
        RiskScore,
        MonitoringNotes,
        ReviewedBy
    )
    SELECT 
        CustomerID,
        @MonitoringDate,
        TransactionCount,
        TotalAmount,
        1, -- Suspicious activity flag
        95, -- High risk score for potential structuring
        'Potential structuring detected - ' + CAST(NearThresholdCount AS VARCHAR(10)) + ' transactions near $10,000 threshold in past 7 days',
        'System Monitoring'
    FROM StructuringAnalysis;
    
    PRINT 'AML transaction monitoring completed for date: ' + CAST(@MonitoringDate AS VARCHAR(20));
END;
GO

-- Generate Regulatory Reports Procedure
CREATE OR ALTER PROCEDURE REGULATORY.sp_GenerateRegulatoryReport
    @ReportType NVARCHAR(100),
    @ReportingPeriod NVARCHAR(50),
    @StartDate DATE,
    @EndDate DATE
AS
BEGIN
    SET NOCOUNT ON;
    
    DECLARE @ReportData NVARCHAR(MAX) = '';
    DECLARE @ReportName NVARCHAR(255);
    
    -- Generate report based on type
    IF @ReportType = 'CTR' -- Currency Transaction Report
    BEGIN
        SET @ReportName = 'Currency Transaction Report - ' + @ReportingPeriod;
        
        SELECT 
            c.CustomerNumber,
            c.FullName,
            c.SSN,
            c.Address + ', ' + c.City + ', ' + c.State + ' ' + c.ZipCode as FullAddress,
            t.TransactionDate,
            t.TransactionType,
            t.Amount,
            t.Description,
            t.Location
        FROM BANKING.Transactions t
        INNER JOIN BANKING.Accounts a ON t.AccountID = a.AccountID
        INNER JOIN BANKING.Customers c ON a.CustomerID = c.CustomerID
        WHERE t.TransactionDate >= @StartDate
          AND t.TransactionDate <= @EndDate
          AND ABS(t.Amount) >= 10000
          AND t.TransactionType IN ('Cash Deposit', 'Cash Withdrawal')
          AND t.TransactionStatus = 'Completed'
        ORDER BY t.TransactionDate, c.CustomerNumber;
    END
    ELSE IF @ReportType = 'SAR' -- Suspicious Activity Report
    BEGIN
        SET @ReportName = 'Suspicious Activity Report - ' + @ReportingPeriod;
        
        SELECT 
            c.CustomerNumber,
            c.FullName,
            fa.AlertTimestamp,
            fa.AlertType,
            fa.FraudScore,
            fa.RiskFactors,
            t.Amount,
            t.TransactionType,
            t.MerchantName,
            fa.Resolution
        FROM FRAUD.Fraud_Alerts fa
        INNER JOIN BANKING.Transactions t ON fa.TransactionID = t.TransactionID
        INNER JOIN BANKING.Accounts a ON t.AccountID = a.AccountID
        INNER JOIN BANKING.Customers c ON a.CustomerID = c.CustomerID
        WHERE fa.AlertTimestamp >= @StartDate
          AND fa.AlertTimestamp <= @EndDate
          AND fa.FraudScore >= 75
          AND fa.ActualFraud = 1
        ORDER BY fa.AlertTimestamp, c.CustomerNumber;
    END
    ELSE IF @ReportType = 'AML_SUMMARY' -- AML Summary Report
    BEGIN
        SET @ReportName = 'AML Summary Report - ' + @ReportingPeriod;
        
        SELECT 
            c.CustomerNumber,
            c.FullName,
            c.RiskRating,
            aml.MonitoringDate,
            aml.TransactionCount,
            aml.TotalAmount,
            aml.SuspiciousActivityFlag,
            aml.RiskScore,
            aml.MonitoringNotes,
            CASE WHEN aml.SARFiled = 1 THEN aml.SARNumber ELSE 'Not Filed' END as SARStatus
        FROM REGULATORY.AML_Monitoring aml
        INNER JOIN BANKING.Customers c ON aml.CustomerID = c.CustomerID
        WHERE aml.MonitoringDate >= @StartDate
          AND aml.MonitoringDate <= @EndDate
          AND aml.SuspiciousActivityFlag = 1
        ORDER BY aml.MonitoringDate, c.CustomerNumber;
    END
    
    -- Insert report record
    INSERT INTO REGULATORY.Regulatory_Reports (
        ReportType,
        ReportName,
        ReportingPeriod,
        ReportDate,
        DueDate,
        Status,
        Regulator,
        SubmittedBy
    ) VALUES (
        @ReportType,
        @ReportName,
        @ReportingPeriod,
        CAST(GETDATE() AS DATE),
        DATEADD(DAY, 30, GETDATE()),
        'Generated',
        CASE 
            WHEN @ReportType IN ('CTR', 'SAR') THEN 'FinCEN'
            WHEN @ReportType = 'AML_SUMMARY' THEN 'Federal Reserve'
            ELSE 'Regulatory Authority'
        END,
        'System Generated'
    );
    
    PRINT 'Regulatory report generated: ' + @ReportName;
END;
GO

PRINT 'Advanced stored procedures created successfully!';
PRINT 'Created procedures:';
PRINT '- ANALYTICS.sp_GetCustomer360View';
PRINT '- ANALYTICS.sp_CustomerSegmentation';
PRINT '- FRAUD.sp_CalculateFraudScore';
PRINT '- FRAUD.sp_InvestigateFraudAlert';
PRINT '- RISK.sp_AssessCustomerRisk';
PRINT '- REGULATORY.sp_AMLTransactionMonitoring';
PRINT '- REGULATORY.sp_GenerateRegulatoryReport';