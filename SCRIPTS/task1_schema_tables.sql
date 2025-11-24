USE AdventureWorks2019;
GO
---------------------------------------------------------
-- TASK 1 — CREATE SCHEMA
---------------------------------------------------------
IF NOT EXISTS (SELECT * FROM sys.schemas WHERE name = 'IoT')
    EXEC('CREATE SCHEMA IoT AUTHORIZATION dbo');
GO

---------------------------------------------------------
-- TASK 1 — CREATE TABLES
---------------------------------------------------------

-- IoT.Device
IF OBJECT_ID('IoT.Device') IS NOT NULL DROP TABLE IoT.Device;
CREATE TABLE IoT.Device (
    DeviceID INT IDENTITY PRIMARY KEY,
    SerialNumber VARCHAR(50) NOT NULL UNIQUE,
    DeviceType VARCHAR(50) NOT NULL,
    FirmwareVersion VARCHAR(20),
    RegistrationDate DATETIME DEFAULT GETDATE(),
    LastHeartbeat DATETIME,
    Status VARCHAR(20) DEFAULT 'Active'
);
GO

-- IoT.Telemetry
IF OBJECT_ID('IoT.Telemetry') IS NOT NULL DROP TABLE IoT.Telemetry;
CREATE TABLE IoT.Telemetry (
    TelemetryID INT IDENTITY PRIMARY KEY,
    DeviceID INT NOT NULL REFERENCES IoT.Device(DeviceID),
    Timestamp DATETIME DEFAULT GETDATE(),
    Speed FLOAT,
    Cadence FLOAT,
    Temperature FLOAT,
    BatteryLevel FLOAT,
    GPSLatitude FLOAT,
    GPSLongitude FLOAT
);
GO

-- IoT.DeviceHealth
IF OBJECT_ID('IoT.DeviceHealth') IS NOT NULL DROP TABLE IoT.DeviceHealth;
CREATE TABLE IoT.DeviceHealth (
    HealthID INT IDENTITY PRIMARY KEY,
    DeviceID INT NOT NULL REFERENCES IoT.Device(DeviceID),
    Timestamp DATETIME DEFAULT GETDATE(),
    IsHealthy BIT,
    TemperatureStatus VARCHAR(20),
    BatteryStatus VARCHAR(20),
    VibrationStatus VARCHAR(20)
);
GO

-- IoT.Alert
IF OBJECT_ID('IoT.Alert') IS NOT NULL DROP TABLE IoT.Alert;
CREATE TABLE IoT.Alert (
    AlertID INT IDENTITY PRIMARY KEY,
    DeviceID INT NOT NULL REFERENCES IoT.Device(DeviceID),
    Timestamp DATETIME DEFAULT GETDATE(),
    AlertType VARCHAR(50),
    Severity VARCHAR(20),
    Description VARCHAR(255)
);
GO

-- IoT.TelemetryErrorLog
IF OBJECT_ID('IoT.TelemetryErrorLog') IS NOT NULL DROP TABLE IoT.TelemetryErrorLog;
CREATE TABLE IoT.TelemetryErrorLog (
    ErrorID INT IDENTITY PRIMARY KEY,
    DeviceID INT NULL,
    Timestamp DATETIME DEFAULT GETDATE(),
    ErrorMessage VARCHAR(255),
    ErrorStep VARCHAR(255),
    RawPayload NVARCHAR(MAX)
);
GO

-- IoT.TelemetryAudit
IF OBJECT_ID('IoT.TelemetryAudit') IS NOT NULL DROP TABLE IoT.TelemetryAudit;
CREATE TABLE IoT.TelemetryAudit (
    AuditID INT IDENTITY PRIMARY KEY,
    DeviceID INT NOT NULL,
    Timestamp DATETIME DEFAULT GETDATE(),
    ProcessingDuration INT,
    RecordsInserted INT,
    Status VARCHAR(20)
);
GO

-- IoT.MaintenanceLog (needed for roles)
IF OBJECT_ID('IoT.MaintenanceLog') IS NOT NULL DROP TABLE IoT.MaintenanceLog;
CREATE TABLE IoT.MaintenanceLog (
    LogID INT IDENTITY PRIMARY KEY,
    DeviceID INT,
    Notes VARCHAR(255),
    CreatedAt DATETIME DEFAULT GETDATE()
);


--test
SELECT *
FROM sys.tables
WHERE schema_id = SCHEMA_ID('IoT');

