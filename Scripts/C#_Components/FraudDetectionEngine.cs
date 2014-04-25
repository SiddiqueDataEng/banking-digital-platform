using System;
using System.Data;
using System.Data.SqlClient;
using System.Collections.Generic;
using System.Linq;
using System.Text.Json;
using Microsoft.SqlServer.Dts.Pipeline.Wrapper;
using Microsoft.SqlServer.Dts.Runtime.Wrapper;

namespace BankingDigitalPlatform.Components
{
    /// <summary>
    /// Advanced Fraud Detection Engine for Banking SSIS Platform
    /// Real-time transaction analysis, risk scoring, and fraud prevention
    /// </summary>
    public class FraudDetectionEngine : IDTSComponentMetaData100
    {
        private IDTSComponentMetaData100 componentMetaData;
        private IDTSVirtualInput100 virtualInput;
        private IDTSOutput100 output;

        public FraudDetectionEngine()
        {
            // Initialize component
        }

        /// <summary>
        /// Real-time Transaction Fraud Analyzer
        /// </summary>
        public class TransactionFraudAnalyzer
        {
            private readonly string connectionString;
            private readonly double fraudThreshold = 75.0; // Risk score threshold

            public TransactionFraudAnalyzer(string connString)
            {
                connectionString = connString;
            }

            public FraudAnalysisResult AnalyzeTransaction(BankTransaction transaction)
            {
                var result = new FraudAnalysisResult
                {
                    Transaction = transaction,
                    AnalysisTimestamp = DateTime.Now,
                    RiskFactors = new List<RiskFactor>(),
                    FraudScore = 0,
                    RecommendedAction = FraudAction.Allow
                };

                try
                {
                    using (var connection = new SqlConnection(connectionString))
                    {
                        connection.Open();
                        
                        // Analyze various fraud indicators
                        AnalyzeAmountPatterns(connection, transaction, result);
                        AnalyzeLocationPatterns(connection, transaction, result);
                        AnalyzeTimePatterns(connection, transaction, result);
                        AnalyzeMerchantPatterns(connection, transaction, result);
                        AnalyzeDevicePatterns(connection, transaction, result);
                        AnalyzeVelocityPatterns(connection, transaction, result);
                        
                        // Calculate overall fraud score
                        CalculateOverallFraudScore(result);
                        
                        // Determine recommended action
                        DetermineRecommendedAction(result);
                        
                        // Log analysis for machine learning
                        LogFraudAnalysis(connection, result);
                    }
                }
                catch (Exception ex)
                {
                    result.ErrorMessage = ex.Message;
                    result.RecommendedAction = FraudAction.Review;
                }

                return result;
            }

            private void AnalyzeAmountPatterns(SqlConnection connection, BankTransaction transaction, FraudAnalysisResult result)
            {
                // Get customer's historical transaction patterns
                var customerStats = GetCustomerTransactionStats(connection, transaction.CustomerID);
                
                if (customerStats.TransactionCount > 0)
                {
                    // Check for unusual amounts
                    var amountZScore = Math.Abs(transaction.Amount - customerStats.AvgAmount) / customerStats.StdDevAmount;
                    
                    if (amountZScore > 3.0) // 3 standard deviations
                    {
                        var riskScore = Math.Min(50, amountZScore * 10);
                        result.RiskFactors.Add(new RiskFactor
                        {
                            FactorType = RiskFactorType.UnusualAmount,
                            Description = $"Transaction amount ${transaction.Amount:F2} is {amountZScore:F1} standard deviations from customer average",
                            RiskScore = riskScore,
                            Severity = amountZScore > 5 ? RiskSeverity.High : RiskSeverity.Medium
                        });
                    }

                    // Check for round number amounts (potential fraud indicator)
                    if (transaction.Amount % 100 == 0 && transaction.Amount >= 500)
                    {
                        result.RiskFactors.Add(new RiskFactor
                        {
                            FactorType = RiskFactorType.RoundAmount,
                            Description = $"Round amount transaction: ${transaction.Amount:F2}",
                            RiskScore = 15,
                            Severity = RiskSeverity.Low
                        });
                    }

                    // Check for amounts just under reporting thresholds
                    if (transaction.Amount >= 9500 && transaction.Amount < 10000)
                    {
                        result.RiskFactors.Add(new RiskFactor
                        {
                            FactorType = RiskFactorType.ThresholdAvoidance,
                            Description = "Amount just under $10,000 reporting threshold",
                            RiskScore = 25,
                            Severity = RiskSeverity.Medium
                        });
                    }
                }
            }

            private void AnalyzeLocationPatterns(SqlConnection connection, BankTransaction transaction, FraudAnalysisResult result)
            {
                // Get customer's recent location history
                var recentLocations = GetRecentTransactionLocations(connection, transaction.CustomerID, 30);
                
                if (recentLocations.Any())
                {
                    var currentLocation = new Location { City = transaction.City, State = transaction.State, Country = transaction.Country };
                    
                    // Check for impossible travel (velocity check)
                    var lastTransaction = recentLocations.OrderByDescending(l => l.TransactionDate).FirstOrDefault();
                    if (lastTransaction != null)
                    {
                        var distance = CalculateDistance(lastTransaction.Location, currentLocation);
                        var timeDiff = (transaction.TransactionDate - lastTransaction.TransactionDate).TotalHours;
                        
                        if (timeDiff > 0 && distance > 0)
                        {
                            var velocity = distance / timeDiff; // miles per hour
                            
                            if (velocity > 600) // Faster than commercial flight
                            {
                                result.RiskFactors.Add(new RiskFactor
                                {
                                    FactorType = RiskFactorType.ImpossibleTravel,
                                    Description = $"Impossible travel: {distance:F0} miles in {timeDiff:F1} hours ({velocity:F0} mph)",
                                    RiskScore = 40,
                                    Severity = RiskSeverity.High
                                });
                            }
                        }
                    }

                    // Check for foreign country transactions
                    if (!string.IsNullOrEmpty(transaction.Country) && transaction.Country.ToUpper() != "USA")
                    {
                        var hasRecentForeignTravel = recentLocations.Any(l => 
                            !string.IsNullOrEmpty(l.Location.Country) && 
                            l.Location.Country.ToUpper() != "USA" &&
                            l.TransactionDate >= DateTime.Now.AddDays(-7));

                        if (!hasRecentForeignTravel)
                        {
                            result.RiskFactors.Add(new RiskFactor
                            {
                                FactorType = RiskFactorType.ForeignTransaction,
                                Description = $"Unexpected foreign transaction in {transaction.Country}",
                                RiskScore = 30,
                                Severity = RiskSeverity.Medium
                            });
                        }
                    }
                }
            }

            private void AnalyzeTimePatterns(SqlConnection connection, BankTransaction transaction, FraudAnalysisResult result)
            {
                var hour = transaction.TransactionDate.Hour;
                var dayOfWeek = transaction.TransactionDate.DayOfWeek;
                
                // Check for unusual time patterns
                if (hour >= 2 && hour <= 5) // Late night/early morning
                {
                    result.RiskFactors.Add(new RiskFactor
                    {
                        FactorType = RiskFactorType.UnusualTime,
                        Description = $"Transaction at unusual hour: {hour:D2}:00",
                        RiskScore = 10,
                        Severity = RiskSeverity.Low
                    });
                }

                // Get customer's typical transaction times
                var customerTimePatterns = GetCustomerTimePatterns(connection, transaction.CustomerID);
                
                if (customerTimePatterns.Any())
                {
                    var isTypicalTime = customerTimePatterns.Any(p => 
                        Math.Abs(p.Hour - hour) <= 2 && 
                        p.DayOfWeek == dayOfWeek);

                    if (!isTypicalTime && customerTimePatterns.Count >= 10)
                    {
                        result.RiskFactors.Add(new RiskFactor
                        {
                            FactorType = RiskFactorType.AtypicalTime,
                            Description = "Transaction outside customer's typical time patterns",
                            RiskScore = 15,
                            Severity = RiskSeverity.Low
                        });
                    }
                }
            }

            private void AnalyzeMerchantPatterns(SqlConnection connection, BankTransaction transaction, FraudAnalysisResult result)
            {
                if (string.IsNullOrEmpty(transaction.MerchantName)) return;

                // Check merchant risk profile
                var merchantRisk = GetMerchantRiskProfile(connection, transaction.MerchantName, transaction.MerchantCategory);
                
                if (merchantRisk.RiskLevel == MerchantRiskLevel.High)
                {
                    result.RiskFactors.Add(new RiskFactor
                    {
                        FactorType = RiskFactorType.HighRiskMerchant,
                        Description = $"Transaction with high-risk merchant: {transaction.MerchantName}",
                        RiskScore = merchantRisk.RiskScore,
                        Severity = RiskSeverity.Medium
                    });
                }

                // Check for first-time merchant
                var hasTransactedBefore = HasCustomerTransactedWithMerchant(connection, transaction.CustomerID, transaction.MerchantName);
                
                if (!hasTransactedBefore && transaction.Amount > 500)
                {
                    result.RiskFactors.Add(new RiskFactor
                    {
                        FactorType = RiskFactorType.NewMerchant,
                        Description = $"First transaction with merchant for amount > $500",
                        RiskScore = 20,
                        Severity = RiskSeverity.Low
                    });
                }

                // Check for high-risk merchant categories
                var highRiskCategories = new[] { "ATM", "CASH_ADVANCE", "GAMBLING", "ADULT_ENTERTAINMENT" };
                if (highRiskCategories.Contains(transaction.MerchantCategory?.ToUpper()))
                {
                    result.RiskFactors.Add(new RiskFactor
                    {
                        FactorType = RiskFactorType.HighRiskCategory,
                        Description = $"High-risk merchant category: {transaction.MerchantCategory}",
                        RiskScore = 25,
                        Severity = RiskSeverity.Medium
                    });
                }
            }

            private void AnalyzeDevicePatterns(SqlConnection connection, BankTransaction transaction, FraudAnalysisResult result)
            {
                if (string.IsNullOrEmpty(transaction.DeviceFingerprint)) return;

                // Check if device is recognized
                var isKnownDevice = IsKnownDevice(connection, transaction.CustomerID, transaction.DeviceFingerprint);
                
                if (!isKnownDevice)
                {
                    result.RiskFactors.Add(new RiskFactor
                    {
                        FactorType = RiskFactorType.UnknownDevice,
                        Description = "Transaction from unrecognized device",
                        RiskScore = 30,
                        Severity = RiskSeverity.Medium
                    });
                }

                // Check device reputation
                var deviceRisk = GetDeviceRiskScore(connection, transaction.DeviceFingerprint);
                if (deviceRisk > 50)
                {
                    result.RiskFactors.Add(new RiskFactor
                    {
                        FactorType = RiskFactorType.HighRiskDevice,
                        Description = $"Device has high fraud risk score: {deviceRisk}",
                        RiskScore = Math.Min(40, deviceRisk * 0.8),
                        Severity = deviceRisk > 75 ? RiskSeverity.High : RiskSeverity.Medium
                    });
                }
            }

            private void AnalyzeVelocityPatterns(SqlConnection connection, BankTransaction transaction, FraudAnalysisResult result)
            {
                // Check transaction velocity (frequency and amount)
                var velocityMetrics = GetTransactionVelocity(connection, transaction.CustomerID);
                
                // Check daily transaction count
                if (velocityMetrics.TransactionsToday > 10)
                {
                    result.RiskFactors.Add(new RiskFactor
                    {
                        FactorType = RiskFactorType.HighVelocity,
                        Description = $"High transaction velocity: {velocityMetrics.TransactionsToday} transactions today",
                        RiskScore = Math.Min(35, velocityMetrics.TransactionsToday * 2),
                        Severity = velocityMetrics.TransactionsToday > 15 ? RiskSeverity.High : RiskSeverity.Medium
                    });
                }

                // Check daily amount total
                if (velocityMetrics.AmountToday > 10000)
                {
                    result.RiskFactors.Add(new RiskFactor
                    {
                        FactorType = RiskFactorType.HighDailyAmount,
                        Description = $"High daily transaction amount: ${velocityMetrics.AmountToday:F2}",
                        RiskScore = Math.Min(40, (velocityMetrics.AmountToday / 1000) * 2),
                        Severity = velocityMetrics.AmountToday > 25000 ? RiskSeverity.High : RiskSeverity.Medium
                    });
                }

                // Check for rapid successive transactions
                if (velocityMetrics.TransactionsLastHour > 5)
                {
                    result.RiskFactors.Add(new RiskFactor
                    {
                        FactorType = RiskFactorType.RapidTransactions,
                        Description = $"Rapid transactions: {velocityMetrics.TransactionsLastHour} in last hour",
                        RiskScore = velocityMetrics.TransactionsLastHour * 5,
                        Severity = RiskSeverity.Medium
                    });
                }
            }

            private void CalculateOverallFraudScore(FraudAnalysisResult result)
            {
                // Calculate weighted fraud score
                var totalScore = result.RiskFactors.Sum(rf => rf.RiskScore);
                
                // Apply severity multipliers
                var highRiskMultiplier = result.RiskFactors.Count(rf => rf.Severity == RiskSeverity.High) * 0.2;
                var mediumRiskMultiplier = result.RiskFactors.Count(rf => rf.Severity == RiskSeverity.Medium) * 0.1;
                
                result.FraudScore = Math.Min(100, totalScore * (1 + highRiskMultiplier + mediumRiskMultiplier));
            }

            private void DetermineRecommendedAction(FraudAnalysisResult result)
            {
                if (result.FraudScore >= 85)
                {
                    result.RecommendedAction = FraudAction.Block;
                    result.ActionReason = "High fraud risk - block transaction";
                }
                else if (result.FraudScore >= fraudThreshold)
                {
                    result.RecommendedAction = FraudAction.Review;
                    result.ActionReason = "Medium fraud risk - manual review required";
                }
                else if (result.FraudScore >= 50)
                {
                    result.RecommendedAction = FraudAction.Challenge;
                    result.ActionReason = "Elevated risk - additional authentication required";
                }
                else
                {
                    result.RecommendedAction = FraudAction.Allow;
                    result.ActionReason = "Low fraud risk - allow transaction";
                }
            }

            private void LogFraudAnalysis(SqlConnection connection, FraudAnalysisResult result)
            {
                var query = @"
                    INSERT INTO Banking.Fraud_Analysis_Log 
                    (TransactionID, CustomerID, FraudScore, RecommendedAction, RiskFactorCount, AnalysisTimestamp)
                    VALUES (@TransactionID, @CustomerID, @FraudScore, @RecommendedAction, @RiskFactorCount, @AnalysisTimestamp)";

                using (var command = new SqlCommand(query, connection))
                {
                    command.Parameters.AddWithValue("@TransactionID", result.Transaction.TransactionID);
                    command.Parameters.AddWithValue("@CustomerID", result.Transaction.CustomerID);
                    command.Parameters.AddWithValue("@FraudScore", result.FraudScore);
                    command.Parameters.AddWithValue("@RecommendedAction", result.RecommendedAction.ToString());
                    command.Parameters.AddWithValue("@RiskFactorCount", result.RiskFactors.Count);
                    command.Parameters.AddWithValue("@AnalysisTimestamp", result.AnalysisTimestamp);
                    
                    command.ExecuteNonQuery();
                }
            }

            // Helper methods for data retrieval
            private CustomerTransactionStats GetCustomerTransactionStats(SqlConnection connection, string customerID)
            {
                var query = @"
                    SELECT 
                        COUNT(*) as TransactionCount,
                        AVG(Amount) as AvgAmount,
                        STDEV(Amount) as StdDevAmount,
                        MIN(Amount) as MinAmount,
                        MAX(Amount) as MaxAmount
                    FROM Banking.Transactions 
                    WHERE CustomerID = @CustomerID 
                      AND TransactionDate >= @StartDate
                      AND TransactionStatus = 'Completed'";

                using (var command = new SqlCommand(query, connection))
                {
                    command.Parameters.AddWithValue("@CustomerID", customerID);
                    command.Parameters.AddWithValue("@StartDate", DateTime.Now.AddDays(-90));

                    using (var reader = command.ExecuteReader())
                    {
                        if (reader.Read())
                        {
                            return new CustomerTransactionStats
                            {
                                TransactionCount = reader.GetInt32("TransactionCount"),
                                AvgAmount = reader.IsDBNull("AvgAmount") ? 0 : reader.GetDouble("AvgAmount"),
                                StdDevAmount = reader.IsDBNull("StdDevAmount") ? 0 : reader.GetDouble("StdDevAmount"),
                                MinAmount = reader.IsDBNull("MinAmount") ? 0 : reader.GetDouble("MinAmount"),
                                MaxAmount = reader.IsDBNull("MaxAmount") ? 0 : reader.GetDouble("MaxAmount")
                            };
                        }
                    }
                }

                return new CustomerTransactionStats();
            }

            private List<LocationHistory> GetRecentTransactionLocations(SqlConnection connection, string customerID, int days)
            {
                var locations = new List<LocationHistory>();
                var query = @"
                    SELECT TransactionDate, City, State, Country
                    FROM Banking.Transactions 
                    WHERE CustomerID = @CustomerID 
                      AND TransactionDate >= @StartDate
                      AND City IS NOT NULL
                    ORDER BY TransactionDate DESC";

                using (var command = new SqlCommand(query, connection))
                {
                    command.Parameters.AddWithValue("@CustomerID", customerID);
                    command.Parameters.AddWithValue("@StartDate", DateTime.Now.AddDays(-days));

                    using (var reader = command.ExecuteReader())
                    {
                        while (reader.Read())
                        {
                            locations.Add(new LocationHistory
                            {
                                TransactionDate = reader.GetDateTime("TransactionDate"),
                                Location = new Location
                                {
                                    City = reader.GetString("City"),
                                    State = reader.IsDBNull("State") ? null : reader.GetString("State"),
                                    Country = reader.IsDBNull("Country") ? null : reader.GetString("Country")
                                }
                            });
                        }
                    }
                }

                return locations;
            }

            private double CalculateDistance(Location loc1, Location loc2)
            {
                // Simplified distance calculation (would use proper geolocation in production)
                if (loc1.Country != loc2.Country) return 5000; // Assume international = 5000 miles
                if (loc1.State != loc2.State) return 500; // Assume different state = 500 miles
                if (loc1.City != loc2.City) return 50; // Assume different city = 50 miles
                return 0;
            }

            private List<TimePattern> GetCustomerTimePatterns(SqlConnection connection, string customerID)
            {
                var patterns = new List<TimePattern>();
                var query = @"
                    SELECT DATEPART(HOUR, TransactionDate) as Hour, DATEPART(WEEKDAY, TransactionDate) as DayOfWeek
                    FROM Banking.Transactions 
                    WHERE CustomerID = @CustomerID 
                      AND TransactionDate >= @StartDate
                    GROUP BY DATEPART(HOUR, TransactionDate), DATEPART(WEEKDAY, TransactionDate)
                    HAVING COUNT(*) >= 2";

                using (var command = new SqlCommand(query, connection))
                {
                    command.Parameters.AddWithValue("@CustomerID", customerID);
                    command.Parameters.AddWithValue("@StartDate", DateTime.Now.AddDays(-90));

                    using (var reader = command.ExecuteReader())
                    {
                        while (reader.Read())
                        {
                            patterns.Add(new TimePattern
                            {
                                Hour = reader.GetInt32("Hour"),
                                DayOfWeek = (DayOfWeek)(reader.GetInt32("DayOfWeek") - 1)
                            });
                        }
                    }
                }

                return patterns;
            }

            private MerchantRiskProfile GetMerchantRiskProfile(SqlConnection connection, string merchantName, string merchantCategory)
            {
                var query = @"
                    SELECT RiskLevel, RiskScore, FraudIncidents
                    FROM Banking.Merchant_Risk_Profiles 
                    WHERE MerchantName = @MerchantName OR MerchantCategory = @MerchantCategory";

                using (var command = new SqlCommand(query, connection))
                {
                    command.Parameters.AddWithValue("@MerchantName", merchantName);
                    command.Parameters.AddWithValue("@MerchantCategory", merchantCategory ?? "");

                    using (var reader = command.ExecuteReader())
                    {
                        if (reader.Read())
                        {
                            return new MerchantRiskProfile
                            {
                                RiskLevel = Enum.Parse<MerchantRiskLevel>(reader.GetString("RiskLevel")),
                                RiskScore = reader.GetDouble("RiskScore"),
                                FraudIncidents = reader.GetInt32("FraudIncidents")
                            };
                        }
                    }
                }

                return new MerchantRiskProfile { RiskLevel = MerchantRiskLevel.Unknown, RiskScore = 25 };
            }

            private bool HasCustomerTransactedWithMerchant(SqlConnection connection, string customerID, string merchantName)
            {
                var query = @"
                    SELECT COUNT(*) 
                    FROM Banking.Transactions 
                    WHERE CustomerID = @CustomerID AND MerchantName = @MerchantName";

                using (var command = new SqlCommand(query, connection))
                {
                    command.Parameters.AddWithValue("@CustomerID", customerID);
                    command.Parameters.AddWithValue("@MerchantName", merchantName);
                    
                    return (int)command.ExecuteScalar() > 0;
                }
            }

            private bool IsKnownDevice(SqlConnection connection, string customerID, string deviceFingerprint)
            {
                var query = @"
                    SELECT COUNT(*) 
                    FROM Banking.Customer_Devices 
                    WHERE CustomerID = @CustomerID AND DeviceFingerprint = @DeviceFingerprint";

                using (var command = new SqlCommand(query, connection))
                {
                    command.Parameters.AddWithValue("@CustomerID", customerID);
                    command.Parameters.AddWithValue("@DeviceFingerprint", deviceFingerprint);
                    
                    return (int)command.ExecuteScalar() > 0;
                }
            }

            private double GetDeviceRiskScore(SqlConnection connection, string deviceFingerprint)
            {
                var query = @"
                    SELECT ISNULL(RiskScore, 0) 
                    FROM Banking.Device_Risk_Scores 
                    WHERE DeviceFingerprint = @DeviceFingerprint";

                using (var command = new SqlCommand(query, connection))
                {
                    command.Parameters.AddWithValue("@DeviceFingerprint", deviceFingerprint);
                    
                    var result = command.ExecuteScalar();
                    return result != null ? Convert.ToDouble(result) : 0;
                }
            }

            private VelocityMetrics GetTransactionVelocity(SqlConnection connection, string customerID)
            {
                var query = @"
                    SELECT 
                        COUNT(CASE WHEN TransactionDate >= @Today THEN 1 END) as TransactionsToday,
                        SUM(CASE WHEN TransactionDate >= @Today THEN Amount ELSE 0 END) as AmountToday,
                        COUNT(CASE WHEN TransactionDate >= @LastHour THEN 1 END) as TransactionsLastHour
                    FROM Banking.Transactions 
                    WHERE CustomerID = @CustomerID";

                using (var command = new SqlCommand(query, connection))
                {
                    command.Parameters.AddWithValue("@CustomerID", customerID);
                    command.Parameters.AddWithValue("@Today", DateTime.Today);
                    command.Parameters.AddWithValue("@LastHour", DateTime.Now.AddHours(-1));

                    using (var reader = command.ExecuteReader())
                    {
                        if (reader.Read())
                        {
                            return new VelocityMetrics
                            {
                                TransactionsToday = reader.GetInt32("TransactionsToday"),
                                AmountToday = reader.IsDBNull("AmountToday") ? 0 : reader.GetDouble("AmountToday"),
                                TransactionsLastHour = reader.GetInt32("TransactionsLastHour")
                            };
                        }
                    }
                }

                return new VelocityMetrics();
            }
        }
    }

    // Supporting data structures
    public class BankTransaction
    {
        public string TransactionID { get; set; }
        public string CustomerID { get; set; }
        public DateTime TransactionDate { get; set; }
        public double Amount { get; set; }
        public string TransactionType { get; set; }
        public string MerchantName { get; set; }
        public string MerchantCategory { get; set; }
        public string City { get; set; }
        public string State { get; set; }
        public string Country { get; set; }
        public string DeviceFingerprint { get; set; }
        public string IPAddress { get; set; }
        public string CardNumber { get; set; }
        public string AuthorizationCode { get; set; }
    }

    public class FraudAnalysisResult
    {
        public BankTransaction Transaction { get; set; }
        public DateTime AnalysisTimestamp { get; set; }
        public List<RiskFactor> RiskFactors { get; set; }
        public double FraudScore { get; set; }
        public FraudAction RecommendedAction { get; set; }
        public string ActionReason { get; set; }
        public string ErrorMessage { get; set; }
    }

    public class RiskFactor
    {
        public RiskFactorType FactorType { get; set; }
        public string Description { get; set; }
        public double RiskScore { get; set; }
        public RiskSeverity Severity { get; set; }
    }

    public class CustomerTransactionStats
    {
        public int TransactionCount { get; set; }
        public double AvgAmount { get; set; }
        public double StdDevAmount { get; set; }
        public double MinAmount { get; set; }
        public double MaxAmount { get; set; }
    }

    public class LocationHistory
    {
        public DateTime TransactionDate { get; set; }
        public Location Location { get; set; }
    }

    public class Location
    {
        public string City { get; set; }
        public string State { get; set; }
        public string Country { get; set; }
    }

    public class TimePattern
    {
        public int Hour { get; set; }
        public DayOfWeek DayOfWeek { get; set; }
    }

    public class MerchantRiskProfile
    {
        public MerchantRiskLevel RiskLevel { get; set; }
        public double RiskScore { get; set; }
        public int FraudIncidents { get; set; }
    }

    public class VelocityMetrics
    {
        public int TransactionsToday { get; set; }
        public double AmountToday { get; set; }
        public int TransactionsLastHour { get; set; }
    }

    public enum RiskFactorType
    {
        UnusualAmount,
        RoundAmount,
        ThresholdAvoidance,
        ImpossibleTravel,
        ForeignTransaction,
        UnusualTime,
        AtypicalTime,
        HighRiskMerchant,
        NewMerchant,
        HighRiskCategory,
        UnknownDevice,
        HighRiskDevice,
        HighVelocity,
        HighDailyAmount,
        RapidTransactions
    }

    public enum RiskSeverity
    {
        Low,
        Medium,
        High,
        Critical
    }

    public enum FraudAction
    {
        Allow,
        Challenge,
        Review,
        Block
    }

    public enum MerchantRiskLevel
    {
        Low,
        Medium,
        High,
        Unknown
    }
}