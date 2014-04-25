-- =====================================================
-- Banking Digital Platform - Database Creation Script
-- =====================================================

USE master;
GO

-- Create BankingDB Database
IF NOT EXISTS (SELECT name FROM sys.databases WHERE name = 'BankingDB')
BEGIN
    CREATE DATABASE BankingDB
    ON (
        NAME = 'BankingDB_Data',
        FILENAME = 'C:\Data\BankingDB_Data.mdf',
        SIZE = 10GB,
        MAXSIZE = 500GB,
        FILEGROWTH = 2GB
    )
    LOG ON (
        NAME = 'BankingDB_Log',
        FILENAME = 'C:\Data\BankingDB_Log.ldf',
        SIZE = 2GB,
        MAXSIZE = 50GB,
        FILEGROWTH = 500MB
    );
END
GO

USE BankingDB;
GO

-- Create Schemas
CREATE SCHEMA BANKING;     -- Core banking schema
CREATE SCHEMA DIGITAL;     -- Digital channels schema
CREATE SCHEMA PAYMENTS;    -- Payment processing schema
CREATE SCHEMA RISK;        -- Risk management schema
CREATE SCHEMA FRAUD;       -- Fraud detection schema
CREATE SCHEMA REGULATORY;  -- Regulatory compliance schema
CREATE SCHEMA ANALYTICS;   -- Analytics and insights schema
CREATE SCHEMA STG;         -- Staging schema
CREATE SCHEMA LOG;         -- Logging schema
GO

-- =====================================================
-- Core Banking Tables
-- =====================================================

-- Bank Customers
CREATE TABLE BANKING.Customers (
    CustomerID BIGINT IDENTITY(1,1) PRIMARY KEY,
    CustomerNumber NVARCHAR(50) NOT NULL UNIQUE,
    CustomerType NVARCHAR(50),
    FirstName NVARCHAR(100),
    LastName NVARCHAR(100),
    FullName AS (FirstName + ' ' + LastName),
    DateOfBirth DATE,
    SSN NVARCHAR(20),
    Email NVARCHAR(255),
    Phone NVARCHAR(50),
    Address NVARCHAR(500),
    City NVARCHAR(100),
    State NVARCHAR(50),
    ZipCode NVARCHAR(20),
    Country NVARCHAR(100),
    CustomerSince DATE,
    CustomerStatus NVARCHAR(50),
    RiskRating NVARCHAR(50),
    CreditScore INT,
    AnnualIncome DECIMAL(15,2),
    NetWorth DECIMAL(15,2),
    KYCStatus NVARCHAR(50),
    KYCDate DATE,
    AMLStatus NVARCHAR(50),
    AMLDate DATE,
    PreferredLanguage NVARCHAR(50),
    MarketingOptIn BIT DEFAULT 0,
    CreatedDate DATETIME2 DEFAULT GETDATE(),
    ModifiedDate DATETIME2 DEFAULT GETDATE(),
    IsActive BIT DEFAULT 1
);

-- Bank Accounts
CREATE TABLE BANKING.Accounts (
    AccountID BIGINT IDENTITY(1,1) PRIMARY KEY,
    AccountNumber NVARCHAR(50) NOT NULL UNIQUE,
    CustomerID BIGINT NOT NULL,
    AccountType NVARCHAR(50),
    AccountSubType NVARCHAR(50),
    ProductCode NVARCHAR(50),
    AccountName NVARCHAR(255),
    Currency NVARCHAR(10),
    OpenDate DATE,
    CloseDate DATE,
    AccountStatus NVARCHAR(50),
    CurrentBalance DECIMAL(18,2),
    AvailableBalance DECIMAL(18,2),
    OverdraftLimit DECIMAL(18,2),
    InterestRate DECIMAL(8,6),
    MinimumBalance DECIMAL(18,2),
    MonthlyFee DECIMAL(10,2),
    BranchCode NVARCHAR(20),
    AccountOfficer NVARCHAR(255),
    StatementCycle NVARCHAR(20),
    OnlineAccessEnabled BIT DEFAULT 1,
    MobileAccessEnabled BIT DEFAULT 1,
    DebitCardEnabled BIT DEFAULT 1,
    ChecksEnabled BIT DEFAULT 1,
    CreatedDate DATETIME2 DEFAULT GETDATE(),
    ModifiedDate DATETIME2 DEFAULT GETDATE(),
    IsActive BIT DEFAULT 1,
    FOREIGN KEY (CustomerID) REFERENCES BANKING.Customers(CustomerID)
);

-- Transactions
CREATE TABLE BANKING.Transactions (
    TransactionID BIGINT IDENTITY(1,1) PRIMARY KEY,
    AccountID BIGINT NOT NULL,
    TransactionNumber NVARCHAR(100) NOT NULL UNIQUE,
    TransactionDate DATETIME2,
    PostingDate DATETIME2,
    TransactionType NVARCHAR(100),
    TransactionCategory NVARCHAR(100),
    Amount DECIMAL(18,2),
    Currency NVARCHAR(10),
    DebitCreditFlag NVARCHAR(10),
    RunningBalance DECIMAL(18,2),
    Description NVARCHAR(500),
    MerchantName NVARCHAR(255),
    MerchantCategory NVARCHAR(100),
    Channel NVARCHAR(50),
    Location NVARCHAR(255),
    ReferenceNumber NVARCHAR(100),
    CheckNumber NVARCHAR(50),
    CardNumber NVARCHAR(20),
    AuthorizationCode NVARCHAR(50),
    FeeAmount DECIMAL(10,2),
    ExchangeRate DECIMAL(12,8),
    OriginalAmount DECIMAL(18,2),
    OriginalCurrency NVARCHAR(10),
    CounterpartyAccount NVARCHAR(50),
    CounterpartyName NVARCHAR(255),
    CounterpartyBank NVARCHAR(255),
    TransactionStatus NVARCHAR(50),
    FraudScore DECIMAL(5,2),
    RiskScore DECIMAL(5,2),
    CreatedDate DATETIME2 DEFAULT GETDATE(),
    FOREIGN KEY (AccountID) REFERENCES BANKING.Accounts(AccountID),
    INDEX IX_Transactions_AccountID_Date NONCLUSTERED (AccountID, TransactionDate),
    INDEX IX_Transactions_Date NONCLUSTERED (TransactionDate),
    INDEX IX_Transactions_Type NONCLUSTERED (TransactionType),
    INDEX IX_Transactions_Amount NONCLUSTERED (Amount)
);

-- =====================================================
-- Digital Banking Tables
-- =====================================================

-- Digital Sessions
CREATE TABLE DIGITAL.User_Sessions (
    SessionID BIGINT IDENTITY(1,1) PRIMARY KEY,
    CustomerID BIGINT NOT NULL,
    SessionGUID UNIQUEIDENTIFIER DEFAULT NEWID(),
    Channel NVARCHAR(50),
    DeviceType NVARCHAR(50),
    DeviceID NVARCHAR(255),
    IPAddress NVARCHAR(50),
    UserAgent NVARCHAR(500),
    LoginTime DATETIME2,
    LogoutTime DATETIME2,
    SessionDuration AS DATEDIFF(MINUTE, LoginTime, LogoutTime),
    AuthenticationMethod NVARCHAR(100),
    LocationCountry NVARCHAR(100),
    LocationCity NVARCHAR(100),
    SessionStatus NVARCHAR(50),
    FailedLoginAttempts INT DEFAULT 0,
    SecurityAlerts INT DEFAULT 0,
    TransactionCount INT DEFAULT 0,
    CreatedDate DATETIME2 DEFAULT GETDATE(),
    FOREIGN KEY (CustomerID) REFERENCES BANKING.Customers(CustomerID),
    INDEX IX_User_Sessions_CustomerID_LoginTime NONCLUSTERED (CustomerID, LoginTime),
    INDEX IX_User_Sessions_LoginTime NONCLUSTERED (LoginTime)
);

-- Digital Transactions
CREATE TABLE DIGITAL.Digital_Transactions (
    DigitalTransactionID BIGINT IDENTITY(1,1) PRIMARY KEY,
    SessionID BIGINT NOT NULL,
    TransactionID BIGINT,
    TransactionType NVARCHAR(100),
    RequestTimestamp DATETIME2,
    CompletionTimestamp DATETIME2,
    ProcessingTime AS DATEDIFF(MILLISECOND, RequestTimestamp, CompletionTimestamp),
    Status NVARCHAR(50),
    ErrorCode NVARCHAR(50),
    ErrorMessage NVARCHAR(500),
    Channel NVARCHAR(50),
    DeviceType NVARCHAR(50),
    IPAddress NVARCHAR(50),
    GeolocationLat DECIMAL(10,8),
    GeolocationLon DECIMAL(11,8),
    BiometricUsed BIT DEFAULT 0,
    TwoFactorUsed BIT DEFAULT 0,
    CreatedDate DATETIME2 DEFAULT GETDATE(),
    FOREIGN KEY (SessionID) REFERENCES DIGITAL.User_Sessions(SessionID),
    FOREIGN KEY (TransactionID) REFERENCES BANKING.Transactions(TransactionID)
);

-- Mobile App Analytics
CREATE TABLE DIGITAL.Mobile_App_Analytics (
    AnalyticsID BIGINT IDENTITY(1,1) PRIMARY KEY,
    CustomerID BIGINT NOT NULL,
    AppVersion NVARCHAR(50),
    DeviceOS NVARCHAR(50),
    DeviceModel NVARCHAR(100),
    ScreenName NVARCHAR(100),
    ActionType NVARCHAR(100),
    ActionTimestamp DATETIME2,
    SessionDuration INT,
    FeatureUsed NVARCHAR(100),
    ErrorOccurred BIT DEFAULT 0,
    ErrorType NVARCHAR(100),
    LoadTime INT,
    NetworkType NVARCHAR(50),
    BatteryLevel INT,
    CreatedDate DATETIME2 DEFAULT GETDATE(),
    FOREIGN KEY (CustomerID) REFERENCES BANKING.Customers(CustomerID)
);

-- =====================================================
-- Payment Processing Tables
-- =====================================================

-- Payment Methods
CREATE TABLE PAYMENTS.Payment_Methods (
    PaymentMethodID BIGINT IDENTITY(1,1) PRIMARY KEY,
    CustomerID BIGINT NOT NULL,
    PaymentType NVARCHAR(50),
    CardNumber NVARCHAR(20),
    CardType NVARCHAR(50),
    ExpiryDate DATE,
    CardHolderName NVARCHAR(255),
    BillingAddress NVARCHAR(500),
    IsDefault BIT DEFAULT 0,
    IsActive BIT DEFAULT 1,
    AddedDate DATETIME2 DEFAULT GETDATE(),
    LastUsedDate DATETIME2,
    SecurityCode NVARCHAR(10),
    TokenID NVARCHAR(255),
    CreatedDate DATETIME2 DEFAULT GETDATE(),
    ModifiedDate DATETIME2 DEFAULT GETDATE(),
    FOREIGN KEY (CustomerID) REFERENCES BANKING.Customers(CustomerID)
);

-- Payment Transactions
CREATE TABLE PAYMENTS.Payment_Transactions (
    PaymentTransactionID BIGINT IDENTITY(1,1) PRIMARY KEY,
    TransactionID BIGINT NOT NULL,
    PaymentMethodID BIGINT,
    PaymentProcessor NVARCHAR(100),
    ProcessorTransactionID NVARCHAR(255),
    AuthorizationCode NVARCHAR(50),
    ProcessingFee DECIMAL(10,4),
    InterchangeFee DECIMAL(10,4),
    NetworkFee DECIMAL(10,4),
    ProcessingTime DATETIME2,
    SettlementDate DATE,
    ChargebackFlag BIT DEFAULT 0,
    ChargebackDate DATE,
    ChargebackReason NVARCHAR(255),
    DisputeFlag BIT DEFAULT 0,
    DisputeDate DATE,
    DisputeReason NVARCHAR(255),
    CreatedDate DATETIME2 DEFAULT GETDATE(),
    FOREIGN KEY (TransactionID) REFERENCES BANKING.Transactions(TransactionID),
    FOREIGN KEY (PaymentMethodID) REFERENCES PAYMENTS.Payment_Methods(PaymentMethodID)
);

-- ACH Transactions
CREATE TABLE PAYMENTS.ACH_Transactions (
    ACHTransactionID BIGINT IDENTITY(1,1) PRIMARY KEY,
    TransactionID BIGINT NOT NULL,
    ACHType NVARCHAR(50),
    RoutingNumber NVARCHAR(20),
    AccountNumber NVARCHAR(50),
    CompanyName NVARCHAR(255),
    CompanyID NVARCHAR(50),
    BatchNumber NVARCHAR(50),
    TraceNumber NVARCHAR(50),
    EffectiveDate DATE,
    ProcessingDate DATE,
    ReturnCode NVARCHAR(10),
    ReturnReason NVARCHAR(255),
    ReturnDate DATE,
    CreatedDate DATETIME2 DEFAULT GETDATE(),
    FOREIGN KEY (TransactionID) REFERENCES BANKING.Transactions(TransactionID)
);

-- =====================================================
-- Risk Management Tables
-- =====================================================

-- Risk Assessments
CREATE TABLE RISK.Risk_Assessments (
    RiskAssessmentID BIGINT IDENTITY(1,1) PRIMARY KEY,
    CustomerID BIGINT NOT NULL,
    AssessmentDate DATE,
    AssessmentType NVARCHAR(100),
    CreditRisk DECIMAL(5,2),
    OperationalRisk DECIMAL(5,2),
    MarketRisk DECIMAL(5,2),
    LiquidityRisk DECIMAL(5,2),
    OverallRiskScore AS ((CreditRisk + OperationalRisk + MarketRisk + LiquidityRisk) / 4),
    RiskRating NVARCHAR(50),
    RiskFactors NVARCHAR(MAX),
    Recommendations NVARCHAR(MAX),
    NextReviewDate DATE,
    AssessedBy NVARCHAR(255),
    ApprovedBy NVARCHAR(255),
    CreatedDate DATETIME2 DEFAULT GETDATE(),
    FOREIGN KEY (CustomerID) REFERENCES BANKING.Customers(CustomerID)
);

-- Credit Limits
CREATE TABLE RISK.Credit_Limits (
    CreditLimitID BIGINT IDENTITY(1,1) PRIMARY KEY,
    CustomerID BIGINT NOT NULL,
    AccountID BIGINT,
    LimitType NVARCHAR(50),
    CreditLimit DECIMAL(18,2),
    UtilizedAmount DECIMAL(18,2),
    AvailableCredit AS (CreditLimit - UtilizedAmount),
    UtilizationRatio AS (CASE WHEN CreditLimit > 0 THEN (UtilizedAmount / CreditLimit) * 100 ELSE 0 END),
    EffectiveDate DATE,
    ExpirationDate DATE,
    ReviewDate DATE,
    ApprovedBy NVARCHAR(255),
    CreatedDate DATETIME2 DEFAULT GETDATE(),
    ModifiedDate DATETIME2 DEFAULT GETDATE(),
    FOREIGN KEY (CustomerID) REFERENCES BANKING.Customers(CustomerID),
    FOREIGN KEY (AccountID) REFERENCES BANKING.Accounts(AccountID)
);

-- =====================================================
-- Fraud Detection Tables
-- =====================================================

-- Fraud Rules
CREATE TABLE FRAUD.Fraud_Rules (
    RuleID BIGINT IDENTITY(1,1) PRIMARY KEY,
    RuleName NVARCHAR(255),
    RuleType NVARCHAR(100),
    RuleDescription NVARCHAR(MAX),
    RuleLogic NVARCHAR(MAX),
    Threshold DECIMAL(15,6),
    Severity NVARCHAR(50),
    Action NVARCHAR(100),
    IsActive BIT DEFAULT 1,
    CreatedDate DATETIME2 DEFAULT GETDATE(),
    ModifiedDate DATETIME2 DEFAULT GETDATE(),
    CreatedBy NVARCHAR(255)
);

-- Fraud Alerts
CREATE TABLE FRAUD.Fraud_Alerts (
    AlertID BIGINT IDENTITY(1,1) PRIMARY KEY,
    TransactionID BIGINT NOT NULL,
    RuleID BIGINT NOT NULL,
    AlertTimestamp DATETIME2 DEFAULT GETDATE(),
    AlertType NVARCHAR(100),
    Severity NVARCHAR(50),
    FraudScore DECIMAL(5,2),
    RiskFactors NVARCHAR(MAX),
    AlertStatus NVARCHAR(50),
    InvestigatedBy NVARCHAR(255),
    InvestigationDate DATETIME2,
    Resolution NVARCHAR(255),
    ResolutionDate DATETIME2,
    FalsePositive BIT DEFAULT 0,
    ActualFraud BIT DEFAULT 0,
    CreatedDate DATETIME2 DEFAULT GETDATE(),
    FOREIGN KEY (TransactionID) REFERENCES BANKING.Transactions(TransactionID),
    FOREIGN KEY (RuleID) REFERENCES FRAUD.Fraud_Rules(RuleID)
);

-- Fraud Cases
CREATE TABLE FRAUD.Fraud_Cases (
    CaseID BIGINT IDENTITY(1,1) PRIMARY KEY,
    CaseNumber NVARCHAR(100) NOT NULL UNIQUE,
    CustomerID BIGINT NOT NULL,
    CaseType NVARCHAR(100),
    Priority NVARCHAR(50),
    Status NVARCHAR(50),
    OpenDate DATETIME2 DEFAULT GETDATE(),
    CloseDate DATETIME2,
    AssignedTo NVARCHAR(255),
    Description NVARCHAR(MAX),
    TotalLoss DECIMAL(18,2),
    RecoveredAmount DECIMAL(18,2),
    NetLoss AS (TotalLoss - RecoveredAmount),
    LawEnforcementNotified BIT DEFAULT 0,
    InsuranceClaim BIT DEFAULT 0,
    CreatedDate DATETIME2 DEFAULT GETDATE(),
    FOREIGN KEY (CustomerID) REFERENCES BANKING.Customers(CustomerID)
);

-- =====================================================
-- Regulatory Compliance Tables
-- =====================================================

-- Regulatory Reports
CREATE TABLE REGULATORY.Regulatory_Reports (
    ReportID BIGINT IDENTITY(1,1) PRIMARY KEY,
    ReportType NVARCHAR(100),
    ReportName NVARCHAR(255),
    ReportingPeriod NVARCHAR(50),
    ReportDate DATE,
    DueDate DATE,
    SubmissionDate DATE,
    Status NVARCHAR(50),
    Regulator NVARCHAR(255),
    ReportData NVARCHAR(MAX),
    FilePath NVARCHAR(500),
    SubmittedBy NVARCHAR(255),
    ApprovedBy NVARCHAR(255),
    CreatedDate DATETIME2 DEFAULT GETDATE()
);

-- AML Monitoring
CREATE TABLE REGULATORY.AML_Monitoring (
    MonitoringID BIGINT IDENTITY(1,1) PRIMARY KEY,
    CustomerID BIGINT NOT NULL,
    MonitoringDate DATE,
    TransactionCount INT,
    TotalAmount DECIMAL(18,2),
    SuspiciousActivityFlag BIT DEFAULT 0,
    SARFiled BIT DEFAULT 0,
    SARDate DATE,
    SARNumber NVARCHAR(100),
    RiskScore DECIMAL(5,2),
    MonitoringNotes NVARCHAR(MAX),
    ReviewedBy NVARCHAR(255),
    CreatedDate DATETIME2 DEFAULT GETDATE(),
    FOREIGN KEY (CustomerID) REFERENCES BANKING.Customers(CustomerID)
);

-- =====================================================
-- Analytics Tables
-- =====================================================

-- Customer Analytics
CREATE TABLE ANALYTICS.Customer_Analytics (
    AnalyticsID BIGINT IDENTITY(1,1) PRIMARY KEY,
    CustomerID BIGINT NOT NULL,
    AnalysisDate DATE,
    AccountCount INT,
    TotalBalance DECIMAL(18,2),
    AverageBalance DECIMAL(18,2),
    TransactionCount INT,
    TransactionVolume DECIMAL(18,2),
    DigitalAdoption DECIMAL(5,2),
    ProductPenetration DECIMAL(5,2),
    Profitability DECIMAL(18,2),
    CustomerLifetimeValue DECIMAL(18,2),
    ChurnProbability DECIMAL(5,4),
    NextBestProduct NVARCHAR(100),
    CreatedDate DATETIME2 DEFAULT GETDATE(),
    FOREIGN KEY (CustomerID) REFERENCES BANKING.Customers(CustomerID)
);

-- =====================================================
-- Staging Tables
-- =====================================================

-- Transaction Staging
CREATE TABLE STG.Transactions_Raw (
    AccountNumber NVARCHAR(50),
    TransactionDate DATETIME2,
    Amount DECIMAL(18,2),
    TransactionType NVARCHAR(100),
    Description NVARCHAR(500),
    MerchantName NVARCHAR(255),
    Channel NVARCHAR(50),
    LoadDate DATETIME2 DEFAULT GETDATE(),
    BatchID NVARCHAR(100)
);

-- =====================================================
-- Logging Tables
-- =====================================================

-- ETL Execution Log
CREATE TABLE LOG.ETL_Execution_Log (
    LogID BIGINT IDENTITY(1,1) PRIMARY KEY,
    PackageName NVARCHAR(255),
    ExecutionID UNIQUEIDENTIFIER,
    StartTime DATETIME2,
    EndTime DATETIME2,
    Duration AS DATEDIFF(SECOND, StartTime, EndTime),
    Status NVARCHAR(50),
    RecordsProcessed BIGINT,
    RecordsInserted BIGINT,
    RecordsUpdated BIGINT,
    RecordsDeleted BIGINT,
    ErrorMessage NVARCHAR(MAX),
    CreatedDate DATETIME2 DEFAULT GETDATE()
);

-- =====================================================
-- Views for Analytics
-- =====================================================

-- Customer 360 Banking View
CREATE VIEW BANKING.vw_Customer_360 AS
SELECT 
    c.CustomerID,
    c.CustomerNumber,
    c.FullName,
    c.Email,
    c.CustomerType,
    c.CustomerStatus,
    c.RiskRating,
    c.CreditScore,
    COUNT(DISTINCT a.AccountID) as AccountCount,
    SUM(a.CurrentBalance) as TotalBalance,
    AVG(a.CurrentBalance) as AverageBalance,
    COUNT(DISTINCT t.TransactionID) as TransactionCount,
    SUM(ABS(t.Amount)) as TransactionVolume,
    MAX(t.TransactionDate) as LastTransactionDate,
    COUNT(DISTINCT ds.SessionID) as DigitalSessions,
    AVG(CAST(ds.SessionDuration AS FLOAT)) as AvgSessionDuration,
    ca.ChurnProbability,
    ca.CustomerLifetimeValue
FROM BANKING.Customers c
LEFT JOIN BANKING.Accounts a ON c.CustomerID = a.CustomerID AND a.IsActive = 1
LEFT JOIN BANKING.Transactions t ON a.AccountID = t.AccountID 
    AND t.TransactionDate >= DATEADD(MONTH, -12, GETDATE())
LEFT JOIN DIGITAL.User_Sessions ds ON c.CustomerID = ds.CustomerID 
    AND ds.LoginTime >= DATEADD(MONTH, -3, GETDATE())
LEFT JOIN ANALYTICS.Customer_Analytics ca ON c.CustomerID = ca.CustomerID 
    AND ca.AnalysisDate = (SELECT MAX(AnalysisDate) FROM ANALYTICS.Customer_Analytics WHERE CustomerID = c.CustomerID)
WHERE c.IsActive = 1
GROUP BY c.CustomerID, c.CustomerNumber, c.FullName, c.Email, c.CustomerType, 
         c.CustomerStatus, c.RiskRating, c.CreditScore, ca.ChurnProbability, ca.CustomerLifetimeValue;
GO

PRINT 'Banking Digital Platform Database created successfully!';