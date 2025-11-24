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



---task2
---------------------------------------------------------
-- TASK 2 — STORED PROCEDURE: ProcessTelemetry
---------------------------------------------------------
CREATE OR ALTER PROCEDURE IoT.ProcessTelemetry
    @DeviceID INT,
    @Speed FLOAT,
    @Cadence FLOAT,
    @Temperature FLOAT,
    @BatteryLevel FLOAT,
    @Latitude FLOAT,
    @Longitude FLOAT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @StartTime DATETIME = GETDATE();
    DECLARE @Records INT = 0;

    BEGIN TRY
        BEGIN TRANSACTION;

        -- 1. Check Device Valid
        IF NOT EXISTS (SELECT 1 FROM IoT.Device WHERE DeviceID = @DeviceID)
            THROW 51000, 'Invalid DeviceID', 1;

        -- 2. Validate Inputs
        IF @Temperature < -50 OR @Temperature > 150
            THROW 51001, 'Temperature out of range', 1;

        IF @BatteryLevel < 0 OR @BatteryLevel > 100
            THROW 51002, 'Battery level invalid', 1;

        IF @Latitude IS NULL OR @Longitude IS NULL
            THROW 51003, 'GPS coordinates missing', 1;

        -- 3. Insert Telemetry
        INSERT INTO IoT.Telemetry
        (DeviceID, Speed, Cadence, Temperature, BatteryLevel, GPSLatitude, GPSLongitude)
        VALUES
        (@DeviceID, @Speed, @Cadence, @Temperature, @BatteryLevel, @Latitude, @Longitude);

        SET @Records += 1;

        -- 4. Update Heartbeat
        UPDATE IoT.Device
        SET LastHeartbeat = GETDATE()
        WHERE DeviceID = @DeviceID;

        -- 5. Health Summary
        DECLARE @TempStatus VARCHAR(20) =
            CASE WHEN @Temperature > 100 THEN 'High'
                 WHEN @Temperature < 0 THEN 'Low'
                 ELSE 'Normal' END;

        DECLARE @BattStatus VARCHAR(20) =
            CASE WHEN @BatteryLevel < 20 THEN 'Low'
                 ELSE 'Normal' END;

        INSERT INTO IoT.DeviceHealth
        (DeviceID, IsHealthy, TemperatureStatus, BatteryStatus, VibrationStatus)
        VALUES
        (@DeviceID, 1, @TempStatus, @BattStatus, 'Normal');

        SET @Records += 1;

        -- 6. Alerts
        IF @BatteryLevel < 20
            INSERT INTO IoT.Alert (DeviceID, AlertType, Severity, Description)
            VALUES (@DeviceID, 'Low Battery', 'Medium', 'Battery below 20%');

        IF @Temperature > 100
            INSERT INTO IoT.Alert (DeviceID, AlertType, Severity, Description)
            VALUES (@DeviceID, 'High Temperature', 'High', 'Temperature above 100C');

        -- 7. Audit Log
        INSERT INTO IoT.TelemetryAudit
        (DeviceID, ProcessingDuration, RecordsInserted, Status)
        VALUES
        (@DeviceID, DATEDIFF(MILLISECOND, @StartTime, GETDATE()), @Records, 'Success');

        COMMIT TRANSACTION;
    END TRY

    BEGIN CATCH
        ROLLBACK TRANSACTION;

        INSERT INTO IoT.TelemetryErrorLog
        (DeviceID, ErrorMessage, ErrorStep, RawPayload)
        VALUES
        (@DeviceID, ERROR_MESSAGE(), ERROR_PROCEDURE(),
         CONCAT('Speed=',@Speed,'; Temp=',@Temperature,'; Batt=',@BatteryLevel));

        THROW;
    END CATCH
END;
GO

--test

GO

USE AdventureWorks2019;
GO

SELECT * FROM sys.procedures
WHERE name = 'ProcessTelemetry';


--test
EXEC sp_helptext 'IoT.ProcessTelemetry';
 


 ------task3--------------

 EXEC IoT.ProcessTelemetry
    @DeviceID = 9999,       -- invalid
    @Speed = 20,
    @Cadence = 80,
    @Temperature = 30,
    @BatteryLevel = 50,
    @Latitude = 43.7,
    @Longitude = -79.4;

    --check error log
    SELECT * FROM IoT.TelemetryErrorLog ORDER BY ErrorID DESC;

    ---check no data is inserted
    SELECT * FROM IoT.Telemetry;
SELECT * FROM IoT.DeviceHealth;
SELECT * FROM IoT.Alert;
SELECT * FROM IoT.TelemetryAudit;

--test
SELECT * FROM IoT.Telemetry;
SELECT * FROM IoT.DeviceHealth;
SELECT * FROM IoT.Alert;
SELECT * FROM IoT.TelemetryAudit;


-------task4----------

---------1.Concurrent Updates to IoT.Device(WINDOW A)------
USE AdventureWorks2019;
BEGIN TRAN;
UPDATE IoT.Device
SET Status = 'Maintenance'
WHERE DeviceID = 1;

-- leave it open (do NOT commit yet)
  
  ----(WINDOW B)--
UPDATE IoT.Device
SET Status = 'Active'
WHERE DeviceID = 1;


-----TEST 2: Long-running update blocks telemetry ingestion---
----(Window A)---
BEGIN TRAN;
UPDATE IoT.Device
SET FirmwareVersion = 'FW-LONG'
WHERE DeviceID = 1;

---Window B)-----
EXEC IoT.ProcessTelemetry
    @DeviceID = 1,
    @Speed = 20,
    @Cadence = 80,
    @Temperature = 30,
    @BatteryLevel = 60,
    @Latitude = 43.7,
    @Longitude = -79.4;

    -------TEST 3:Read IoT.Telemetry under default READ COMMITTED---
    ----WINDOW A (inserting uncommitted telemetry)---
     BEGIN TRAN;

INSERT INTO IoT.Telemetry
(DeviceID, Speed, Cadence, Temperature, BatteryLevel, GPSLatitude, GPSLongitude)
VALUES
(1, 12, 60, 30, 50, 43.7, -79.4);

-- Do NOT commit yet


---
COMMIT TRAN;


---Window B: Default isolation level-----
SELECT * FROM IoT.Telemetry WHERE DeviceID = 1;


---TASK 5 — Role-Based IoT Access Control---
---step1:Create Logins (Server-Level)---
CREATE LOGIN IoTDeviceAgentLogin WITH PASSWORD = 'Password123!';
CREATE LOGIN TelemetryIngestionLogin WITH PASSWORD = 'Password123!';
CREATE LOGIN IoTAnalystLogin WITH PASSWORD = 'Password123!';
CREATE LOGIN IoTFieldTechLogin WITH PASSWORD = 'Password123!';
CREATE LOGIN SecurityOfficerLogin WITH PASSWORD = 'Password123!';
GO

---STEP 2 — Create Database Users (AdventureWorks2019)---
USE AdventureWorks2019;
GO

CREATE USER IoTDeviceAgentUser FOR LOGIN IoTDeviceAgentLogin;
CREATE USER TelemetryIngestionUser FOR LOGIN TelemetryIngestionLogin;
CREATE USER IoTAnalystUser FOR LOGIN IoTAnalystLogin;
CREATE USER IoTFieldTechUser FOR LOGIN IoTFieldTechLogin;
CREATE USER SecurityOfficerUser FOR LOGIN SecurityOfficerLogin;
GO

---STEP 3 — Create Roles--
CREATE ROLE IoTDeviceAgent;
CREATE ROLE TelemetryIngestionService;
CREATE ROLE IoTAnalyst;
CREATE ROLE IoTFieldTechnician;
CREATE ROLE SecurityComplianceOfficer;
GO

---STEP 4 — Add Users to Roles---
EXEC sp_addrolemember 'IoTDeviceAgent', 'IoTDeviceAgentUser';
EXEC sp_addrolemember 'TelemetryIngestionService', 'TelemetryIngestionUser';
EXEC sp_addrolemember 'IoTAnalyst', 'IoTAnalystUser';
EXEC sp_addrolemember 'IoTFieldTechnician', 'IoTFieldTechUser';
EXEC sp_addrolemember 'SecurityComplianceOfficer', 'SecurityOfficerUser';
GO


---STEP 5 — Assign Permissions Role-by-Role---
-----ROLE 1 — IoTDeviceAgent---
GRANT INSERT, UPDATE ON IoT.Device TO IoTDeviceAgent;

DENY INSERT, UPDATE ON IoT.Telemetry TO IoTDeviceAgent;
DENY INSERT, UPDATE ON IoT.DeviceHealth TO IoTDeviceAgent;
DENY INSERT, UPDATE ON IoT.Alert TO IoTDeviceAgent;

-- DeviceOwner table might not exist, but include it if your instructor expects it
-- DENY SELECT ON IoT.DeviceOwner TO IoTDeviceAgent;
GO

----ROLE 2 — TelemetryIngestionService--
GRANT INSERT ON IoT.Telemetry TO TelemetryIngestionService;
GRANT INSERT ON IoT.DeviceHealth TO TelemetryIngestionService;
GRANT UPDATE ON IoT.Device(LastHeartbeat) TO TelemetryIngestionService;

DENY UPDATE ON IoT.Device TO TelemetryIngestionService;  -- block metadata changes
GO

---ROLE 3 — IoTAnalyst--
GRANT SELECT ON IoT.Telemetry TO IoTAnalyst;
GRANT SELECT ON IoT.DeviceHealth TO IoTAnalyst;

DENY INSERT, UPDATE, DELETE ON IoT.Telemetry TO IoTAnalyst;
DENY INSERT, UPDATE, DELETE ON IoT.DeviceHealth TO IoTAnalyst;
DENY INSERT, UPDATE, DELETE ON IoT.Device TO IoTAnalyst;
GO


---ROLE 4 — IoTFieldTechnician--
GRANT INSERT, UPDATE ON IoT.MaintenanceLog TO IoTFieldTechnician;

-- DENY SELECT ON IoT.DeviceOwner TO IoTFieldTechnician;  -- only if table exists
GO

---ROLE 5 — SecurityComplianceOfficer--
GRANT SELECT ON IoT.Device TO SecurityComplianceOfficer;
GRANT SELECT ON IoT.Telemetry TO SecurityComplianceOfficer;

-- If DeviceOwner table exists:
-- GRANT SELECT ON IoT.DeviceOwner TO SecurityComplianceOfficer;

DENY INSERT, UPDATE, DELETE ON SCHEMA::IoT TO SecurityComplianceOfficer;
GO

----test
-- TASK 5 FULL VERIFICATION TABLE
SELECT 
    dp2.name AS RoleOrUser,
    dp1.name AS MemberName,
    perm.permission_name AS Permission,
    perm.state_desc AS State,
    obj.name AS ObjectName,
    obj.type_desc AS ObjectType
FROM sys.database_role_members drm
FULL JOIN sys.database_principals dp1 
    ON drm.member_principal_id = dp1.principal_id
FULL JOIN sys.database_principals dp2
    ON drm.role_principal_id = dp2.principal_id
LEFT JOIN sys.database_permissions perm
    ON perm.grantee_principal_id = dp1.principal_id
LEFT JOIN sys.objects obj
    ON perm.major_id = obj.object_id
WHERE dp1.name LIKE 'IoT%' OR dp2.name LIKE 'IoT%'
ORDER BY dp2.name, dp1.name, ObjectName;



---- TASK 6 — PERMISSION VALIDATION ---

---Check they can UPDATE IoT.Device---
PRINT 'TEST 1A — IoTDeviceAgent CAN update Device';
EXECUTE AS USER = 'IoTDeviceAgentUser';

UPDATE IoT.Device
SET Status = 'UpdatedByAgent'
WHERE DeviceID = 1;

REVERT;


---Check they CANNOT INSERT into IoT.Telemetry (denied)---
PRINT 'TEST 1B — IoTDeviceAgent CANNOT insert Telemetry';
EXECUTE AS USER = 'IoTDeviceAgentUser';

INSERT INTO IoT.Telemetry (DeviceID, Speed, Cadence, Temperature, BatteryLevel, GPSLatitude, GPSLongitude)
VALUES (1, 30, 80, 25, 60, 43.7, -79.4);

REVERT;


----STEP 2 – Test TelemetryIngestionUser--
PRINT 'TEST 2A — TelemetryIngestionUser CAN insert Telemetry';
EXECUTE AS USER = 'TelemetryIngestionUser';

INSERT INTO IoT.Telemetry (DeviceID, Speed, Cadence, Temperature, BatteryLevel, GPSLatitude, GPSLongitude)
VALUES (1, 15, 70, 23, 75, 43.7, -79.3);

REVERT;
---2B. Check they CANNOT UPDATE IoT.Device metadata (denied)
PRINT 'TEST 2B — TelemetryIngestionUser CANNOT update Device metadata';
EXECUTE AS USER = 'TelemetryIngestionUser';

UPDATE IoT.Device
SET DeviceType = 'BadChange'
WHERE DeviceID = 1;

REVERT;


---STEP 3 – Test IoTAnalystUser--
----3A. Check they can SELECT Telemetry / DeviceHealth (allowed)---
PRINT 'TEST 3A — IoTAnalyst CAN SELECT';
EXECUTE AS USER = 'IoTAnalystUser';

SELECT TOP 5 * FROM IoT.Telemetry;
SELECT TOP 5 * FROM IoT.DeviceHealth;

REVERT;
----3B. Check they CANNOT INSERT (denied)--
PRINT 'TEST 3B — IoTAnalyst CANNOT insert into DeviceHealth';
EXECUTE AS USER = 'IoTAnalystUser';

INSERT INTO IoT.DeviceHealth (DeviceID, IsHealthy)
VALUES (1, 1);

REVERT;


------STEP 4 – Test IoTFieldTechUser
-----4A. Check they can INSERT into IoT.MaintenanceLog (allowed)

PRINT 'TEST 4A — IoTFieldTech CAN insert into MaintenanceLog';
EXECUTE AS USER = 'IoTFieldTechUser';

INSERT INTO IoT.MaintenanceLog (DeviceID, Notes)
VALUES (1, 'Test maintenance done by field tech');

REVERT;
---4B. Check they CANNOT see IoT.DeviceOwner (denied – only if table exists)
PRINT 'TEST 4B — IoTFieldTech CANNOT view DeviceOwner';
EXECUTE AS USER = 'IoTFieldTechUser';

SELECT * FROM IoT.DeviceOwner;

REVERT;



----STEP 5 – Test SecurityOfficerUser------
----5A. Check they can SELECT from IoT tables (allowed)------
PRINT 'TEST 5A — SecurityOfficerUser CAN SELECT Device and Telemetry';
EXECUTE AS USER = 'SecurityOfficerUser';

SELECT TOP 5 * FROM IoT.Device;
SELECT TOP 5 * FROM IoT.Telemetry;

REVERT;
----5B. Check they CANNOT UPDATE IoT.Device (denied)
PRINT 'TEST 5B — SecurityOfficerUser CANNOT update Device';
EXECUTE AS USER = 'SecurityOfficerUser';

UPDATE IoT.Device
SET Status = 'IllegalChangeByOfficer'
WHERE DeviceID = 1;

REVERT;


-----------TEST-----------


USE AdventureWorks2019;
GO

----------------------------------------------------------
-- 1️⃣ CHECK THAT ALL TASK 5 LOGINS EXIST
----------------------------------------------------------
PRINT '---- CHECKING SERVER LOGINS ----';

SELECT name AS LoginName, type_desc
FROM sys.server_principals
WHERE name IN (
    'IoTDeviceAgentLogin',
    'TelemetryIngestionLogin',
    'IoTAnalystLogin',
    'IoTFieldTechLogin',
    'SecurityOfficerLogin'
);


----------------------------------------------------------
-- 2️⃣ CHECK THAT ALL DATABASE USERS EXIST
----------------------------------------------------------
PRINT '---- CHECKING DATABASE USERS ----';

SELECT name AS UserName, type_desc
FROM sys.database_principals
WHERE name IN (
    'IoTDeviceAgentUser',
    'TelemetryIngestionUser',
    'IoTAnalystUser',
    'IoTFieldTechUser',
    'SecurityOfficerUser'
);


----------------------------------------------------------
-- 3️⃣ CHECK THAT ALL ROLES EXIST
----------------------------------------------------------
PRINT '---- CHECKING ROLES ----';

SELECT name AS RoleName, type_desc
FROM sys.database_principals
WHERE name IN (
    'IoTDeviceAgent',
    'TelemetryIngestionService',
    'IoTAnalyst',
    'IoTFieldTechnician',
    'SecurityComplianceOfficer'
);


----------------------------------------------------------
-- 4️⃣ CHECK ROLE MEMBERSHIP (user → role mapping)
----------------------------------------------------------
PRINT '---- CHECKING ROLE MEMBERSHIP ----';

SELECT 
    dpUser.name AS UserName,
    dpRole.name AS RoleName
FROM sys.database_role_members drm
JOIN sys.database_principals dpUser ON dpUser.principal_id = drm.member_principal_id
JOIN sys.database_principals dpRole ON dpRole.principal_id = drm.role_principal_id
WHERE dpUser.name LIKE 'IoT%';


----------------------------------------------------------
-- 5️⃣ CHECK ALL PERMISSIONS FOR ALL IoT ROLES/USERS
----------------------------------------------------------
PRINT '---- CHECKING PERMISSIONS ----';

SELECT  
    prin.name AS PrincipalName,
    perm.permission_name AS Permission,
    perm.state_desc AS State,
    obj.name AS ObjectName
FROM sys.database_permissions perm
JOIN sys.database_principals prin 
    ON perm.grantee_principal_id = prin.principal_id
LEFT JOIN sys.objects obj 
    ON perm.major_id = obj.object_id
WHERE prin.name LIKE 'IoT%'
ORDER BY prin.name, obj.name, perm.permission_name;


----------------------------------------------------------
-- 6️⃣ CHECK THAT ALL IoT TABLES EXIST
----------------------------------------------------------
PRINT '---- CHECKING IoT TABLES EXIST ----';

SELECT name AS TableName
FROM sys.tables
WHERE schema_id = SCHEMA_ID('IoT')
ORDER BY name;




