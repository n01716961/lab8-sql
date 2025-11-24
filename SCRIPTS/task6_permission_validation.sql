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



