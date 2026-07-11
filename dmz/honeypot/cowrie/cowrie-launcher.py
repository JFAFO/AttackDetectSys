#!/usr/bin/env python3
"""Cowrie foreground launcher - runs Twisted reactor directly."""
import os, sys

# Config must be set via environment variable
os.environ.setdefault('COWRIE_CONFIG', '/cowrie/etc/cowrie.cfg')

# Cowrie 3.x startup sequence (from cowrie/scripts/start.py minus daemonization)
from cowrie.core.config import CowrieConfig as config

# Load config
config.load()

# Set up logging
from twisted.python import log
import sys as _sys
log_observer = log.FileLogObserver(sys.stdout)
log_observer.timeFormat = "%Y-%m-%d %H:%M:%S"
log.startLoggingWithObserver(log_observer.emit, setStdout=False)

log.msg("Starting Cowrie from custom launcher (foreground)")

# Start application
from twisted.internet import reactor
from twisted.application import service, strports
from cowrie.core.ssh import CowrieSSHFactory
from cowrie.core.telnet import CowrieTelnetFactory

application = service.Application("cowrie")

# SSH
ssh_factory = CowrieSSHFactory()
ssh_factory.startFactory()
ssh_port = config.getint("honeypot", "ssh_port", fallback=2222)
s = strports.service(f"tcp:{ssh_port}:interface=0.0.0.0", ssh_factory)
s.setServiceParent(service.IServiceCollection(application))

# Telnet (if enabled)
if config.getboolean("telnet", "enabled", fallback=True):
    telnet_factory = CowrieTelnetFactory()
    telnet_factory.startFactory()
    telnet_port = config.getint("honeypot", "telnet_port", fallback=2223)
    t = strports.service(f"tcp:{telnet_port}:interface=0.0.0.0", telnet_factory)
    t.setServiceParent(service.IServiceCollection(application))

log.msg(f"Listening on SSH port {ssh_port}")
reactor.run()