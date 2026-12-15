ALTER TABLE charging_session ADD COLUMN IF NOT EXISTS idle_minutes INT NOT NULL DEFAULT 0;
ALTER TABLE charging_session ADD COLUMN IF NOT EXISTS idle_fee_vnd NUMERIC(14,2) NOT NULL DEFAULT 0;

ALTER TABLE charging_session DROP CONSTRAINT IF EXISTS chk_session_idle_non_negative;
ALTER TABLE charging_session ADD CONSTRAINT chk_session_idle_non_negative
    CHECK (idle_minutes >= 0 AND idle_fee_vnd >= 0);
