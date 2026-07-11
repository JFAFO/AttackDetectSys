# ============================================
# Zeek Local Configuration – Traffic Analysis
# ============================================

# ---------- 日志输出 ----------
# 启用 JSON 格式（所有日志将以 JSON 输出）
@load policy/tuning/json-logs

# ---------- 协议分析 ----------
@load base/protocols/http
@load base/protocols/dns
@load base/protocols/ssl
@load base/protocols/smtp
@load base/protocols/ftp
@load base/protocols/ssh
@load base/protocols/mysql


# ---------- 安全检测 ----------
# 检测 SQL 注入（通过 URI 特征）
@load policy/protocols/http/detect-sql-injection

# ---------- 基本设置 ----------
# 让 Zeek 进程在脚本执行完后保持运行（默认即如此）
redef exit_only_after_terminate = F;

# 过滤掉 SSH 连接日志，减少噪音（可选）
redef restrict_filters = {
    ["not-ssh"] = "not port 22"
};
