from __future__ import annotations


def _plan(db_conn, sql, params):
    with db_conn.cursor() as cursor:
        cursor.execute("SET LOCAL enable_seqscan = off")
        cursor.execute("EXPLAIN " + sql, params)
        plan = "\n".join(row[0] for row in cursor.fetchall())
    db_conn.rollback()
    return plan


def test_login_and_register_lookup_by_lower_email_can_use_an_index(db_conn):
    plan = _plan(
        db_conn,
        "SELECT user_id, role, email, full_name, password_hash FROM app_user "
        "WHERE lower(email) = %s AND status = 'ACTIVE'",
        ("khach@sharegrid.vn",),
    )

    assert "idx_app_user_email_lower" in plan


def test_vehicle_list_of_a_user_can_use_an_index(db_conn):
    plan = _plan(
        db_conn,
        "SELECT v.vehicle_id FROM vehicle v WHERE v.user_id = %s AND v.archived_at IS NULL",
        (1,),
    )

    assert "idx_vehicle_user_active" in plan
