#!/usr/bin/env python3
"""OpenCanary launcher: monkey-patches logger, then starts Twisted in-process."""
import sys, os, logging.handlers
os.chdir("/")

# 确保日志目录存在
LOG_FILE = "/var/log/opencanary/opencanary.log"
os.makedirs(os.path.dirname(LOG_FILE), exist_ok=True)

# 1) Import logger (triggers LoggerBase definition)
import opencanary.logger as logger_mod

# 2) Define fallback StdoutLogger that ALSO writes to file
class StdoutLogger(logger_mod.LoggerBase):
    def __init__(self):
        super().__init__()
    def log(self, logdata, retry=True):
        import simplejson as json
        line = json.dumps(logdata) + "\n"
        sys.stdout.write(line)
        sys.stdout.flush()
        try:
            with open(LOG_FILE, "a") as f:
                f.write(line)
                f.flush()
        except:
            pass
    def info(self, logdata):
        import simplejson as json
        sys.stdout.write(json.dumps({"level": "INFO", "data": logdata}) + "\n")
        sys.stdout.flush()

# 3) Register in module globals
logger_mod.__dict__["StdoutLogger"] = StdoutLogger

# 4) Fully replace getLogger to handle all edge cases
def patched_getLogger(config):
    try:
        d = config.getVal("logger")
    except:
        d = {}
    if "class" not in d:
        return StdoutLogger()
    LoggerClass = logger_mod.__dict__.get(d["class"])
    if LoggerClass is None:
        alt = d["class"].split(".")[-1]
        LoggerClass = logger_mod.__dict__.get(alt)
    if LoggerClass is None:
        return StdoutLogger()
    try:
        kwargs = d.get("kwargs") or {}
        if hasattr(LoggerClass, "__mro__") and logger_mod.LoggerBase in LoggerClass.__mro__:
            return LoggerClass()
        else:
            return LoggerClass(config, **kwargs)
    except Exception as e:
        sys.stderr.write("Logger init failed: %s, using fallback\n" % e)
        return StdoutLogger()

logger_mod.getLogger = patched_getLogger
sys.stderr.write("Logger patched: StdoutLogger is fallback\n")

# 5) Start twistd in-process
sys.argv = ["twistd", "-noy", "/usr/local/bin/opencanary.tac", "--pidfile="]
from twisted.scripts.twistd import run
run()