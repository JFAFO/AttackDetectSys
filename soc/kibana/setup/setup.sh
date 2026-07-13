#!/bin/sh
# ============================================================
# Kibana 开箱即用初始化脚本
# 等待 Kibana 就绪后导入预配置的索引模式/可视化/仪表盘
# ============================================================
set -e

KIBANA_URL="${KIBANA_URL:-http://kibana:5601}"
MAX_RETRIES=60
RETRY_INTERVAL=5

echo "=========================================="
echo "Kibana Setup - Waiting for Kibana to be ready..."
echo "Target: $KIBANA_URL"
echo "=========================================="

# 等待 Kibana 就绪
for i in $(seq 1 $MAX_RETRIES); do
    STATUS=$(curl -s -o /dev/null -w "%{http_code}" "$KIBANA_URL/api/status" 2>/dev/null || echo "000")
    if [ "$STATUS" = "200" ]; then
        echo "Kibana is ready (attempt $i)"
        break
    fi
    echo "  attempt $i/$MAX_RETRIES: status=$STATUS, retrying in ${RETRY_INTERVAL}s..."
    sleep $RETRY_INTERVAL
done

# 最终检查
FINAL_STATUS=$(curl -s -o /dev/null -w "%{http_code}" "$KIBANA_URL/api/status")
if [ "$FINAL_STATUS" != "200" ]; then
    echo "ERROR: Kibana did not become ready after ${MAX_RETRIES} attempts."
    exit 1
fi

# 删除已存在的 index-pattern（幂等性）
echo ""
echo "Cleaning up existing index patterns..."
for pattern in suricata zeek apache cowrie opencanary oa mysql honeypot-outbound; do
    curl -s -X DELETE "$KIBANA_URL/api/saved_objects/index-pattern/${pattern}-*" \
         -H "kbn-xsrf: true" > /dev/null 2>&1 || true
done

# 导入预配置的 saved objects
echo ""
echo "Importing saved objects..."
IMPORT_RESULT=$(curl -s -X POST "$KIBANA_URL/api/saved_objects/_import" \
    -H "kbn-xsrf: true" \
    --form "file=@/setup/saved-objects.ndjson")

echo "$IMPORT_RESULT" | head -20

# 检查导入结果
if echo "$IMPORT_RESULT" | grep -q '"success":true'; then
    echo ""
    echo "=========================================="
    echo "Kibana setup completed successfully!"
    echo "=========================================="
    echo "Dashboards available at:"
    echo "  - 安全态势总览"
    echo "  - 蜜罐活动监控"
    echo "  - OA 审计面板"
else
    echo "WARNING: Import may have encountered issues."
    echo "Check Kibana UI at $KIBANA_URL"
fi
