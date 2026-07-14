#!/usr/bin/env python3
"""
生成完整的 updated saved-objects.ndjson。
用法: python3 build_ndjson.py > saved-objects.ndjson
"""

import json

COMPACT = {"ensure_ascii": False, "separators": (",", ":")}


def sss(index_ref, kql_query=""):
    """生成 searchSourceJSON 字符串（紧凑格式）"""
    obj = {
        "indexRefName": "kibanaSavedObjectMeta.searchSourceJSON.index",
        "query": {"language": "kuery", "query": kql_query},
        "filter": [],
    }
    return json.dumps(obj, **COMPACT)


def vis_state(title, vis_type, aggs, params=None):
    obj = {"title": title, "type": vis_type, "params": params or {}, "aggs": aggs}
    return json.dumps(obj, **COMPACT)


def ndjson(obj):
    return json.dumps(obj, **COMPACT)


# ============================================================
# Index patterns (1-8) — 不变
# ============================================================

INDEX_PATTERNS = []
for title in [
    "suricata-*", "zeek-*", "apache-*", "cowrie-*",
    "opencanary-*", "oa-*", "mysql-*", "honeypot-outbound-*",
    "wazuh-alerts-*",
]:
    obj_id = title.replace("-*", "").replace("honeypot-outbound", "honeypot-outbound")
    INDEX_PATTERNS.append(
        {
            "attributes": {
                "fields": "[]",
                "timeFieldName": "@timestamp",
                "title": title,
            },
            "coreMigrationVersion": "8.6.0",
            "id": obj_id,
            "migrationVersion": {"index-pattern": "8.0.0"},
            "references": [],
            "type": "index-pattern",
        }
    )

# ============================================================
# Searches (9-11) — 保留旧的 search-suricata, search-cowrie, search-oa
# ============================================================

OLD_SEARCHES = [
    ("search-suricata", "Suricata 事件总览", "suricata",
     ["event_type", "src_ip", "dest_ip", "dest_port", "proto"], ""),
    ("search-cowrie", "Cowrie 蜜罐事件", "cowrie",
     ["eventid", "src_ip", "dst_port", "session", "host_role"], ""),
    ("search-oa", "OA 访问记录", "oa",
     ["remote_ip", "method", "url", "status", "user_agent"], ""),
]


def make_search(obj_id, title, index_ref, columns, kql=""):
    return {
        "attributes": {
            "columns": columns,
            "description": "",
            "grid": {},
            "hideChart": False,
            "isTextBasedQuery": False,
            "kibanaSavedObjectMeta": {"searchSourceJSON": sss(index_ref, kql)},
            "sort": [["@timestamp", "desc"]],
            "timeRestore": False,
            "title": title,
            "usesAdHocDataView": False,
        },
        "coreMigrationVersion": "8.6.0",
        "id": obj_id,
        "migrationVersion": {"search": "8.0.0"},
        "references": [
            {
                "id": index_ref,
                "name": "kibanaSavedObjectMeta.searchSourceJSON.index",
                "type": "index-pattern",
            }
        ],
        "type": "search",
    }


# ============================================================
# Visualizations (12-20) — 保留旧的
# ============================================================

HIST = {
    "type": "histogram",
    "addTooltip": True,
    "addLegend": True,
    "legendPosition": "right",
}
PIE = {
    "type": "pie",
    "addTooltip": True,
    "addLegend": True,
    "legendPosition": "right",
    "isDonut": False,
    "labels": {"show": False, "values": True, "last_level": True, "truncate": 100},
}
TBL = {
    "perPage": 10,
    "showPartialRows": False,
    "showMetricsAtAllLevels": False,
    "showTotal": False,
    "showToolbar": True,
}


def make_vis(obj_id, title, desc, index_ref, vs, kql=""):
    return {
        "attributes": {
            "description": desc,
            "kibanaSavedObjectMeta": {"searchSourceJSON": sss(index_ref, kql)},
            "title": title,
            "uiStateJSON": "{}",
            "version": 1,
            "visState": vs,
        },
        "coreMigrationVersion": "8.6.0",
        "id": obj_id,
        "migrationVersion": {"visualization": "8.0.0"},
        "references": [
            {
                "id": index_ref,
                "name": "kibanaSavedObjectMeta.searchSourceJSON.index",
                "type": "index-pattern",
            }
        ],
        "type": "visualization",
    }


OLD_VIS = [
    make_vis(
        "vis-suricata-timeline",
        "Suricata 事件趋势",
        "每秒事件数",
        "suricata",
        vis_state("Suricata 事件趋势", "histogram", [
            {"id": "1", "enabled": True, "type": "count", "params": {}, "schema": "metric"},
            {"id": "2", "enabled": True, "type": "date_histogram",
             "params": {"field": "@timestamp", "interval": "auto"}, "schema": "segment"},
        ], HIST),
    ),
    make_vis(
        "vis-suricata-event-types",
        "Suricata 事件类型",
        "",
        "suricata",
        vis_state("Suricata 事件类型", "pie", [
            {"id": "1", "enabled": True, "type": "count", "params": {}, "schema": "metric"},
            {"id": "2", "enabled": True, "type": "terms",
             "params": {"field": "event_type.keyword", "orderBy": "1", "order": "desc", "size": 10},
             "schema": "segment"},
        ], PIE),
    ),
    make_vis(
        "vis-suricata-top-srcip",
        "Suricata 来源 IP TOP 10",
        "",
        "suricata",
        vis_state("Suricata 来源 IP TOP 10", "table", [
            {"id": "1", "enabled": True, "type": "count", "params": {}, "schema": "metric"},
            {"id": "2", "enabled": True, "type": "terms",
             "params": {"field": "src_ip.keyword", "orderBy": "1", "order": "desc", "size": 10},
             "schema": "bucket"},
        ], TBL),
    ),
    make_vis(
        "vis-suricata-dstport",
        "Suricata 目标端口 TOP",
        "",
        "suricata",
        vis_state("Suricata 目标端口 TOP", "table", [
            {"id": "1", "enabled": True, "type": "count", "params": {}, "schema": "metric"},
            {"id": "2", "enabled": True, "type": "terms",
             "params": {"field": "dest_port", "orderBy": "1", "order": "desc", "size": 10},
             "schema": "bucket"},
        ], TBL),
    ),
    make_vis(
        "vis-cowrie-timeline",
        "Cowrie 事件趋势",
        "",
        "cowrie",
        vis_state("Cowrie 事件趋势", "histogram", [
            {"id": "1", "enabled": True, "type": "count", "params": {}, "schema": "metric"},
            {"id": "2", "enabled": True, "type": "date_histogram",
             "params": {"field": "@timestamp", "interval": "auto"}, "schema": "segment"},
        ], HIST),
    ),
    make_vis(
        "vis-cowrie-eventid",
        "Cowrie 事件类型",
        "",
        "cowrie",
        vis_state("Cowrie 事件类型", "pie", [
            {"id": "1", "enabled": True, "type": "count", "params": {}, "schema": "metric"},
            {"id": "2", "enabled": True, "type": "terms",
             "params": {"field": "eventid.keyword", "orderBy": "1", "order": "desc", "size": 10},
             "schema": "segment"},
        ], PIE),
    ),
    make_vis(
        "vis-cowrie-srcip",
        "Cowrie 来源 IP",
        "",
        "cowrie",
        vis_state("Cowrie 来源 IP", "table", [
            {"id": "1", "enabled": True, "type": "count", "params": {}, "schema": "metric"},
            {"id": "2", "enabled": True, "type": "terms",
             "params": {"field": "src_ip.keyword", "orderBy": "1", "order": "desc", "size": 10},
             "schema": "bucket"},
        ], TBL),
    ),
    make_vis(
        "vis-oa-timeline",
        "OA 请求趋势",
        "",
        "oa",
        vis_state("OA 请求趋势", "histogram", [
            {"id": "1", "enabled": True, "type": "count", "params": {}, "schema": "metric"},
            {"id": "2", "enabled": True, "type": "date_histogram",
             "params": {"field": "@timestamp", "interval": "auto"}, "schema": "segment"},
        ], HIST),
    ),
    make_vis(
        "vis-oa-status",
        "OA 状态码分布",
        "",
        "oa",
        vis_state("OA 状态码分布", "pie", [
            {"id": "1", "enabled": True, "type": "count", "params": {}, "schema": "metric"},
            {"id": "2", "enabled": True, "type": "terms",
             "params": {"field": "status", "orderBy": "1", "order": "desc", "size": 10},
             "schema": "segment"},
        ], PIE),
    ),
]

# ============================================================
# 新增: Suricata Alert Visualizations (5)
# ============================================================
ALERT_KQL = "event_type:alert"

NEW_ALERT_VIS = [
    make_vis(
        "vis-suricata-alert-timeline",
        "Suricata 攻击告警趋势",
        "仅统计告警事件（event_type:alert）",
        "suricata",
        vis_state("Suricata 攻击告警趋势", "histogram", [
            {"id": "1", "enabled": True, "type": "count", "params": {}, "schema": "metric"},
            {"id": "2", "enabled": True, "type": "date_histogram",
             "params": {"field": "@timestamp", "interval": "auto"}, "schema": "segment"},
        ], HIST),
        ALERT_KQL,
    ),
    make_vis(
        "vis-suricata-alert-signature",
        "攻击类型分布",
        "按告警签名（alert.signature）统计攻击类型",
        "suricata",
        vis_state("攻击类型分布", "pie", [
            {"id": "1", "enabled": True, "type": "count", "params": {}, "schema": "metric"},
            {"id": "2", "enabled": True, "type": "terms",
             "params": {"field": "alert.signature.keyword", "orderBy": "1", "order": "desc", "size": 15},
             "schema": "segment"},
        ], PIE),
        ALERT_KQL,
    ),
    make_vis(
        "vis-suricata-alert-severity",
        "告警严重等级",
        "按 alert.severity 统计严重等级分布",
        "suricata",
        vis_state("告警严重等级", "pie", [
            {"id": "1", "enabled": True, "type": "count", "params": {}, "schema": "metric"},
            {"id": "2", "enabled": True, "type": "terms",
             "params": {"field": "alert.severity", "orderBy": "1", "order": "desc", "size": 5},
             "schema": "segment"},
        ], PIE),
        ALERT_KQL,
    ),
    make_vis(
        "vis-suricata-alert-srcip",
        "攻击者 IP TOP 10（告警）",
        "基于告警事件的攻击来源 IP 排行",
        "suricata",
        vis_state("攻击者 IP TOP 10（告警）", "table", [
            {"id": "1", "enabled": True, "type": "count", "params": {}, "schema": "metric"},
            {"id": "2", "enabled": True, "type": "terms",
             "params": {"field": "src_ip.keyword", "orderBy": "1", "order": "desc", "size": 10},
             "schema": "bucket"},
        ], TBL),
        ALERT_KQL,
    ),
    make_vis(
        "vis-suricata-alert-dstport",
        "被攻击目标端口 TOP",
        "基于告警事件的目标端口排行",
        "suricata",
        vis_state("被攻击目标端口 TOP", "table", [
            {"id": "1", "enabled": True, "type": "count", "params": {}, "schema": "metric"},
            {"id": "2", "enabled": True, "type": "terms",
             "params": {"field": "dest_port", "orderBy": "1", "order": "desc", "size": 10},
             "schema": "bucket"},
        ], TBL),
        ALERT_KQL,
    ),
]

# ============================================================
# 新增: Suricata Alert Search (1)
# ============================================================
NEW_ALERT_SEARCH = [
    make_search(
        "search-suricata-alerts",
        "攻击流量详细记录",
        "suricata",
        ["@timestamp", "alert.signature", "alert.category", "alert.severity",
         "src_ip", "src_port", "dest_ip", "dest_port", "proto"],
        ALERT_KQL,
    ),
]

# ============================================================
# 新增: OpenCanary Visualizations + Search (3)
# ============================================================
NEW_OC_VIS = [
    make_vis(
        "vis-opencanary-event-types",
        "OpenCanary 攻击协议分布",
        "按 opencanary_protocol 统计蜜罐被触碰的协议类型",
        "opencanary",
        vis_state("OpenCanary 攻击协议分布", "pie", [
            {"id": "1", "enabled": True, "type": "count", "params": {}, "schema": "metric"},
            {"id": "2", "enabled": True, "type": "terms",
             "params": {"field": "opencanary_protocol.keyword", "orderBy": "1", "order": "desc", "size": 10},
             "schema": "segment"},
        ], PIE),
    ),
    make_vis(
        "vis-opencanary-srcip",
        "OpenCanary 攻击来源 IP",
        "访问 OpenCanary 蜜罐的来源 IP 排行",
        "opencanary",
        vis_state("OpenCanary 攻击来源 IP", "table", [
            {"id": "1", "enabled": True, "type": "count", "params": {}, "schema": "metric"},
            {"id": "2", "enabled": True, "type": "terms",
             "params": {"field": "src_host.keyword", "orderBy": "1", "order": "desc", "size": 10},
             "schema": "bucket"},
        ], TBL),
    ),
    make_search(
        "search-opencanary-attacks",
        "OpenCanary 攻击详细记录",
        "opencanary",
        ["@timestamp", "opencanary_protocol", "logtype", "src_host", "src_port", "dst_host", "dst_port"],
    ),
]

# ============================================================
# 新增: Cowrie Attack Vis + Search (2)
# ============================================================
NEW_CW_VIS = [
    make_vis(
        "vis-cowrie-attack-types",
        "Cowrie 攻击类型统计",
        "按 eventid 统计 Cowrie 蜜罐攻击事件类型",
        "cowrie",
        vis_state("Cowrie 攻击类型统计", "pie", [
            {"id": "1", "enabled": True, "type": "count", "params": {}, "schema": "metric"},
            {"id": "2", "enabled": True, "type": "terms",
             "params": {"field": "eventid.keyword", "orderBy": "1", "order": "desc", "size": 10},
             "schema": "segment"},
        ], PIE),
    ),
    make_search(
        "search-cowrie-attacks",
        "Cowrie 攻击详细记录",
        "cowrie",
        ["@timestamp", "eventid", "src_ip", "src_port", "dst_ip", "dst_port",
         "session", "protocol", "duration"],
    ),
]

# ============================================================
# 新增: Wazuh 主机安全监控 Visualizations (4) + Search (1)
# ============================================================
NEW_WAZUH = [
    make_vis(
        "vis-wazuh-timeline",
        "Wazuh 告警趋势",
        "主机安全告警时间分布",
        "wazuh-alerts",
        vis_state("Wazuh 告警趋势", "histogram", [
            {"id": "1", "enabled": True, "type": "count", "params": {}, "schema": "metric"},
            {"id": "2", "enabled": True, "type": "date_histogram",
             "params": {"field": "@timestamp", "interval": "auto"}, "schema": "segment"},
        ], HIST),
    ),
    make_vis(
        "vis-wazuh-level",
        "告警严重等级分布",
        "按 rule.level 统计主机告警严重程度（0-15）",
        "wazuh-alerts",
        vis_state("告警严重等级分布", "pie", [
            {"id": "1", "enabled": True, "type": "count", "params": {}, "schema": "metric"},
            {"id": "2", "enabled": True, "type": "terms",
             "params": {"field": "rule.level", "orderBy": "1", "order": "desc", "size": 10},
             "schema": "segment"},
        ], PIE),
    ),
    make_vis(
        "vis-wazuh-agents",
        "受影响主机",
        "按 agent.name 统计各主机的告警数量",
        "wazuh-alerts",
        vis_state("受影响主机", "pie", [
            {"id": "1", "enabled": True, "type": "count", "params": {}, "schema": "metric"},
            {"id": "2", "enabled": True, "type": "terms",
             "params": {"field": "agent.name.keyword", "orderBy": "1", "order": "desc", "size": 10},
             "schema": "segment"},
        ], PIE),
    ),
    make_vis(
        "vis-wazuh-rules",
        "告警类型 TOP 10",
        "按 rule.description 统计高频告警类型",
        "wazuh-alerts",
        vis_state("告警类型 TOP 10", "table", [
            {"id": "1", "enabled": True, "type": "count", "params": {}, "schema": "metric"},
            {"id": "2", "enabled": True, "type": "terms",
             "params": {"field": "rule.description.keyword", "orderBy": "1", "order": "desc", "size": 10},
             "schema": "bucket"},
        ], TBL),
    ),
    make_search(
        "search-wazuh-alerts",
        "Wazuh 告警详细记录",
        "wazuh-alerts",
        ["@timestamp", "agent.name", "rule.description", "rule.level",
         "rule.id", "location", "full_log"],
    ),
]

# ============================================================
# 更新后的 Dashboards
# ============================================================


def make_dashboard(did, title, panels, refs):
    return {
        "attributes": {
            "description": "",
            "hits": 0,
            "kibanaSavedObjectMeta": {
                "searchSourceJSON": json.dumps(
                    {"query": {"language": "kuery", "query": ""}, "filter": []},
                    **COMPACT,
                )
            },
            "optionsJSON": json.dumps(
                {
                    "useMargins": True,
                    "syncColors": False,
                    "syncCursor": True,
                    "syncTooltips": False,
                    "hidePanelTitles": False,
                },
                **COMPACT,
            ),
            "panelsJSON": json.dumps(panels, **COMPACT),
            "timeRestore": False,
            "title": title,
            "version": 1,
        },
        "coreMigrationVersion": "8.6.0",
        "id": did,
        "migrationVersion": {"dashboard": "8.0.0"},
        "references": refs,
        "type": "dashboard",
    }


# --- 安全态势总览 (新) ---
SEC_PANELS = [
    {
        "version": "8.6.0", "type": "visualization",
        "gridData": {"x": 0, "y": 0, "w": 24, "h": 15, "i": "a1"},
        "panelIndex": "a1", "embeddableConfig": {"enhancements": {}},
        "panelRefName": "panel_a1",
    },
    {
        "version": "8.6.0", "type": "visualization",
        "gridData": {"x": 24, "y": 0, "w": 12, "h": 15, "i": "a2"},
        "panelIndex": "a2", "embeddableConfig": {"enhancements": {}},
        "panelRefName": "panel_a2",
    },
    {
        "version": "8.6.0", "type": "visualization",
        "gridData": {"x": 36, "y": 0, "w": 12, "h": 15, "i": "a3"},
        "panelIndex": "a3", "embeddableConfig": {"enhancements": {}},
        "panelRefName": "panel_a3",
    },
    {
        "version": "8.6.0", "type": "visualization",
        "gridData": {"x": 0, "y": 15, "w": 24, "h": 15, "i": "a4"},
        "panelIndex": "a4", "embeddableConfig": {"enhancements": {}},
        "panelRefName": "panel_a4",
    },
    {
        "version": "8.6.0", "type": "visualization",
        "gridData": {"x": 24, "y": 15, "w": 24, "h": 15, "i": "a5"},
        "panelIndex": "a5", "embeddableConfig": {"enhancements": {}},
        "panelRefName": "panel_a5",
    },
    {
        "version": "8.6.0", "type": "search",
        "gridData": {"x": 0, "y": 30, "w": 48, "h": 18, "i": "a6"},
        "panelIndex": "a6", "embeddableConfig": {"enhancements": {}},
        "panelRefName": "panel_a6",
    },
]

SEC_REFS = [
    {"id": "vis-suricata-alert-timeline", "name": "panel_a1", "type": "visualization"},
    {"id": "vis-suricata-alert-signature", "name": "panel_a2", "type": "visualization"},
    {"id": "vis-suricata-alert-severity", "name": "panel_a3", "type": "visualization"},
    {"id": "vis-suricata-alert-srcip", "name": "panel_a4", "type": "visualization"},
    {"id": "vis-suricata-alert-dstport", "name": "panel_a5", "type": "visualization"},
    {"id": "search-suricata-alerts", "name": "panel_a6", "type": "search"},
]

DASHBOARD_SEC = make_dashboard(
    "dashboard-security", "安全态势总览", SEC_PANELS, SEC_REFS
)

# --- 蜜罐活动监控 (新) ---
HONEY_PANELS = [
    {
        "version": "8.6.0", "type": "visualization",
        "gridData": {"x": 0, "y": 0, "w": 24, "h": 14, "i": "b1"},
        "panelIndex": "b1", "embeddableConfig": {"enhancements": {}},
        "panelRefName": "panel_b1",
    },
    {
        "version": "8.6.0", "type": "visualization",
        "gridData": {"x": 24, "y": 0, "w": 12, "h": 14, "i": "b2"},
        "panelIndex": "b2", "embeddableConfig": {"enhancements": {}},
        "panelRefName": "panel_b2",
    },
    {
        "version": "8.6.0", "type": "visualization",
        "gridData": {"x": 36, "y": 0, "w": 12, "h": 14, "i": "b3"},
        "panelIndex": "b3", "embeddableConfig": {"enhancements": {}},
        "panelRefName": "panel_b3",
    },
    {
        "version": "8.6.0", "type": "visualization",
        "gridData": {"x": 0, "y": 14, "w": 24, "h": 12, "i": "b4"},
        "panelIndex": "b4", "embeddableConfig": {"enhancements": {}},
        "panelRefName": "panel_b4",
    },
    {
        "version": "8.6.0", "type": "visualization",
        "gridData": {"x": 24, "y": 14, "w": 24, "h": 12, "i": "b5"},
        "panelIndex": "b5", "embeddableConfig": {"enhancements": {}},
        "panelRefName": "panel_b5",
    },
    {
        "version": "8.6.0", "type": "search",
        "gridData": {"x": 0, "y": 26, "w": 48, "h": 18, "i": "b6"},
        "panelIndex": "b6", "embeddableConfig": {"enhancements": {}},
        "panelRefName": "panel_b6",
    },
    {
        "version": "8.6.0", "type": "search",
        "gridData": {"x": 0, "y": 44, "w": 48, "h": 18, "i": "b7"},
        "panelIndex": "b7", "embeddableConfig": {"enhancements": {}},
        "panelRefName": "panel_b7",
    },
]

HONEY_REFS = [
    {"id": "vis-cowrie-timeline", "name": "panel_b1", "type": "visualization"},
    {"id": "vis-cowrie-attack-types", "name": "panel_b2", "type": "visualization"},
    {"id": "vis-opencanary-event-types", "name": "panel_b3", "type": "visualization"},
    {"id": "vis-cowrie-srcip", "name": "panel_b4", "type": "visualization"},
    {"id": "vis-opencanary-srcip", "name": "panel_b5", "type": "visualization"},
    {"id": "search-cowrie-attacks", "name": "panel_b6", "type": "search"},
    {"id": "search-opencanary-attacks", "name": "panel_b7", "type": "search"},
]

DASHBOARD_HONEY = make_dashboard(
    "dashboard-honeypot", "蜜罐活动监控", HONEY_PANELS, HONEY_REFS
)

# --- OA 审计面板（不变） ---
OA_PANELS = [
    {
        "version": "8.6.0", "type": "visualization",
        "gridData": {"x": 0, "y": 0, "w": 24, "h": 15, "i": "c1"},
        "panelIndex": "c1", "embeddableConfig": {"enhancements": {}},
        "panelRefName": "panel_c1",
    },
    {
        "version": "8.6.0", "type": "visualization",
        "gridData": {"x": 24, "y": 0, "w": 12, "h": 15, "i": "c2"},
        "panelIndex": "c2", "embeddableConfig": {"enhancements": {}},
        "panelRefName": "panel_c2",
    },
    {
        "version": "8.6.0", "type": "search",
        "gridData": {"x": 0, "y": 15, "w": 48, "h": 15, "i": "c3"},
        "panelIndex": "c3", "embeddableConfig": {"enhancements": {}},
        "panelRefName": "panel_c3",
    },
]

OA_REFS = [
    {"id": "vis-oa-timeline", "name": "panel_c1", "type": "visualization"},
    {"id": "vis-oa-status", "name": "panel_c2", "type": "visualization"},
    {"id": "search-oa", "name": "panel_c3", "type": "search"},
]

DASHBOARD_OA = make_dashboard("dashboard-oa", "OA 审计面板", OA_PANELS, OA_REFS)

# --- 主机安全监控 (Wazuh) ---
WAZUH_PANELS = [
    {"version": "8.6.0", "type": "visualization",
     "gridData": {"x": 0, "y": 0, "w": 24, "h": 14, "i": "d1"},
     "panelIndex": "d1", "embeddableConfig": {"enhancements": {}},
     "panelRefName": "panel_d1"},
    {"version": "8.6.0", "type": "visualization",
     "gridData": {"x": 24, "y": 0, "w": 12, "h": 14, "i": "d2"},
     "panelIndex": "d2", "embeddableConfig": {"enhancements": {}},
     "panelRefName": "panel_d2"},
    {"version": "8.6.0", "type": "visualization",
     "gridData": {"x": 36, "y": 0, "w": 12, "h": 14, "i": "d3"},
     "panelIndex": "d3", "embeddableConfig": {"enhancements": {}},
     "panelRefName": "panel_d3"},
    {"version": "8.6.0", "type": "visualization",
     "gridData": {"x": 0, "y": 14, "w": 24, "h": 15, "i": "d4"},
     "panelIndex": "d4", "embeddableConfig": {"enhancements": {}},
     "panelRefName": "panel_d4"},
    {"version": "8.6.0", "type": "search",
     "gridData": {"x": 24, "y": 14, "w": 24, "h": 30, "i": "d5"},
     "panelIndex": "d5", "embeddableConfig": {"enhancements": {}},
     "panelRefName": "panel_d5"},
]

WAZUH_REFS = [
    {"id": "vis-wazuh-timeline", "name": "panel_d1", "type": "visualization"},
    {"id": "vis-wazuh-level", "name": "panel_d2", "type": "visualization"},
    {"id": "vis-wazuh-agents", "name": "panel_d3", "type": "visualization"},
    {"id": "vis-wazuh-rules", "name": "panel_d4", "type": "visualization"},
    {"id": "search-wazuh-alerts", "name": "panel_d5", "type": "search"},
]

DASHBOARD_WAZUH = make_dashboard("dashboard-wazuh", "主机安全监控", WAZUH_PANELS, WAZUH_REFS)


# ============================================================
# 组装并输出
# ============================================================

ALL_ENTRIES = (
    INDEX_PATTERNS
    + [make_search(obj_id, title, idx, cols, kql) for (obj_id, title, idx, cols, kql) in OLD_SEARCHES]
    + OLD_VIS
    + NEW_ALERT_VIS
    + NEW_ALERT_SEARCH
    + NEW_OC_VIS
    + NEW_CW_VIS
    + NEW_WAZUH
    + [DASHBOARD_SEC, DASHBOARD_HONEY, DASHBOARD_OA, DASHBOARD_WAZUH]
)

for entry in ALL_ENTRIES:
    print(ndjson(entry))
