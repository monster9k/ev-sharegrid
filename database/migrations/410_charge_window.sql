ALTER TABLE charging_request ADD COLUMN IF NOT EXISTS option_kind TEXT;
ALTER TABLE charging_request ADD COLUMN IF NOT EXISTS charge_window_start TIMESTAMPTZ;
ALTER TABLE charging_request ADD COLUMN IF NOT EXISTS charge_window_end TIMESTAMPTZ;
ALTER TABLE charging_request ADD COLUMN IF NOT EXISTS window_locked BOOLEAN NOT NULL DEFAULT FALSE;
ALTER TABLE charging_request ADD COLUMN IF NOT EXISTS ai_recommended_cost_vnd NUMERIC(14,2);

ALTER TABLE charging_request DROP CONSTRAINT IF EXISTS chk_request_option_kind;
ALTER TABLE charging_request ADD CONSTRAINT chk_request_option_kind
    CHECK (option_kind IS NULL OR option_kind IN ('AI_RECOMMENDED', 'CHARGE_NOW', 'EARLIEST_FINISH', 'CUSTOM'));

ALTER TABLE charging_request DROP CONSTRAINT IF EXISTS chk_request_charge_window;
ALTER TABLE charging_request ADD CONSTRAINT chk_request_charge_window
    CHECK (
        (charge_window_start IS NULL AND charge_window_end IS NULL)
        OR (
            charge_window_start IS NOT NULL
            AND charge_window_end IS NOT NULL
            AND charge_window_start < charge_window_end
            AND charge_window_start >= arrival_time
            AND charge_window_end <= departure_time
            AND mod(extract(epoch FROM charge_window_start), 900) = 0
            AND mod(extract(epoch FROM charge_window_end), 900) = 0
        )
    );

ALTER TABLE charging_request DROP CONSTRAINT IF EXISTS chk_request_ai_recommended_cost;
ALTER TABLE charging_request ADD CONSTRAINT chk_request_ai_recommended_cost
    CHECK (ai_recommended_cost_vnd IS NULL OR ai_recommended_cost_vnd >= 0);
