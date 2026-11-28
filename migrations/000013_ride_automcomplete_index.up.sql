CREATE INDEX IF NOT EXISTS idx_rides_auto_complete
ON rides (updated_at)
WHERE ride_status = 'KEY_RETURNED';