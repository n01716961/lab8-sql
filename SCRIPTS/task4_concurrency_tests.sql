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


