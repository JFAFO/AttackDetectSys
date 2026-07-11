import csv
import io
import time
from functools import wraps

from flask import Flask, Response, g, jsonify, request

from .db import execute, query_all, query_one
from .logging_config import write_access_log, write_app_log


def create_app():
    app = Flask(__name__)

    @app.before_request
    def before_request():
        g.start_time = time.perf_counter()

    @app.after_request
    def after_request(response):
        elapsed_ms = (time.perf_counter() - g.start_time) * 1000
        response_size = response.calculate_content_length() or 0
        write_access_log(
            remote_ip=request.headers.get("X-Forwarded-For", request.remote_addr),
            method=request.method,
            url=request.full_path.rstrip("?") if request.query_string else request.path,
            status=response.status_code,
            response_time_ms=elapsed_ms,
            response_size=response_size,
            user_agent=request.headers.get("User-Agent", "-"),
        )
        return response

    @app.errorhandler(Exception)
    def handle_error(error):
        write_app_log(
            event="error",
            user="-",
            remote_ip=request.remote_addr,
            detail=f"{type(error).__name__}: {error}",
        )
        return jsonify({"error": "internal server error"}), 500

    def require_json(f):
        @wraps(f)
        def wrapper(*args, **kwargs):
            if not request.is_json:
                return jsonify({"error": "Content-Type must be application/json"}), 400
            return f(*args, **kwargs)
        return wrapper

    @app.get("/health")
    def health():
        return jsonify({"status": "ok", "service": "oa"})

    @app.post("/api/login")
    @require_json
    def login():
        body = request.get_json(silent=True) or {}
        username = body.get("username", "")
        password = body.get("password", "")
        row = query_one(
            "SELECT id, username, role FROM users WHERE username=%s AND password=%s",
            (username, password),
        )
        if row:
            write_app_log("login_success", username, request.remote_addr, "-")
            return jsonify({"ok": True, "user": row})

        write_app_log("login_failed", username or "-", request.remote_addr, "wrong password")
        return jsonify({"ok": False, "error": "invalid username or password"}), 401

    @app.get("/api/employees")
    def employees():
        rows = query_all(
            "SELECT id, name, department, position, phone, email, id_card FROM employees ORDER BY id"
        )
        write_app_log("data_query", request.args.get("user", "-"), request.remote_addr, f"table=employees, rows={len(rows)}")
        return jsonify({"count": len(rows), "items": rows})

    @app.get("/api/employees/search")
    def employee_search():
        keyword = request.args.get("keyword", "")
        pattern = f"%{keyword}%"
        rows = query_all(
            """
            SELECT id, name, department, position, phone, email, id_card
            FROM employees
            WHERE name LIKE %s OR department LIKE %s OR position LIKE %s
            ORDER BY id
            """,
            (pattern, pattern, pattern),
        )
        write_app_log("data_query", request.args.get("user", "-"), request.remote_addr, f"table=employees, keyword={keyword}, rows={len(rows)}")
        return jsonify({"count": len(rows), "items": rows})

    @app.get("/api/salaries")
    def salaries():
        rows = query_all(
            """
            SELECT e.name, e.department, s.month, s.base_salary, s.bonus, s.bank_account
            FROM salaries s
            JOIN employees e ON e.id = s.employee_id
            ORDER BY s.id
            """
        )
        write_app_log("data_query", request.args.get("user", "-"), request.remote_addr, f"table=salaries, rows={len(rows)}")
        return jsonify({"count": len(rows), "items": rows})

    @app.get("/api/finance-records")
    def finance_records():
        rows = query_all("SELECT id, title, amount, owner, created_at FROM finance_records ORDER BY id")
        write_app_log("data_query", request.args.get("user", "-"), request.remote_addr, f"table=finance_records, rows={len(rows)}")
        return jsonify({"count": len(rows), "items": rows})

    @app.get("/api/export/employees")
    def export_employees():
        rows = query_all(
            "SELECT id, name, department, position, phone, email, id_card FROM employees ORDER BY id"
        )
        output = io.StringIO()
        writer = csv.DictWriter(output, fieldnames=["id", "name", "department", "position", "phone", "email", "id_card"])
        writer.writeheader()
        writer.writerows(rows)
        write_app_log("data_export", request.args.get("user", "-"), request.remote_addr, f"table=employees, rows={len(rows)}, format=csv")
        return Response(output.getvalue(), mimetype="text/csv", headers={"Content-Disposition": "attachment; filename=employees.csv"})

    @app.post("/api/employees/<int:employee_id>")
    @require_json
    def update_employee(employee_id):
        body = request.get_json(silent=True) or {}
        allowed_fields = {"department", "position", "phone", "email"}
        updates = {k: v for k, v in body.items() if k in allowed_fields}
        if not updates:
            return jsonify({"error": "no supported fields"}), 400

        set_clause = ", ".join([f"{field}=%s" for field in updates])
        params = list(updates.values()) + [employee_id]
        changed = execute(f"UPDATE employees SET {set_clause} WHERE id=%s", params)
        write_app_log("data_update", body.get("user", "-"), request.remote_addr, f"table=employees, id={employee_id}, fields={','.join(updates.keys())}")
        return jsonify({"updated": changed})

    return app


app = create_app()

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000)
