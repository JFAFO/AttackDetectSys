#!/bin/bash
set -e
echo "=== OpenCanary Entrypoint ==="
mkdir -p /var/log/opencanary
if [ ! -f /etc/opencanaryd/opencanary.conf ]; then
    echo "ERROR: No opencanary.conf found at /etc/opencanaryd/opencanary.conf"
    exit 1
fi
# Monkey-patch: OpenCanary 0.9.8's getLogger uses globals().get(classname, None).
# The class name from config (e.g. "logging.handlers.RotatingFileHandler") must
# exist as a key in the opencanary.logger module's __dict__.
python3 << 'PYEOF'
from logging.handlers import RotatingFileHandler, WatchedFileHandler, SysLogHandler
import logging
import opencanary.logger as logger_mod
# Register all possible class name lookups (with and without dotted prefix)
logger_mod.__dict__['logging.handlers.RotatingFileHandler'] = RotatingFileHandler
logger_mod.__dict__['RotatingFileHandler'] = RotatingFileHandler
logger_mod.__dict__['logging.handlers.WatchedFileHandler'] = WatchedFileHandler
logger_mod.__dict__['WatchedFileHandler'] = WatchedFileHandler
logger_mod.__dict__['logging.handlers.SysLogHandler'] = SysLogHandler
logger_mod.__dict__['SysLogHandler'] = SysLogHandler
logger_mod.__dict__['logging.StreamHandler'] = logging.StreamHandler
logger_mod.__dict__['StreamHandler'] = logging.StreamHandler
print("Logger classes patched successfully (8 entries)")
PYEOF
echo "--- Starting OpenCanary ---"
exec opencanaryd --start --foreground