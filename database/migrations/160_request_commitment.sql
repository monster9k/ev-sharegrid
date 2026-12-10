-- Ticket 16 (EV-T11, D-03): cam kết năng lượng khi người dùng xác nhận lịch.
-- committed_kwh = kWh của lịch hiện hành trong các slot kết thúc trước commit_until;
-- commit_until = departure_time − 15 phút (biên). NULL khi chưa xác nhận.
-- Cam kết là ưu tiên mềm (không ràng buộc cứng trong solver); lượt tối ưu làm giảm
-- phần điện dưới cam kết sinh notification khẩn COMMITMENT_BROKEN.
-- Đồng bộ với schema_19_tables.sql; chạy lại được trên DB mới đã có thay đổi.

ALTER TABLE charging_request ADD COLUMN IF NOT EXISTS committed_kwh NUMERIC(14,6);
ALTER TABLE charging_request ADD COLUMN IF NOT EXISTS commit_until TIMESTAMPTZ;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint WHERE conname = 'chk_request_commitment'
    ) THEN
        ALTER TABLE charging_request ADD CONSTRAINT chk_request_commitment CHECK (
            (committed_kwh IS NULL AND commit_until IS NULL)
            OR (committed_kwh >= 0 AND commit_until IS NOT NULL)
        );
    END IF;
END $$;
