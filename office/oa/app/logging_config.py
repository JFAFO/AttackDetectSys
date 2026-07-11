import json
import logging
import os
from datetime import datetime, timezone, timedelta
from logging.handlers import RotatingFileHandler

LOG_DIR = "/var/log/oa"
CHINA_TZ = timezone(timedelta(hours=8))


def now_iso8601():
    return datetime.now(CHINA_TZ).isoformat(timespec="seconds")


def _json_logger(name, filename):
    os.makedirs(LOG_DIR, exist_ok=True)
    logger = logging.getLogger(name)
    logger.setLevel(logging.INFO)
    logger.propagate = False

    if not logger.handlers:
        handler = RotatingFileHandler(
            os.path.join(LOG_DIR, filename),
            maxBytes=50 * 1024 * 1024,
            backupCount=5,
            encoding="utf-8",
        )
        handler.setFormatter(logging.Formatter("%(message)s"))
        logger.addHandler(handler)

    return logger


access_logger = _json_logger("oa_access", "access.log")
app_logger = _json_logger("oa_app", "app.log")


def write_access_log(remote_ip, method, url, status, response_time_ms, response_size, user_agent):
    event = {
        "timestamp": now_iso8601(),
        "remote_ip": remote_ip or "-",
        "method": method.upper(),
        "url": url,
        "status": int(status),
        "response_time_ms": int(response_time_ms),
        "response_size": int(response_size),
        "user_agent": user_agent or "-",
    }
    access_logger.info(json.dumps(event, ensure_ascii=False, separators=(",", ":")))


def write_app_log(event, user, remote_ip, detail):
    record = {
        "timestamp": now_iso8601(),
        "event": event,
        "user": user or "-",
        "remote_ip": remote_ip or "-",
        "detail": detail or "-",
    }
    app_logger.info(json.dumps(record, ensure_ascii=False, separators=(",", ":")))
