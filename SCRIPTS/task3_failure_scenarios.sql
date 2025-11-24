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
