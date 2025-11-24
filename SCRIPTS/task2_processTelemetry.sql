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
 