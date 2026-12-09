"""Ticket 04: đăng nhập ưu tiên hash trong DB, rate-limit theo (email, IP), chặn DEV bypass ở production."""

from __future__ import annotations

import json
from collections import OrderedDict

import pytest
from fastapi.testclient import TestClient

from backend import auth
from backend.main import app
from backend.routes import auth as auth_route


DEMO_EMAIL = "user1@sharegrid.vn"
SEED_PASSWORD = "seed-password-123"


@pytest.fixture(autouse=True)
def auth_env(monkeypatch):
    monkeypatch.setenv("JWT_SECRET", "test-only-signing-secret-with-32-bytes")
    monkeypatch.setenv("JWT_TTL_MINUTES", "15")
    monkeypatch.setenv("DEV_AUTH_BYPASS", "0")
    monkeypatch.delenv("ENV", raising=False)
    monkeypatch.delenv("AUTH_PASSWORD_HASHES_JSON", raising=False)
    for name in ("_buckets",):
        monkeypatch.setattr(auth_route, name, OrderedDict(), raising=False)


def seed_env_hashes(monkeypatch, email=DEMO_EMAIL, password=SEED_PASSWORD):
    monkeypatch.setenv(
        "AUTH_PASSWORD_HASHES_JSON",
        json.dumps({email: auth.hash_password(password, salt=b"0123456789abcdef")}),
    )


def insert_user(db_conn, email=DEMO_EMAIL, password_hash=None, role="USER"):
    with db_conn.cursor() as cursor:
        cursor.execute(
            "INSERT INTO app_user (role, full_name, email, password_hash) VALUES (%s, %s, %s, %s) RETURNING user_id",
            (role, "Người dùng demo", email, password_hash),
        )
        user_id = cursor.fetchone()[0]
    db_conn.commit()
    return user_id


def login(client, email, password, ip="203.0.113.7"):
    return client.post(
        "/api/v1/auth/login",
        json={"email": email, "password": password},
        headers={"X-Forwarded-For": ip},
    )


def test_changed_demo_password_replaces_env_seed(monkeypatch, db_conn):
    seed_env_hashes(monkeypatch)
    insert_user(db_conn)
    client = TestClient(app)

    first = login(client, DEMO_EMAIL, SEED_PASSWORD)
    assert first.status_code == 200
    token = first.json()["access_token"]

    changed = client.post(
        "/api/v1/auth/change-password",
        headers={"Authorization": f"Bearer {token}"},
        json={"current_password": SEED_PASSWORD, "new_password": "brand-new-pass-456"},
    )
    assert changed.status_code == 200

    assert login(client, DEMO_EMAIL, "brand-new-pass-456").status_code == 200
    assert login(client, DEMO_EMAIL, SEED_PASSWORD).status_code == 401


def test_login_and_register_work_without_env_hashes(db_conn):
    insert_user(db_conn, "owner@example.test", auth.hash_password("db-password-789"))
    client = TestClient(app)

    assert login(client, "owner@example.test", "db-password-789").status_code == 200
    assert login(client, "owner@example.test", "wrong-password").status_code == 401
    assert login(client, "nobody@example.test", "db-password-789").status_code == 401
    registered = client.post(
        "/api/v1/auth/register",
        json={"full_name": "Chủ xe mới", "email": "new@example.test", "password": "new-user-pass-1"},
    )
    assert registered.status_code == 200
