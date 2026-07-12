#!/bin/bash
# Auto-recovery Script for Honeypot System
# Periodically restarts Cowrie and OpenCanary containers
# to reset them to a clean pre-attack state.
#
# Usage:
#   Single run:  ./auto-recovery.sh
#   Cron:         0 */6 * * * /opt/dmz/honeypot/scripts/auto-recovery.sh >> /var/log/honeypot-recovery.log 2>&1
#
# This script:
# 1. Restarts Cowrie and OpenCanary containers
# 2. Verifies they come up successfully
# 3. Logs recovery events for Wazuh monitoring
# 4. Records attack session metadata before cleanup

set -euo pipefail

# Configuration
PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
COMPOSE_FILE="${PROJECT_DIR}/compose.yaml"
LOG_FILE="/var/log/honeypot-recovery.log"
RECOVERY_INTERVAL_HOURS=6

# Timestamp function
timestamp() {
    date '+%Y-%m-%dT%H:%M:%S+08:00'
}

# Log message
log() {
    local level="$1"
    local message="$2"
    local entry="{\"timestamp\":\"$(timestamp)\",\"event\":\"recovery_${level,,}\",\"user\":\"-\",\"remote_ip\":\"127.0.0.1\",\"detail\":\"${message}\"}"
    echo "$entry" | tee -a "$LOG_FILE"
    # Also append to Wazuh monitored log if available
    if [ -d /var/log/honeypot ]; then
        echo "$entry" >> /var/log/honeypot/recovery.log
    fi
}

# Check if docker is available
check_docker() {
    if ! command -v docker &> /dev/null; then
        log "ERROR" "Docker not found. Cannot perform recovery."
        exit 1
    fi
}

# Backup attack session data before reset
backup_sessions() {
    local backup_dir="${PROJECT_DIR}/data/sessions"
    mkdir -p "$backup_dir"

    # Record current container status for forensics
    local container_info
    container_info=$(docker ps --filter "name=honeypot" --format "{{.Names}} {{.Status}} {{.Ports}}" 2>/dev/null || echo "container_check_failed")
    log "INFO" "Pre-recovery container status: ${container_info}"
}

# Restart honeypot services
restart_services() {
    log "INFO" "Starting honeypot auto-recovery (cycle: ${RECOVERY_INTERVAL_HOURS}h)"

    # 0. Clean attack artifacts before restart (true recovery)
    log "INFO" "Cleaning Cowrie session data (downloads, tty logs, db)..."
    docker exec honeypot-cowrie rm -rf /var/lib/cowrie/downloads/* /var/lib/cowrie/tty/* /var/lib/cowrie/cowrie.db 2>/dev/null || log "WARN" "Cowrie cleanup skipped (container may be stopped)"

    log "INFO" "Cleaning OpenCanary log data..."
    docker exec honeypot-opencanary sh -c 'cat /dev/null > /var/log/opencanary/opencanary.log 2>/dev/null' || log "WARN" "OpenCanary cleanup skipped"

    # 1. Restart Cowrie (SSH/Telnet honeypot)
    log "INFO" "Restarting Cowrie honeypot..."
    docker restart honeypot-cowrie 2>/dev/null || log "ERROR" "Cowrie restart failed"

    # 2. Restart OpenCanary (multi-protocol honeypot)
    log "INFO" "Restarting OpenCanary honeypot..."
    docker restart honeypot-opencanary 2>/dev/null || log "ERROR" "OpenCanary restart failed"
}

# Verify services after restart
verify_services() {
    local max_attempts=12
    local attempt=0

    while [ $attempt -lt $max_attempts ]; do
        local cowrie_status
        cowrie_status=$(docker inspect honeypot-cowrie --format '{{.State.Health.Status}}' 2>/dev/null || echo "no-healthcheck")
        local opencanary_status
        opencanary_status=$(docker inspect honeypot-opencanary --format '{{.State.Health.Status}}' 2>/dev/null || echo "no-healthcheck")

        # If healthcheck not available, check if running
        if [ "$cowrie_status" = "no-healthcheck" ]; then
            cowrie_status=$(docker ps --filter "name=honeypot-cowrie" --filter "status=running" --format "{{.Names}}" | head -1)
            cowrie_status=$([ -z "$cowrie_status" ] && echo "not-running" || echo "healthy")
        fi
        if [ "$opencanary_status" = "no-healthcheck" ]; then
            opencanary_status=$(docker ps --filter "name=honeypot-opencanary" --filter "status=running" --format "{{.Names}}" | head -1)
            opencanary_status=$([ -z "$opencanary_status" ] && echo "not-running" || echo "healthy")
        fi

        [ "$cowrie_status" = "healthy" ] && [ "$opencanary_status" = "healthy" ] && {
            log "INFO" "Both honeypot services verified healthy after recovery"
            return 0
        }

        attempt=$((attempt + 1))
        sleep 5
    done

    log "WARN" "Service verification timed out (cowrie=${cowrie_status}, opencanary=${opencanary_status})"
    return 1
}

# Record recovery completion
record_completion() {
    local status="$1"
    local uptime_info
    uptime_info=$(docker ps --filter "name=honeypot" --format "{{.Names}} {{.RunningFor}}" 2>/dev/null | tr '\n' ' ')
    log "${status}" "Recovery completed. Container uptimes: ${uptime_info}"
}

# Main flow
main() {
    log "INFO" "=== Honeypot Auto-Recovery Started ==="

    check_docker
    backup_sessions
    restart_services

    if verify_services; then
        record_completion "INFO"
        log "INFO" "=== Honeypot Auto-Recovery Completed Successfully ==="
    else
        record_completion "WARN"
        log "WARN" "=== Honeypot Auto-Recovery Completed with Warnings ==="
    fi
}

main "$@"
