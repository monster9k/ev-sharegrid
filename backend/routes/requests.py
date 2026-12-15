from datetime import date as date_type, datetime
from typing import Optional

from fastapi import APIRouter, Depends, Query
from fastapi.encoders import jsonable_encoder
from fastapi.responses import JSONResponse

from backend.ai_contract import check_booking_feasibility
from backend.auth import AuthUser, require_roles
from backend.clock import VN_TZ
from backend.errors import api_error
from backend.services import booking, catalog, quote, request_view
from backend.services.booking_schemas import BookingRequestSchema, QuoteRequestSchema, WalkInSchema
from backend.services.catalog import ConnectorFilter, VehicleTypeFilter

router = APIRouter(prefix="/api/v1", tags=["User Requests & Stations"])


def _booking_response(request_id: int, job_id: int, feasibility: dict | None = None) -> JSONResponse:
    return JSONResponse(
        status_code=202,
        content={"request_id": request_id, "job_id": job_id, "status": "QUEUED", "feasibility": feasibility},
    )


@router.get("/vehicle-models")
def get_vehicle_models():
    return catalog.list_vehicle_models()


@router.get("/tariffs")
def get_tariffs(
    cluster_id: Optional[int] = Query(default=None, gt=0),
    date: Optional[date_type] = None,
):
    return catalog.tariff_day(cluster_id, date)


@router.get("/stations")
def get_stations(
    lat: Optional[float] = None,
    lng: Optional[float] = None,
    radius_km: float = Query(default=25.0, gt=0),
    connector_type: Optional[ConnectorFilter] = None,
    vehicle_type: Optional[VehicleTypeFilter] = None,
):
    return catalog.search_stations(lat, lng, radius_km, connector_type, vehicle_type)


@router.get("/stations/{station_id}")
def get_station_detail(station_id: int):
    return catalog.station_detail(station_id)


@router.post("/requests/quote")
def quote_booking_options(
    req: QuoteRequestSchema,
    user: AuthUser = Depends(require_roles("USER")),
):
    return quote.build_quote(req, user)


@router.post("/requests", status_code=202)
def create_booking_request(
    req: BookingRequestSchema,
    user: AuthUser = Depends(require_roles("USER")),
):
    request_id, cluster_id, job_id, _walk_in = booking.submit_booking(req, booking.booking_hash(req), user)
    feasibility = check_booking_feasibility(cluster_id, request_id)
    return _booking_response(request_id, job_id, feasibility)


@router.post("/requests/walk-in", status_code=202)
def create_walk_in_request(
    body: WalkInSchema,
    user: AuthUser = Depends(require_roles("USER")),
):
    now = datetime.now(VN_TZ)
    if body.departure_time <= now:
        raise api_error(
            422, "DEPARTURE_IN_PAST", "Giờ rời phải sau thời điểm hiện tại.",
            departure_time=body.departure_time.isoformat(),
        )
    req = BookingRequestSchema(
        user_id=body.user_id, vehicle_id=body.vehicle_id, station_id=body.station_id,
        arrival_time=now, departure_time=body.departure_time, soc_now=body.soc_now,
        soc_target=body.soc_target, idempotency_key=body.idempotency_key,
    )
    request_id, _cluster_id, job_id, walk_in_state = booking.submit_booking(
        req, booking.walk_in_hash(body), user, walk_in_at=now
    )
    return JSONResponse(
        status_code=202,
        content=jsonable_encoder({"request_id": request_id, "job_id": job_id, "status": "QUEUED",
                                  "walk_in": walk_in_state}),
    )


@router.get("/requests/{request_id}/walk-in")
def get_walk_in_status(request_id: int, user: AuthUser = Depends(require_roles("USER"))):
    return {"request_id": request_id, "walk_in": booking.walk_in_status(request_id, user.user_id)}


@router.get("/requests/me")
def get_my_requests(
    limit: int = Query(default=50, ge=1, le=200),
    user: AuthUser = Depends(require_roles("USER")),
):
    return request_view.list_my_requests(user.user_id, limit)


@router.get("/requests/{request_id}/schedule")
def get_request_schedule(
    request_id: int,
    user: AuthUser = Depends(require_roles("USER")),
):
    return request_view.load_request_schedule(request_id, user.user_id)
