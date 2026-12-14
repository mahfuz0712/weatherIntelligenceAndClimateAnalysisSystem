/* =====================================================================
   Weather Intelligence & Climate Analytics System
   File   : 03_constraints.sql
   Purpose: Add UNIQUE, DEFAULT, CHECK and FOREIGN KEY constraints (PRIMARY KEYs are in 02).
   Target : Microsoft SQL Server 2016 SP1 or later (T-SQL)
   Run    : SSMS or sqlcmd, in numeric order (01 -> 11)
   Status : statically checked only; not yet executed against SQL Server
   ===================================================================== */

USE WeatherIntelligenceDB;
GO

/* ---------- UNIQUE constraints ---------- */
ALTER TABLE dbo.DataSources ADD CONSTRAINT UQ_DataSources_SourceName UNIQUE (SourceName);
ALTER TABLE dbo.Locations ADD CONSTRAINT UQ_Locations_City_Region_Country UNIQUE (City, Region, Country);
ALTER TABLE dbo.Users ADD CONSTRAINT UQ_Users_Email UNIQUE (Email);
ALTER TABLE dbo.WeatherStations ADD CONSTRAINT UQ_WeatherStations_StationCode UNIQUE (StationCode);
ALTER TABLE dbo.WeatherMeasurements ADD CONSTRAINT UQ_WeatherMeasurements_Station_Time UNIQUE (StationID, MeasuredAt);
ALTER TABLE dbo.DailyWeatherSummary ADD CONSTRAINT UQ_DailyWeatherSummary_Station_Date UNIQUE (StationID, SummaryDate);
ALTER TABLE dbo.ClimateNormals ADD CONSTRAINT UQ_ClimateNormals_Loc_Month_Period UNIQUE (LocationID, MonthNumber, PeriodStartYear, PeriodEndYear);
ALTER TABLE dbo.WeatherForecasts ADD CONSTRAINT UQ_WeatherForecasts_Loc_Src_Issued_Date UNIQUE (LocationID, SourceID, IssuedAt, ForecastDate);
ALTER TABLE dbo.AlertSubscriptions ADD CONSTRAINT UQ_AlertSubscriptions_User_Loc_Channel UNIQUE (UserID, LocationID, NotificationChannel);
GO

/* ---------- DEFAULT constraints ---------- */
ALTER TABLE dbo.DataSources ADD CONSTRAINT DF_DataSources_ReliabilityRating DEFAULT (3) FOR ReliabilityRating;
ALTER TABLE dbo.DataSources ADD CONSTRAINT DF_DataSources_IsActive DEFAULT (1) FOR IsActive;
ALTER TABLE dbo.DataSources ADD CONSTRAINT DF_DataSources_CreatedAt DEFAULT (SYSDATETIME()) FOR CreatedAt;
ALTER TABLE dbo.Locations ADD CONSTRAINT DF_Locations_ElevationM DEFAULT (0) FOR ElevationM;
ALTER TABLE dbo.Users ADD CONSTRAINT DF_Users_UserRole DEFAULT (N'Subscriber') FOR UserRole;
ALTER TABLE dbo.Users ADD CONSTRAINT DF_Users_IsActive DEFAULT (1) FOR IsActive;
ALTER TABLE dbo.Users ADD CONSTRAINT DF_Users_CreatedAt DEFAULT (SYSDATETIME()) FOR CreatedAt;
ALTER TABLE dbo.WeatherStations ADD CONSTRAINT DF_WeatherStations_StationStatus DEFAULT (N'Active') FOR StationStatus;
ALTER TABLE dbo.WeatherMeasurements ADD CONSTRAINT DF_WeatherMeasurements_RainfallMm DEFAULT (0) FOR RainfallMm;
ALTER TABLE dbo.DailyWeatherSummary ADD CONSTRAINT DF_DailyWeatherSummary_TotalRainfallMm DEFAULT (0) FOR TotalRainfallMm;
ALTER TABLE dbo.WeatherForecasts ADD CONSTRAINT DF_WeatherForecasts_PredictedRainfallMm DEFAULT (0) FOR PredictedRainfallMm;
ALTER TABLE dbo.WeatherAlerts ADD CONSTRAINT DF_WeatherAlerts_IssuedAt DEFAULT (SYSDATETIME()) FOR IssuedAt;
ALTER TABLE dbo.WeatherAlerts ADD CONSTRAINT DF_WeatherAlerts_AlertStatus DEFAULT (N'Active') FOR AlertStatus;
ALTER TABLE dbo.AlertSubscriptions ADD CONSTRAINT DF_AlertSubscriptions_MinimumSeverity DEFAULT (N'Warning') FOR MinimumSeverity;
ALTER TABLE dbo.AlertSubscriptions ADD CONSTRAINT DF_AlertSubscriptions_SubscribedAt DEFAULT (SYSDATETIME()) FOR SubscribedAt;
ALTER TABLE dbo.AlertSubscriptions ADD CONSTRAINT DF_AlertSubscriptions_IsActive DEFAULT (1) FOR IsActive;
GO

/* ---------- CHECK constraints ---------- */
ALTER TABLE dbo.DataSources ADD CONSTRAINT CK_DataSources_SourceType CHECK (SourceType IN (N'Government Agency',N'Satellite',N'Research Institute',N'Commercial API',N'Crowdsourced'));
ALTER TABLE dbo.DataSources ADD CONSTRAINT CK_DataSources_ReliabilityRating CHECK (ReliabilityRating BETWEEN 1 AND 5);
ALTER TABLE dbo.Locations ADD CONSTRAINT CK_Locations_Latitude CHECK (Latitude BETWEEN -90 AND 90);
ALTER TABLE dbo.Locations ADD CONSTRAINT CK_Locations_Longitude CHECK (Longitude BETWEEN -180 AND 180);
ALTER TABLE dbo.Locations ADD CONSTRAINT CK_Locations_ElevationM CHECK (ElevationM BETWEEN -450 AND 9000);
ALTER TABLE dbo.Users ADD CONSTRAINT CK_Users_Email CHECK (Email LIKE N'%_@_%._%');
ALTER TABLE dbo.Users ADD CONSTRAINT CK_Users_UserRole CHECK (UserRole IN (N'Admin',N'Analyst',N'Subscriber'));
ALTER TABLE dbo.WeatherStations ADD CONSTRAINT CK_WeatherStations_StationType CHECK (StationType IN (N'Surface',N'Automatic',N'Airport',N'Marine',N'Mountain'));
ALTER TABLE dbo.WeatherStations ADD CONSTRAINT CK_WeatherStations_StationStatus CHECK (StationStatus IN (N'Active',N'Inactive',N'Maintenance',N'Decommissioned'));
ALTER TABLE dbo.WeatherMeasurements ADD CONSTRAINT CK_WeatherMeasurements_TemperatureC CHECK (TemperatureC BETWEEN -90 AND 60);
ALTER TABLE dbo.WeatherMeasurements ADD CONSTRAINT CK_WeatherMeasurements_HumidityPct CHECK (HumidityPct BETWEEN 0 AND 100);
ALTER TABLE dbo.WeatherMeasurements ADD CONSTRAINT CK_WeatherMeasurements_PressureHPa CHECK (PressureHPa BETWEEN 850 AND 1090);
ALTER TABLE dbo.WeatherMeasurements ADD CONSTRAINT CK_WeatherMeasurements_WindSpeedKmh CHECK (WindSpeedKmh BETWEEN 0 AND 400);
ALTER TABLE dbo.WeatherMeasurements ADD CONSTRAINT CK_WeatherMeasurements_WindDirectionDeg CHECK (WindDirectionDeg BETWEEN 0 AND 360);
ALTER TABLE dbo.WeatherMeasurements ADD CONSTRAINT CK_WeatherMeasurements_RainfallMm CHECK (RainfallMm >= 0);
ALTER TABLE dbo.WeatherMeasurements ADD CONSTRAINT CK_WeatherMeasurements_VisibilityKm CHECK (VisibilityKm >= 0);
ALTER TABLE dbo.WeatherMeasurements ADD CONSTRAINT CK_WeatherMeasurements_UVIndex CHECK (UVIndex BETWEEN 0 AND 16);
ALTER TABLE dbo.DailyWeatherSummary ADD CONSTRAINT CK_DailyWeatherSummary_MinTempC CHECK (MinTempC BETWEEN -90 AND 60);
ALTER TABLE dbo.DailyWeatherSummary ADD CONSTRAINT CK_DailyWeatherSummary_MaxTempC CHECK (MaxTempC BETWEEN -90 AND 60);
ALTER TABLE dbo.DailyWeatherSummary ADD CONSTRAINT CK_DailyWeatherSummary_AvgTempC CHECK (AvgTempC BETWEEN -90 AND 60);
ALTER TABLE dbo.DailyWeatherSummary ADD CONSTRAINT CK_DailyWeatherSummary_TotalRainfallMm CHECK (TotalRainfallMm >= 0);
ALTER TABLE dbo.DailyWeatherSummary ADD CONSTRAINT CK_DailyWeatherSummary_AvgHumidityPct CHECK (AvgHumidityPct BETWEEN 0 AND 100);
ALTER TABLE dbo.DailyWeatherSummary ADD CONSTRAINT CK_DailyWeatherSummary_MaxWindSpeedKmh CHECK (MaxWindSpeedKmh BETWEEN 0 AND 400);
ALTER TABLE dbo.DailyWeatherSummary ADD CONSTRAINT CK_DailyWeatherSummary_MeasurementCount CHECK (MeasurementCount BETWEEN 1 AND 1440);
ALTER TABLE dbo.DailyWeatherSummary ADD CONSTRAINT CK_DailyWeatherSummary_TempOrder CHECK (MinTempC <= AvgTempC AND AvgTempC <= MaxTempC);
ALTER TABLE dbo.ClimateNormals ADD CONSTRAINT CK_ClimateNormals_MonthNumber CHECK (MonthNumber BETWEEN 1 AND 12);
ALTER TABLE dbo.ClimateNormals ADD CONSTRAINT CK_ClimateNormals_PeriodStartYear CHECK (PeriodStartYear >= 1850);
ALTER TABLE dbo.ClimateNormals ADD CONSTRAINT CK_ClimateNormals_PeriodEndYear CHECK (PeriodEndYear <= 2100);
ALTER TABLE dbo.ClimateNormals ADD CONSTRAINT CK_ClimateNormals_AvgTempC CHECK (AvgTempC BETWEEN -90 AND 60);
ALTER TABLE dbo.ClimateNormals ADD CONSTRAINT CK_ClimateNormals_AvgMaxTempC CHECK (AvgMaxTempC BETWEEN -90 AND 60);
ALTER TABLE dbo.ClimateNormals ADD CONSTRAINT CK_ClimateNormals_AvgMinTempC CHECK (AvgMinTempC BETWEEN -90 AND 60);
ALTER TABLE dbo.ClimateNormals ADD CONSTRAINT CK_ClimateNormals_AvgRainfallMm CHECK (AvgRainfallMm >= 0);
ALTER TABLE dbo.ClimateNormals ADD CONSTRAINT CK_ClimateNormals_AvgHumidityPct CHECK (AvgHumidityPct BETWEEN 0 AND 100);
ALTER TABLE dbo.ClimateNormals ADD CONSTRAINT CK_ClimateNormals_PeriodOrder CHECK (PeriodEndYear >= PeriodStartYear);
ALTER TABLE dbo.ClimateNormals ADD CONSTRAINT CK_ClimateNormals_TempOrder CHECK (AvgMinTempC <= AvgTempC AND AvgTempC <= AvgMaxTempC);
ALTER TABLE dbo.WeatherForecasts ADD CONSTRAINT CK_WeatherForecasts_PredictedMinTempC CHECK (PredictedMinTempC BETWEEN -90 AND 60);
ALTER TABLE dbo.WeatherForecasts ADD CONSTRAINT CK_WeatherForecasts_PredictedMaxTempC CHECK (PredictedMaxTempC BETWEEN -90 AND 60);
ALTER TABLE dbo.WeatherForecasts ADD CONSTRAINT CK_WeatherForecasts_PrecipProbabilityPct CHECK (PrecipProbabilityPct BETWEEN 0 AND 100);
ALTER TABLE dbo.WeatherForecasts ADD CONSTRAINT CK_WeatherForecasts_PredictedRainfallMm CHECK (PredictedRainfallMm >= 0);
ALTER TABLE dbo.WeatherForecasts ADD CONSTRAINT CK_WeatherForecasts_WeatherCondition CHECK (WeatherCondition IN (N'Clear',N'Partly Cloudy',N'Cloudy',N'Rain',N'Heavy Rain',N'Thunderstorm',N'Fog',N'Haze',N'Windy'));
ALTER TABLE dbo.WeatherForecasts ADD CONSTRAINT CK_WeatherForecasts_TempOrder CHECK (PredictedMinTempC <= PredictedMaxTempC);
ALTER TABLE dbo.WeatherForecasts ADD CONSTRAINT CK_WeatherForecasts_ForecastDate CHECK (ForecastDate >= CONVERT(DATE, IssuedAt));
ALTER TABLE dbo.WeatherAlerts ADD CONSTRAINT CK_WeatherAlerts_AlertType CHECK (AlertType IN (N'Heatwave',N'Cold Wave',N'Heavy Rainfall',N'Flood',N'Cyclone',N'Thunderstorm',N'Drought',N'High Wind'));
ALTER TABLE dbo.WeatherAlerts ADD CONSTRAINT CK_WeatherAlerts_Severity CHECK (Severity IN (N'Advisory',N'Watch',N'Warning',N'Emergency'));
ALTER TABLE dbo.WeatherAlerts ADD CONSTRAINT CK_WeatherAlerts_AlertStatus CHECK (AlertStatus IN (N'Active',N'Expired',N'Cancelled'));
ALTER TABLE dbo.WeatherAlerts ADD CONSTRAINT CK_WeatherAlerts_ExpiryAfterIssue CHECK (ExpiresAt > IssuedAt);
ALTER TABLE dbo.AlertSubscriptions ADD CONSTRAINT CK_AlertSubscriptions_MinimumSeverity CHECK (MinimumSeverity IN (N'Advisory',N'Watch',N'Warning',N'Emergency'));
ALTER TABLE dbo.AlertSubscriptions ADD CONSTRAINT CK_AlertSubscriptions_NotificationChannel CHECK (NotificationChannel IN (N'Email',N'SMS',N'Push'));
GO

/* ---------- FOREIGN KEY constraints ---------- */
ALTER TABLE dbo.WeatherStations ADD CONSTRAINT FK_WeatherStations_Locations FOREIGN KEY (LocationID)
    REFERENCES dbo.Locations (LocationID) ON DELETE NO ACTION ON UPDATE NO ACTION;
ALTER TABLE dbo.WeatherStations ADD CONSTRAINT FK_WeatherStations_DataSources FOREIGN KEY (SourceID)
    REFERENCES dbo.DataSources (SourceID) ON DELETE NO ACTION ON UPDATE NO ACTION;
ALTER TABLE dbo.WeatherMeasurements ADD CONSTRAINT FK_WeatherMeasurements_WeatherStations FOREIGN KEY (StationID)
    REFERENCES dbo.WeatherStations (StationID) ON DELETE NO ACTION ON UPDATE NO ACTION;
ALTER TABLE dbo.DailyWeatherSummary ADD CONSTRAINT FK_DailyWeatherSummary_WeatherStations FOREIGN KEY (StationID)
    REFERENCES dbo.WeatherStations (StationID) ON DELETE NO ACTION ON UPDATE NO ACTION;
ALTER TABLE dbo.ClimateNormals ADD CONSTRAINT FK_ClimateNormals_Locations FOREIGN KEY (LocationID)
    REFERENCES dbo.Locations (LocationID) ON DELETE NO ACTION ON UPDATE NO ACTION;
ALTER TABLE dbo.ClimateNormals ADD CONSTRAINT FK_ClimateNormals_DataSources FOREIGN KEY (SourceID)
    REFERENCES dbo.DataSources (SourceID) ON DELETE NO ACTION ON UPDATE NO ACTION;
ALTER TABLE dbo.WeatherForecasts ADD CONSTRAINT FK_WeatherForecasts_Locations FOREIGN KEY (LocationID)
    REFERENCES dbo.Locations (LocationID) ON DELETE NO ACTION ON UPDATE NO ACTION;
ALTER TABLE dbo.WeatherForecasts ADD CONSTRAINT FK_WeatherForecasts_DataSources FOREIGN KEY (SourceID)
    REFERENCES dbo.DataSources (SourceID) ON DELETE NO ACTION ON UPDATE NO ACTION;
ALTER TABLE dbo.WeatherAlerts ADD CONSTRAINT FK_WeatherAlerts_Locations FOREIGN KEY (LocationID)
    REFERENCES dbo.Locations (LocationID) ON DELETE NO ACTION ON UPDATE NO ACTION;
ALTER TABLE dbo.AlertSubscriptions ADD CONSTRAINT FK_AlertSubscriptions_Users FOREIGN KEY (UserID)
    REFERENCES dbo.Users (UserID) ON DELETE CASCADE ON UPDATE NO ACTION;
ALTER TABLE dbo.AlertSubscriptions ADD CONSTRAINT FK_AlertSubscriptions_Locations FOREIGN KEY (LocationID)
    REFERENCES dbo.Locations (LocationID) ON DELETE NO ACTION ON UPDATE NO ACTION;
GO

-- Quick check: lists every constraint by type
SELECT t.name AS TableName, o.type_desc AS ConstraintType, COUNT(*) AS ConstraintCount
FROM sys.objects AS o
INNER JOIN sys.tables AS t ON t.object_id = o.parent_object_id
WHERE o.type IN ('PK','UQ','D','C','F')
GROUP BY t.name, o.type_desc
ORDER BY t.name, o.type_desc;
GO
