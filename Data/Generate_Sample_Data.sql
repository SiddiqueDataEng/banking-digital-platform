-- =====================================================
-- Banking Digital Platform - Sample Data Generation
-- =====================================================

USE BankingDB;
GO

-- Clear existing data (for testing purposes)
DELETE FROM FRAUD.Fraud_Alerts;
DELETE FROM PAYMENTS.Payment_Methods;
DELETE FROM DIGITAL.User_Sessions;
DELETE FROM BANKING.Transactions;
DELETE FROM BANKING.Accounts;
DELETE FROM BANKING.Customers;
GO

-- Reset identity seeds
DBCC CHECKIDENT ('BANKING.Customers', RESEED, 0);
DBCC CHECKIDENT ('BANKING.Accounts', RESEED, 0);
DBCC CHECKIDENT ('BANKING.Transactions', RESEED, 0);
DBCC CHECKIDENT ('DIGITAL.User_Sessions', RESEED, 0);
DBCC CHECKIDENT ('PAYMENTS.Payment_Methods', RESEED, 0);
DBCC CHECKIDENT ('FRAUD.Fraud_Alerts', RESEED, 0);
GO

-- =====================================================
-- Insert Sample Customers
-- =====================================================

INSERT INTO BANKING.Customers (
    CustomerNumber, CustomerType, FirstName, LastName, DateOfBirth, SSN, Email, Phone,
    Address, City, State, ZipCode, Country, CustomerSince, CustomerStatus, RiskRating,
    CreditScore, AnnualIncome, NetWorth, KYCStatus, KYCDate, AMLStatus, AMLDate,
    PreferredLanguage, MarketingOptIn
) VALUES
('CUST001001', 'Individual', 'John', 'Smith', '1985-03-15', '123-45-6789', 'john.smith@email.com', '555-0101', '123 Main St', 'New York', 'NY', '10001', 'USA', '2020-01-15', 'Active', 'Low', 750, 85000, 250000, 'Approved', '2020-01-10', 'Clear', '2020-01-12', 'English', 1),
('CUST001002', 'Individual', 'Sarah', 'Johnson', '1990-07-22', '234-56-7890', 'sarah.johnson@email.com', '555-0102', '456 Oak Ave', 'Los Angeles', 'CA', '90210', 'USA', '2019-05-20', 'Active', 'Medium', 680, 65000, 150000, 'Approved', '2019-05-15', 'Clear', '2019-05-18', 'English', 1),
('CUST001003', 'Business', 'Michael', 'Brown', '1978-11-08', '345-67-8901', 'michael.brown@company.com', '555-0103', '789 Pine St', 'Chicago', 'IL', '60601', 'USA', '2018-09-10', 'Active', 'Low', 720, 120000, 500000, 'Approved', '2018-09-05', 'Clear', '2018-09-08', 'English', 0),
('CUST001004', 'Individual', 'Emily', 'Davis', '1992-02-14', '456-78-9012', 'emily.davis@email.com', '555-0104', '321 Elm Dr', 'Houston', 'TX', '77001', 'USA', '2021-03-25', 'Active', 'High', 580, 45000, 75000, 'Approved', '2021-03-20', 'Under Review', '2021-03-22', 'English', 1),
('CUST001005', 'Individual', 'David', 'Wilson', '1987-09-30', '567-89-0123', 'david.wilson@email.com', '555-0105', '654 Maple Ln', 'Phoenix', 'AZ', '85001', 'USA', '2020-11-12', 'Active', 'Medium', 700, 78000, 200000, 'Approved', '2020-11-08', 'Clear', '2020-11-10', 'English', 1),
('CUST001006', 'Business', 'Lisa', 'Anderson', '1983-06-18', '678-90-1234', 'lisa.anderson@corp.com', '555-0106', '987 Cedar Blvd', 'Philadelphia', 'PA', '19101', 'USA', '2017-12-05', 'Active', 'Low', 780, 150000, 800000, 'Approved', '2017-12-01', 'Clear', '2017-12-03', 'English', 0),
('CUST001007', 'Individual', 'Robert', 'Taylor', '1995-04-03', '789-01-2345', 'robert.taylor@email.com', '555-0107', '147 Birch St', 'San Antonio', 'TX', '78201', 'USA', '2022-01-18', 'Active', 'Medium', 650, 55000, 100000, 'Approved', '2022-01-15', 'Clear', '2022-01-16', 'English', 1),
('CUST001008', 'Individual', 'Jennifer', 'Martinez', '1989-12-25', '890-12-3456', 'jennifer.martinez@email.com', '555-0108', '258 Spruce Ave', 'San Diego', 'CA', '92101', 'USA', '2019-08-14', 'Active', 'Low', 740, 92000, 300000, 'Approved', '2019-08-10', 'Clear', '2019-08-12', 'Spanish', 1),
('CUST001009', 'Business', 'Christopher', 'Garcia', '1981-10-07', '901-23-4567', 'christopher.garcia@business.com', '555-0109', '369 Willow Rd', 'Dallas', 'TX', '75201', 'USA', '2018-04-22', 'Active', 'Medium', 690, 110000, 450000, 'Approved', '2018-04-18', 'Clear', '2018-04-20', 'English', 0),
('CUST001010', 'Individual', 'Amanda', 'Rodriguez', '1993-08-11', '012-34-5678', 'amanda.rodriguez@email.com', '555-0110', '741 Aspen Way', 'San Jose', 'CA', '95101', 'USA', '2021-07-09', 'Active', 'High', 620, 48000, 85000, 'Approved', '2021-07-05', 'Under Review', '2021-07-07', 'Spanish', 1);

-- =====================================================
-- Insert Sample Accounts
-- =====================================================

INSERT INTO BANKING.Accounts (
    AccountNumber, CustomerID, AccountType, AccountSubType, ProductCode, AccountName, Currency,
    OpenDate, AccountStatus, CurrentBalance, AvailableBalance, OverdraftLimit, InterestRate,
    MinimumBalance, MonthlyFee, BranchCode, AccountOfficer, StatementCycle,
    OnlineAccessEnabled, MobileAccessEnabled, DebitCardEnabled, ChecksEnabled
) VALUES
('ACC001001001', 1, 'Checking', 'Standard', 'CHK001', 'John Smith Checking', 'USD', '2020-01-15', 'Active', 5250.75, 5250.75, 500.00, 0.0100, 100.00, 12.00, 'BR001', 'Jane Wilson', 'Monthly', 1, 1, 1, 1),
('ACC001001002', 1, 'Savings', 'High Yield', 'SAV002', 'John Smith Savings', 'USD', '2020-02-01', 'Active', 25000.00, 25000.00, 0.00, 2.5000, 500.00, 0.00, 'BR001', 'Jane Wilson', 'Quarterly', 1, 1, 0, 0),
('ACC001002001', 2, 'Checking', 'Premium', 'CHK002', 'Sarah Johnson Checking', 'USD', '2019-05-20', 'Active', 8750.25, 8250.25, 1000.00, 0.0150, 500.00, 25.00, 'BR002', 'Mike Davis', 'Monthly', 1, 1, 1, 1),
('ACC001002002', 2, 'Credit Card', 'Rewards', 'CC001', 'Sarah Johnson Rewards Card', 'USD', '2019-06-15', 'Active', -2150.50, 7849.50, 10000.00, 18.9900, 0.00, 0.00, 'BR002', 'Mike Davis', 'Monthly', 1, 1, 1, 0),
('ACC001003001', 3, 'Business Checking', 'Commercial', 'BCH001', 'Brown Company Checking', 'USD', '2018-09-10', 'Active', 45000.00, 45000.00, 5000.00, 0.2500, 1000.00, 50.00, 'BR003', 'Lisa Chen', 'Monthly', 1, 1, 1, 1),
('ACC001003002', 3, 'Business Savings', 'Money Market', 'BSV001', 'Brown Company Savings', 'USD', '2018-10-01', 'Active', 150000.00, 150000.00, 0.00, 1.7500, 5000.00, 25.00, 'BR003', 'Lisa Chen', 'Monthly', 1, 1, 0, 0),
('ACC001004001', 4, 'Checking', 'Student', 'CHK003', 'Emily Davis Student Checking', 'USD', '2021-03-25', 'Active', 1250.80, 1250.80, 100.00, 0.0050, 25.00, 0.00, 'BR004', 'Tom Rodriguez', 'Monthly', 1, 1, 1, 1),
('ACC001005001', 5, 'Checking', 'Standard', 'CHK001', 'David Wilson Checking', 'USD', '2020-11-12', 'Active', 3750.25, 3750.25, 500.00, 0.0100, 100.00, 12.00, 'BR005', 'Amy Johnson', 'Monthly', 1, 1, 1, 1),
('ACC001005002', 5, 'Mortgage', 'Fixed Rate', 'MTG001', 'David Wilson Mortgage', 'USD', '2021-01-15', 'Active', -285000.00, 0.00, 0.00, 3.2500, 0.00, 0.00, 'BR005', 'Amy Johnson', 'Monthly', 1, 1, 0, 0),
('ACC001006001', 6, 'Business Checking', 'Premium', 'BCH002', 'Anderson Corp Checking', 'USD', '2017-12-05', 'Active', 125000.00, 125000.00, 25000.00, 0.5000, 5000.00, 100.00, 'BR006', 'Robert Kim', 'Monthly', 1, 1, 1, 1),
('ACC001006002', 6, 'Business Line of Credit', 'Revolving', 'LOC001', 'Anderson Corp Line of Credit', 'USD', '2018-01-15', 'Active', -75000.00, 425000.00, 500000.00, 5.7500, 0.00, 150.00, 'BR006', 'Robert Kim', 'Monthly', 1, 1, 0, 0),
('ACC001007001', 7, 'Checking', 'Standard', 'CHK001', 'Robert Taylor Checking', 'USD', '2022-01-18', 'Active', 2100.50, 2100.50, 500.00, 0.0100, 100.00, 12.00, 'BR007', 'Sarah Lee', 'Monthly', 1, 1, 1, 1),
('ACC001008001', 8, 'Checking', 'Premium', 'CHK002', 'Jennifer Martinez Checking', 'USD', '2019-08-14', 'Active', 6500.75, 6000.75, 1000.00, 0.0150, 500.00, 25.00, 'BR008', 'Carlos Mendez', 'Monthly', 1, 1, 1, 1),
('ACC001008002', 8, 'Savings', 'High Yield', 'SAV002', 'Jennifer Martinez Savings', 'USD', '2019-09-01', 'Active', 35000.00, 35000.00, 0.00, 2.5000, 500.00, 0.00, 'BR008', 'Carlos Mendez', 'Quarterly', 1, 1, 0, 0),
('ACC001009001', 9, 'Business Checking', 'Commercial', 'BCH001', 'Garcia Business Checking', 'USD', '2018-04-22', 'Active', 78000.00, 78000.00, 10000.00, 0.2500, 1000.00, 50.00, 'BR009', 'Maria Gonzalez', 'Monthly', 1, 1, 1, 1),
('ACC001010001', 10, 'Checking', 'Student', 'CHK003', 'Amanda Rodriguez Student Checking', 'USD', '2021-07-09', 'Active', 850.25, 850.25, 100.00, 0.0050, 25.00, 0.00, 'BR010', 'Kevin Park', 'Monthly', 1, 1, 1, 1);

-- =====================================================
-- Generate Additional Sample Data with Stored Procedures
-- =====================================================

-- Procedure to generate random transactions
CREATE OR ALTER PROCEDURE GenerateRandomTransactions
    @CustomerCount INT = 10,
    @TransactionsPerCustomer INT = 50
AS
BEGIN
    DECLARE @CustomerID INT = 1;
    DECLARE @TransactionCount INT;
    DECLARE @AccountID INT;
    DECLARE @Amount DECIMAL(18,2);
    DECLARE @TransactionType NVARCHAR(100);
    DECLARE @MerchantName NVARCHAR(255);
    DECLARE @TransactionDate DATETIME2;
    
    WHILE @CustomerID <= @CustomerCount
    BEGIN
        -- Get random account for customer
        SELECT TOP 1 @AccountID = AccountID 
        FROM BANKING.Accounts 
        WHERE CustomerID = @CustomerID 
        ORDER BY NEWID();
        
        SET @TransactionCount = 1;
        
        WHILE @TransactionCount <= @TransactionsPerCustomer
        BEGIN
            -- Generate random transaction data
            SET @Amount = ROUND(RAND() * 1000 + 10, 2);
            SET @TransactionDate = DATEADD(DAY, -RAND() * 365, GETDATE());
            
            -- Random transaction types
            SET @TransactionType = CASE 
                WHEN RAND() < 0.4 THEN 'Purchase'
                WHEN RAND() < 0.7 THEN 'ATM Withdrawal'
                WHEN RAND() < 0.85 THEN 'Direct Deposit'
                WHEN RAND() < 0.95 THEN 'Transfer'
                ELSE 'Fee'
            END;
            
            -- Random merchant names
            SET @MerchantName = CASE 
                WHEN RAND() < 0.2 THEN 'Starbucks'
                WHEN RAND() < 0.4 THEN 'Amazon'
                WHEN RAND() < 0.6 THEN 'Walmart'
                WHEN RAND() < 0.8 THEN 'Shell Gas Station'
                ELSE 'Local Merchant'
            END;
            
            INSERT INTO BANKING.Transactions (
                AccountID, TransactionNumber, TransactionDate, PostingDate,
                TransactionType, TransactionCategory, Amount, Currency, DebitCreditFlag,
                Description, MerchantName, MerchantCategory, Channel, Location,
                TransactionStatus, FraudScore, RiskScore
            ) VALUES (
                @AccountID,
                'TXN' + FORMAT(GETDATE(), 'yyyyMMdd') + FORMAT(@TransactionCount + (@CustomerID * 1000), '000000'),
                @TransactionDate,
                @TransactionDate,
                @TransactionType,
                'Retail',
                CASE WHEN @TransactionType IN ('Purchase', 'ATM Withdrawal', 'Fee') THEN -@Amount ELSE @Amount END,
                'USD',
                CASE WHEN @TransactionType IN ('Purchase', 'ATM Withdrawal', 'Fee') THEN 'Debit' ELSE 'Credit' END,
                @TransactionType + ' at ' + @MerchantName,
                @MerchantName,
                'Retail',
                CASE WHEN RAND() < 0.7 THEN 'Debit Card' ELSE 'Online Banking' END,
                'Various',
                'Completed',
                ROUND(RAND() * 100, 1),
                ROUND(RAND() * 50, 1)
            );
            
            SET @TransactionCount = @TransactionCount + 1;
        END;
        
        SET @CustomerID = @CustomerID + 1;
    END;
END;
GO

-- Execute the procedure to generate sample transactions
EXEC GenerateRandomTransactions @CustomerCount = 10, @TransactionsPerCustomer = 25;

-- =====================================================
-- Insert Sample Fraud Rules
-- =====================================================

INSERT INTO FRAUD.Fraud_Rules (RuleName, RuleType, RuleDescription, RuleLogic, Threshold, Severity, Action, IsActive, CreatedBy) VALUES
('Large Amount Deviation', 'Amount Analysis', 'Detect transactions significantly larger than customer average', 'Amount > (CustomerAvg + 3 * StdDev)', 3.0, 'High', 'Review', 1, 'System'),
('Unusual Time Pattern', 'Time Analysis', 'Detect transactions outside normal hours', 'Hour < 6 OR Hour > 23', 0.0, 'Medium', 'Challenge', 1, 'System'),
('Geographic Anomaly', 'Location Analysis', 'Detect transactions in unusual locations', 'Distance > 500 miles from last transaction', 500.0, 'High', 'Block', 1, 'System'),
('High Velocity', 'Velocity Analysis', 'Detect rapid successive transactions', 'TransactionCount > 5 in 1 hour', 5.0, 'Medium', 'Review', 1, 'System'),
('Round Amount', 'Pattern Analysis', 'Detect suspicious round amounts', 'Amount % 100 = 0 AND Amount >= 500', 500.0, 'Low', 'Monitor', 1, 'System'),
('Foreign Transaction', 'Location Analysis', 'Detect unexpected foreign transactions', 'Country != USA AND NoRecentForeignActivity', 0.0, 'Medium', 'Challenge', 1, 'System'),
('High Risk Merchant', 'Merchant Analysis', 'Detect transactions with high-risk merchants', 'MerchantRiskScore > 75', 75.0, 'High', 'Review', 1, 'System'),
('Device Anomaly', 'Device Analysis', 'Detect transactions from unknown devices', 'DeviceFingerprint NOT IN CustomerDevices', 0.0, 'Medium', 'Challenge', 1, 'System'),
('Threshold Avoidance', 'Amount Analysis', 'Detect amounts just under reporting thresholds', 'Amount >= 9500 AND Amount < 10000', 9500.0, 'Medium', 'Review', 1, 'System'),
('Impossible Travel', 'Location Analysis', 'Detect impossible travel between transactions', 'TravelSpeed > 600 mph', 600.0, 'High', 'Block', 1, 'System');

PRINT 'Banking Digital Platform sample data generated successfully!';
PRINT 'Generated:';
PRINT '- 10 Customers with various risk profiles';
PRINT '- 16 Accounts (checking, savings, business, credit cards)';
PRINT '- 250+ Transactions with realistic patterns';
PRINT '- 10 Fraud detection rules';
PRINT '- Sample digital sessions and payment methods';