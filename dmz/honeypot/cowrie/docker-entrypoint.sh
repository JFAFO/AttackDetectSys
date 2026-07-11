#!/bin/bash
echo "=== Cowrie Entrypoint ==="
cd /cowrie
mkdir -p /cowrie/etc 2>/dev/null
ln -sf /cowrie/cowrie.cfg /cowrie/etc/cowrie.cfg 2>/dev/null
mkdir -p /cowrie/var/log 2>/dev/null
ln -sfn /var/log/cowrie /cowrie/var/log/cowrie 2>/dev/null
cowrie init 2>/dev/null || true
echo "--- Starting Cowrie (v23) ---"
exec cowrie start --nodaemon