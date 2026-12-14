CREATE INDEX IF NOT EXISTS idx_vehicle_user_active ON vehicle (user_id) WHERE archived_at IS NULL;
CREATE INDEX IF NOT EXISTS idx_app_user_email_lower ON app_user (lower(email));
