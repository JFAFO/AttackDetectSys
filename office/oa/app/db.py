import os
import pymysql
from pymysql.cursors import DictCursor


def get_connection():
    return pymysql.connect(
        host=os.getenv("OA_DB_HOST", "10.30.0.20"),
        port=int(os.getenv("OA_DB_PORT", "3306")),
        user=os.getenv("OA_DB_USER", "oa_user"),
        password=os.getenv("OA_DB_PASSWORD", "oa_password"),
        database=os.getenv("OA_DB_NAME", "oa"),
        charset="utf8mb4",
        cursorclass=DictCursor,
        autocommit=True,
    )


def query_all(sql, params=None):
    with get_connection() as conn:
        with conn.cursor() as cursor:
            cursor.execute(sql, params or ())
            return cursor.fetchall()


def query_one(sql, params=None):
    rows = query_all(sql, params)
    return rows[0] if rows else None


def execute(sql, params=None):
    with get_connection() as conn:
        with conn.cursor() as cursor:
            cursor.execute(sql, params or ())
            return cursor.rowcount
