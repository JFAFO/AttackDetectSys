#!/bin/bash
# Wazuh Agent entrypoint
# Starts the Wazuh agent and monitors it

set -e

WAZUH_MANAGER="${WAZUH_MANAGER:-10.40.0.10}"
WAZUH_AGENT_NAME="${WAZUH_AGENT_NAME:-honeypot}"

echo "[entrypoint] Configuring Wazuh agent for manager: ${WAZUH_MANAGER}"

# Ensure manager IP is set in ossec.conf
if [ -f /var/ossec/etc/ossec.conf ]; then
    sed -i "s|<address>.*</address>|<address>${WAZUH_MANAGER}</address>|" /var/ossec/etc/ossec.conf
fi

# Set agent name
/var/ossec/bin/agent-auth -m "${WAZUH_MANAGER}" 2>/dev/null || true

# Start Wazuh agent
echo "[entrypoint] Starting Wazuh agent..."
/var/ossec/bin/wazuh-control start

# Keep container running and monitor agent health
echo "[entrypoint] Agent started. Monitoring..."

while true; do
    if ! /var/ossec/bin/wazuh-control status | grep -q "is running"; then
        echo "[entrypoint] Wazuh agent crashed. Restarting..."
        /var/ossec/bin/wazuh-control restart
    fi
    sleep 60
done
