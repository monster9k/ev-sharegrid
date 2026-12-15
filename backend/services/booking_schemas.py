from datetime import datetime
from typing import Literal, Optional

from pydantic import BaseModel, Field, model_validator


OptionKindLiteral = Literal["AI_RECOMMENDED", "CHARGE_NOW", "EARLIEST_FINISH", "CUSTOM"]


class BookingRequestSchema(BaseModel):
    user_id: int
    vehicle_id: int
    station_id: int
    arrival_time: datetime
    departure_time: datetime
    soc_now: float = Field(ge=0, lt=100)
    soc_target: float = Field(gt=0, le=100)
    idempotency_key: str = Field(min_length=1, max_length=100)
    # Tùy chọn "Làm tròn theo giờ" (EV-N06): khối sạc bắt đầu lúc :00, dài bội số 1 giờ.
    hourly_rounding: bool = False
    quote_id: Optional[str] = None
    option_kind: Optional[OptionKindLiteral] = None
    custom_start: Optional[datetime] = None

    @model_validator(mode="after")
    def validate_booking(self):
        if self.soc_now >= self.soc_target:
            raise ValueError("Mức pin hiện tại phải nhỏ hơn mức pin mục tiêu")
        if self.arrival_time.tzinfo is None or self.departure_time.tzinfo is None:
            raise ValueError("Giờ đến và giờ rời phải kèm múi giờ")
        if self.departure_time <= self.arrival_time:
            raise ValueError("Giờ rời phải sau giờ đến")
        if self.quote_id is not None and self.option_kind is None:
            raise ValueError("Cần chọn phương án sạc khi đặt theo báo giá")
        if self.option_kind is not None and not self.quote_id:
            raise ValueError("Cần kèm mã báo giá khi chọn phương án sạc")
        if self.custom_start is not None and self.custom_start.tzinfo is None:
            raise ValueError("Giờ tự chọn phải kèm múi giờ")
        return self


class QuoteRequestSchema(BaseModel):
    user_id: Optional[int] = None
    vehicle_id: int
    station_id: int
    arrival_time: datetime
    departure_time: datetime
    soc_now: float = Field(ge=0, lt=100)
    soc_target: float = Field(gt=0, le=100)
    hourly_rounding: bool = False
    custom_start: Optional[datetime] = None
    exclude_request_id: Optional[int] = None

    @model_validator(mode="after")
    def validate_quote(self):
        if self.soc_now >= self.soc_target:
            raise ValueError("Mức pin hiện tại phải nhỏ hơn mức pin mục tiêu")
        if self.arrival_time.tzinfo is None or self.departure_time.tzinfo is None:
            raise ValueError("Giờ đến và giờ rời phải kèm múi giờ")
        if self.departure_time <= self.arrival_time:
            raise ValueError("Giờ rời phải sau giờ đến")
        if self.custom_start is not None and self.custom_start.tzinfo is None:
            raise ValueError("Giờ tự chọn phải kèm múi giờ")
        return self


class WalkInSchema(BaseModel):
    """Walk-in (quét QR tại trạm): như đặt lịch nhưng giờ đến là lúc gửi, do server đặt."""

    user_id: int
    vehicle_id: int
    station_id: int
    departure_time: datetime
    soc_now: float = Field(ge=0, lt=100)
    soc_target: float = Field(gt=0, le=100)
    idempotency_key: str = Field(min_length=1, max_length=100)

    @model_validator(mode="after")
    def validate_walk_in(self):
        if self.soc_now >= self.soc_target:
            raise ValueError("Mức pin hiện tại phải nhỏ hơn mức pin mục tiêu")
        if self.departure_time.tzinfo is None:
            raise ValueError("Giờ rời phải kèm múi giờ")
        return self
