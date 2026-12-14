DELETE FROM charging_station s
WHERE s.station_id IN (81, 103, 104, 105, 106, 107)
  AND s.province IN ('Cần Thơ', 'Hải Phòng')
  AND s.status <> 'ACTIVE'
  AND NOT EXISTS (SELECT 1 FROM charging_request r WHERE r.station_id = s.station_id);

UPDATE charging_station
SET station_power_kw = 1000
WHERE station_id IN (2, 3, 5, 6, 7, 8, 9, 11, 13, 14, 17)
  AND station_power_kw > 1000
  AND field_sources->>'station_power_kw' = 'ASSUMED';
