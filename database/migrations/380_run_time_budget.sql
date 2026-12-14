ALTER TABLE optimization_run ADD COLUMN IF NOT EXISTS time_budget_ms INT;
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'optimization_run_time_budget_ms_check') THEN
        ALTER TABLE optimization_run ADD CONSTRAINT optimization_run_time_budget_ms_check
            CHECK (time_budget_ms IS NULL OR time_budget_ms > 0);
    END IF;
END $$;
