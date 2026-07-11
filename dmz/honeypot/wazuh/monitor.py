#!/usr/bin/env python3
"""
Honeypot Health Monitor
Replaces full Wazuh Agent under restricted network conditions.
Monitors: process health, log growth, container status
Output: JSON logs to /var/log/honeypot/ (consumed by Filebeat)
"""

import json
import os
import socket
import subprocess
import time
from datetime import datetime, timezone, timedelta
from pathlib import Path

TZ = timezone(timedelta(hours=8))

LOG_DIR = Path("/var/log/honeypot")
LOG_FILE = LOG_DIR / "honeypot-monitor.json"

TARGET_SOC = ("10.40.0.10", 1514)

SERVICES = [
    {"name": "cowrie", "host": "10.20.0.20", "port": 2222, "container": "honeypot-cowrie"},
    {"name": "opencanary", "host": "10.20.0.21", "port": 80, "container": "honeypot-opencanary"},
    {"name": "filebeat", "host": "10.20.0.22", "port": 0, "container": "honeypot-filebeat"},
]

COWRIE_LOG = Path("/var/log/cowrie/cowrie.json")
OPENCANARY_LOG = Path("/var/log/opencanary/opencanary.log")


def iso_now():
    return datetime.now(TZ).isoformat()


def log_event(event, level, detail):
    entry = {
        "timestamp": iso_now(),
        "event": event,
        "level": level,
        "detail": detail,
        "source": "honeypot-monitor",
        "host": "honeypot"
    }
    LOG_DIR.mkdir(parents=True, exist_ok=True)
    with open(LOG_FILE, "a", encoding="utf-8") as f:
        f.write(json.dumps(entry, ensure_ascii=False) + "\n")
    print(f"[{level}] {event}: {detail}")


def check_port(host, port, timeout=3):
    try:
        s = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        s.settimeout(timeout)
        s.connect((host, port))
        s.close()
        return True
    except (socket.timeout, ConnectionRefusedError, OSError):
        return False


def check_log_growth(log_path, prev_size):
    try:
        current = log_path.stat().st_size
        return current, current > prev_size
    except OSError:
        return 0, False


def check_service(name, host, port):
    """Check service by port liveness"""
    alive = check_port(host, port) if port > 0 else None
    if alive is False:
        log_event(f"{name}_unreachable", "WARN",
                  f"Service {name} not responding on {host}:{port}")
    return alive


def main_loop():
    log_event("monitor_started", "INFO", "Honeypot health monitor started")

    cowrie_log_size = 0
    opencanary_log_size = 0
    cycle = 0

    while True:
        cycle += 1
        now = iso_now()

        # 1. Check service health
        for svc in SERVICES:
            if svc["port"] > 0:
                alive = check_service(svc["name"], svc["host"], svc["port"])
                if cycle % 10 == 1:  # Log periodically
                    log_event(f"{svc['name']}_check", "INFO",
                              f"Service={svc['name']}, alive={alive}")

        # 2. Check log growth (every cycle)
        cowrie_log_size, cowrie_grew = check_log_growth(COWRIE_LOG, cowrie_log_size)
        opencanary_log_size, opencanary_grew = check_log_growth(OPENCANARY_LOG, opencanary_log_size)

        if cowrie_grew:
            log_event("cowrie_log_activity", "INFO",
                      f"cowrie.json size={cowrie_log_size} bytes")
        if opencanary_grew:
            log_event("opencanary_log_activity", "INFO",
                      f"opencanary.log size={opencanary_log_size} bytes")

        # 3. SOC connectivity check (every 30 cycles ~ every 5 min)
        if cycle % 30 == 0:
            soc_alive = check_port(TARGET_SOC[0], TARGET_SOC[1], timeout=2)
            log_event("soc_connectivity", "INFO" if soc_alive else "WARN",
                      f"SOC {TARGET_SOC[0]}:{TARGET_SOC[1]} reachable={soc_alive}")

        # 4. Summary log (every 60 cycles ~ every 10 min)
        if cycle % 60 == 0:
            log_event("monitor_summary", "INFO",
                      f"cycle={cycle}, cowrie_log={cowrie_log_size}, "
                      f"opencanary_log={opencanary_log_size}")

        time.sleep(10)


if __name__ == "__main__":
    try:
        main_loop()
    except KeyboardInterrupt:
        log_event("monitor_stopped", "INFO", "Monitor shutdown")
    except Exception as e:
        log_event("monitor_error", "ERROR", str(e))
        raise
