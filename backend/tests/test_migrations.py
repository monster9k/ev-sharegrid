"""Runner migration trên PostgreSQL thật (harness scripts/test.sh)."""

import psycopg2
import pytest

from backend.migrations import apply_migrations


def _simulate_volume_before_runner(db_conn):
    """Volume cũ: tạo bằng initdb trước khi có cột password_hash và bảng schema_migrations."""
    with db_conn.cursor() as cursor:
        cursor.execute("DROP TABLE IF EXISTS schema_migrations")
        cursor.execute("ALTER TABLE app_user DROP COLUMN password_hash")
    db_conn.commit()


def _has_password_hash(db_conn):
    with db_conn.cursor() as cursor:
        cursor.execute(
            "SELECT 1 FROM information_schema.columns "
            "WHERE table_name = 'app_user' AND column_name = 'password_hash'"
        )
        return cursor.fetchone() is not None


def test_old_volume_receives_pending_migrations_without_reset(pg_database_url, db_conn):
    _simulate_volume_before_runner(db_conn)
    with db_conn.cursor() as cursor:
        cursor.execute(
            "INSERT INTO app_user (role, full_name, email) VALUES ('USER', 'Khách cũ', 'old@sharegrid.vn')"
        )
    db_conn.commit()

    applied = apply_migrations(pg_database_url)

    assert applied == ["001_app_user_password_hash.sql"]
    assert _has_password_hash(db_conn)
    with db_conn.cursor() as cursor:
        cursor.execute("SELECT count(*) FROM app_user WHERE email = 'old@sharegrid.vn'")
        assert cursor.fetchone()[0] == 1


def test_second_run_changes_nothing(pg_database_url):
    apply_migrations(pg_database_url)

    assert apply_migrations(pg_database_url) == []


def test_failing_migration_rolls_back_whole_run(pg_database_url, db_conn, tmp_path):
    (tmp_path / "001_add_note.sql").write_text(
        "ALTER TABLE port ADD COLUMN maintenance_note TEXT;", encoding="utf-8"
    )
    (tmp_path / "002_broken.sql").write_text(
        "ALTER TABLE no_such_table ADD COLUMN x INT;", encoding="utf-8"
    )

    with pytest.raises(psycopg2.errors.UndefinedTable):
        apply_migrations(pg_database_url, tmp_path)

    with db_conn.cursor() as cursor:
        cursor.execute(
            "SELECT count(*) FROM information_schema.columns "
            "WHERE table_name = 'port' AND column_name = 'maintenance_note'"
        )
        assert cursor.fetchone()[0] == 0
    (tmp_path / "002_broken.sql").write_text("SELECT 1;", encoding="utf-8")
    assert apply_migrations(pg_database_url, tmp_path) == ["001_add_note.sql", "002_broken.sql"]


def test_rejects_file_not_named_as_migration(pg_database_url, tmp_path):
    (tmp_path / "add_note.sql").write_text("SELECT 1;", encoding="utf-8")

    with pytest.raises(ValueError, match="NNN_"):
        apply_migrations(pg_database_url, tmp_path)
