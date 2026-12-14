/* =====================================================================
   Weather Intelligence & Climate Analytics System
   File   : 02_create_tables.sql
   Purpose: Create the 10 tables (columns, data types, IDENTITY, NOT NULL, PRIMARY KEY).
           UNIQUE, DEFAULT, CHECK and FOREIGN KEY constraints are added in 03_constraints.sql.
   Target : Microsoft SQL Server 2016 SP1 or later (T-SQL)
   Run    : SSMS or sqlcmd, in numeric order (01 -> 11)
   Status : statically checked only; not yet executed against SQL Server
   ===================================================================== */

USE WeatherIntelligenceDB;
GO

-- DataSources: Organisations or systems that supply weather data (agencies, satellites, APIs).
CREATE TABLE dbo.DataSources (
    SourceID               INT            IDENTITY(1,1) NOT NULL,
    SourceName             NVARCHAR(100)  NOT NULL,
    SourceType             NVARCHAR(30)   NOT NULL,
    WebsiteUrl             NVARCHAR(255)  NULL,
    ReliabilityRating      TINYINT        NOT NULL,
    IsActive               BIT            NOT NULL,
    CreatedAt              DATETIME2(0)   NOT NULL,
    CONSTRAINT PK_DataSources PRIMARY KEY CLUSTERED (SourceID)
);
GO

-- Locations: Geographic places (city level) that stations, forecasts, normals and alerts refer to.
CREATE TABLE dbo.Locations (
    LocationID             INT            IDENTITY(1,1) NOT NULL,
    City                   NVARCHAR(100)  NOT NULL,
    Region                 NVARCHAR(100)  NOT NULL,
    Country                NVARCHAR(100)  NOT NULL,
    Latitude               DECIMAL(9,6)   NOT NULL,
    Longitude              DECIMAL(9,6)   NOT NULL,
    ElevationM             DECIMAL(7,2)   NOT NULL,
    TimeZone               NVARCHAR(50)   NOT NULL,
    CONSTRAINT PK_Locations PRIMARY KEY CLUSTERED (LocationID)
);
GO

-- Users: People who use the system (administrators, analysts, alert subscribers).
CREATE TABLE dbo.Users (
    UserID                 INT            IDENTITY(1,1) NOT NULL,
    FullName               NVARCHAR(100)  NOT NULL,
    Email                  NVARCHAR(150)  NOT NULL,
    PasswordHash           VARCHAR(255)   NOT NULL,
    UserRole               NVARCHAR(20)   NOT NULL,
    PhoneNumber            NVARCHAR(20)   NULL,
    IsActive               BIT            NOT NULL,
    CreatedAt              DATETIME2(0)   NOT NULL,
    CONSTRAINT PK_Users PRIMARY KEY CLUSTERED (UserID)
);
GO

-- WeatherStations: Physical or virtual observation stations installed at a location and run by a data source.
CREATE TABLE dbo.WeatherStations (
    StationID              INT            IDENTITY(1,1) NOT NULL,
    LocationID             INT            NOT NULL,
    SourceID               INT            NOT NULL,
    StationCode            NVARCHAR(20)   NOT NULL,
    StationName            NVARCHAR(150)  NOT NULL,
    StationType            NVARCHAR(20)   NOT NULL,
    InstalledDate          DATE           NOT NULL,
    StationStatus          NVARCHAR(20)   NOT NULL,
    CONSTRAINT PK_WeatherStations PRIMARY KEY CLUSTERED (StationID)
);
GO

-- WeatherMeasurements: Raw time-stamped observations recorded by a station (the fact table).
CREATE TABLE dbo.WeatherMeasurements (
    MeasurementID          BIGINT         IDENTITY(1,1) NOT NULL,
    StationID              INT            NOT NULL,
    MeasuredAt             DATETIME2(0)   NOT NULL,
    TemperatureC           DECIMAL(5,2)   NOT NULL,
    HumidityPct            DECIMAL(5,2)   NOT NULL,
    PressureHPa            DECIMAL(6,2)   NOT NULL,
    WindSpeedKmh           DECIMAL(5,2)   NOT NULL,
    WindDirectionDeg       SMALLINT       NULL,
    RainfallMm             DECIMAL(6,2)   NOT NULL,
    VisibilityKm           DECIMAL(5,2)   NULL,
    UVIndex                DECIMAL(3,1)   NULL,
    CONSTRAINT PK_WeatherMeasurements PRIMARY KEY CLUSTERED (MeasurementID)
);
GO

-- DailyWeatherSummary: Per-station, per-day aggregates of measurements (controlled, documented derived data).
CREATE TABLE dbo.DailyWeatherSummary (
    SummaryID              INT            IDENTITY(1,1) NOT NULL,
    StationID              INT            NOT NULL,
    SummaryDate            DATE           NOT NULL,
    MinTempC               DECIMAL(5,2)   NOT NULL,
    MaxTempC               DECIMAL(5,2)   NOT NULL,
    AvgTempC               DECIMAL(5,2)   NOT NULL,
    TotalRainfallMm        DECIMAL(7,2)   NOT NULL,
    AvgHumidityPct         DECIMAL(5,2)   NOT NULL,
    MaxWindSpeedKmh        DECIMAL(5,2)   NOT NULL,
    MeasurementCount       SMALLINT       NOT NULL,
    CONSTRAINT PK_DailyWeatherSummary PRIMARY KEY CLUSTERED (SummaryID)
);
GO

-- ClimateNormals: Long-term monthly climate averages per location (baseline for anomaly analysis).
CREATE TABLE dbo.ClimateNormals (
    NormalID               INT            IDENTITY(1,1) NOT NULL,
    LocationID             INT            NOT NULL,
    SourceID               INT            NOT NULL,
    MonthNumber            TINYINT        NOT NULL,
    PeriodStartYear        SMALLINT       NOT NULL,
    PeriodEndYear          SMALLINT       NOT NULL,
    AvgTempC               DECIMAL(5,2)   NOT NULL,
    AvgMaxTempC            DECIMAL(5,2)   NOT NULL,
    AvgMinTempC            DECIMAL(5,2)   NOT NULL,
    AvgRainfallMm          DECIMAL(7,2)   NOT NULL,
    AvgHumidityPct         DECIMAL(5,2)   NOT NULL,
    CONSTRAINT PK_ClimateNormals PRIMARY KEY CLUSTERED (NormalID)
);
GO

-- WeatherForecasts: Daily forecasts issued by a data source for a location.
CREATE TABLE dbo.WeatherForecasts (
    ForecastID             INT            IDENTITY(1,1) NOT NULL,
    LocationID             INT            NOT NULL,
    SourceID               INT            NOT NULL,
    IssuedAt               DATETIME2(0)   NOT NULL,
    ForecastDate           DATE           NOT NULL,
    PredictedMinTempC      DECIMAL(5,2)   NOT NULL,
    PredictedMaxTempC      DECIMAL(5,2)   NOT NULL,
    PrecipProbabilityPct   TINYINT        NOT NULL,
    PredictedRainfallMm    DECIMAL(6,2)   NOT NULL,
    WeatherCondition       NVARCHAR(30)   NOT NULL,
    CONSTRAINT PK_WeatherForecasts PRIMARY KEY CLUSTERED (ForecastID)
);
GO

-- WeatherAlerts: Severe-weather alerts issued for a location, with severity and validity window.
CREATE TABLE dbo.WeatherAlerts (
    AlertID                INT            IDENTITY(1,1) NOT NULL,
    LocationID             INT            NOT NULL,
    AlertType              NVARCHAR(30)   NOT NULL,
    Severity               NVARCHAR(15)   NOT NULL,
    Title                  NVARCHAR(150)  NOT NULL,
    Description            NVARCHAR(500)  NULL,
    IssuedAt               DATETIME2(0)   NOT NULL,
    ExpiresAt              DATETIME2(0)   NOT NULL,
    AlertStatus            NVARCHAR(15)   NOT NULL,
    CONSTRAINT PK_WeatherAlerts PRIMARY KEY CLUSTERED (AlertID)
);
GO

-- AlertSubscriptions: Associative table: which user follows which location, at what minimum severity, via which channel.
CREATE TABLE dbo.AlertSubscriptions (
    SubscriptionID         INT            IDENTITY(1,1) NOT NULL,
    UserID                 INT            NOT NULL,
    LocationID             INT            NOT NULL,
    MinimumSeverity        NVARCHAR(15)   NOT NULL,
    NotificationChannel    NVARCHAR(10)   NOT NULL,
    SubscribedAt           DATETIME2(0)   NOT NULL,
    IsActive               BIT            NOT NULL,
    CONSTRAINT PK_AlertSubscriptions PRIMARY KEY CLUSTERED (SubscriptionID)
);
GO

-- Quick check: expect 10 rows
SELECT TABLE_NAME FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_SCHEMA = N'dbo' AND TABLE_TYPE = N'BASE TABLE' ORDER BY TABLE_NAME;
GO
