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
