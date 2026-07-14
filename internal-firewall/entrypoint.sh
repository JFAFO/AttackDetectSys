#!/bin/bash
set -e

echo "=========================================="
echo "Internal Firewall Initializing..."
echo "=========================================="

# 按子网自动识别网卡（Docker 网络名 vs ethX 顺序不一致）
DMZ_IFACE=""
OFFICE_IFACE=""
SOC_IFACE=""
for iface in $(ip -o link show | awk -F': ' '{print $2}' | grep eth | sed 's/@.*//'); do
    subnet=$(ip -o addr show $iface | awk '{print $4}' | head -1)
    case "$subnet" in
        10.20.*) DMZ_IFACE=$iface ;;
        10.30.*) OFFICE_IFACE=$iface ;;
        10.40.*) SOC_IFACE=$iface ;;
    esac
done

DMZ_IP=$(ip -o addr show $DMZ_IFACE | awk '{print $4}' | cut -d/ -f1)
OFFICE_IP=$(ip -o addr show $OFFICE_IFACE | awk '{print $4}' | cut -d/ -f1)
SOC_IP=$(ip -o addr show $SOC_IFACE | awk '{print $4}' | cut -d/ -f1)

echo "DMZ Interface ($DMZ_IFACE): $DMZ_IP"
echo "Office Interface ($OFFICE_IFACE): $OFFICE_IP"
echo "SOC Interface ($SOC_IFACE): $SOC_IP"

# 启用IP转发
echo "Enabling IP forwarding..."
sysctl -w net.ipv4.ip_forward=1
echo 1 > /proc/sys/net/ipv4/ip_forward

# 加载iptables内核模块
modprobe iptable_nat || true
modprobe ip_conntrack || true
modprobe nf_conntrack || true

# 应用防火墙规则（传入检测到的网卡名）
echo "Applying iptables rules..."
if [ -f /etc/iptables/rules.sh ]; then
    bash /etc/iptables/rules.sh "$DMZ_IFACE" "$OFFICE_IFACE" "$SOC_IFACE"
else
    echo "WARNING: iptables rules file not found!"
fi

# 保存iptables规则
iptables-save > /etc/iptables/rules.v4

# === 跨网段 NAT：使 DMZ↔Office 流量经 int-fw 转发，无需对端路由 ===
echo "Configuring cross-subnet MASQUERADE..."
iptables -t nat -A POSTROUTING -s 10.20.0.0/24 -d 10.30.0.0/24 -o $OFFICE_IFACE -j MASQUERADE
iptables -t nat -A POSTROUTING -s 10.30.0.0/24 -d 10.20.0.0/24 -o $DMZ_IFACE -j MASQUERADE
# 允许 ext-gw(10.20.0.5) 直接访问 Office（用于攻击测试）
iptables -I FORWARD 4 -s 10.20.0.5 -d 10.30.0.0/24 -j ACCEPT

# 修复 Suricata 日志目录权限（volume 重建后属主为 suricata:suricata，root drop caps 后无法写入）
chown root:root /var/log/suricata/ 2>/dev/null || chmod 777 /var/log/suricata/

# 配置 Suricata - 监听所有三个网卡
echo "Configuring Suricata..."
if [ -f /etc/suricata/suricata.yaml ]; then
    echo "Suricata configuration found (pcap multi-interface mode for eth0/eth1/eth2)."
fi

# 启动 Filebeat
echo "Starting Filebeat..."
filebeat -e -c /etc/filebeat/filebeat.yaml --strict.perms=false &

# 等待Filebeat启动
sleep 2

if [ ! -f /etc/suricata/classification.config ]; then
    cat > /etc/suricata/classification.config <<'EOF'
config classification: not-suspicious,Not Suspicious Traffic,3
config classification: attempted-recon,Attempted Information Leak,2
config classification: attempted-dos,Attempted Denial of Service,2
config classification: attempted-admin,Attempted Administrator Privilege Gain,1
config classification: successful-admin,Successful Administrator Privilege Gain,1
config classification: web-application-attack,Web Application Attack,1
config classification: policy-violation,Policy Violation,2
config classification: sql-injection,SQL Injection Attack,1
config classification: xss,Cross-Site Scripting (XSS) Attack,1
config classification: malware-cnc,Malware Command and Control Activity,2
EOF
    echo "classification.config created."
fi

# 启动 Suricata（监听所有三个网卡）
echo "Starting Suricata on all interfaces (DMZ/Office/SOC)..."
rm -f /var/run/suricata.pid
suricata -c /etc/suricata/suricata.yaml --pcap -D

# 等待Suricata启动
sleep 10

# 检查Suricata状态
if pgrep -x "suricata" > /dev/null; then
    echo "Suricata started successfully on eth0, eth1, eth2"
fi

echo "=========================================="
echo "Internal Firewall is ready!"
echo "=========================================="
echo "Services running:"
echo "  - Suricata (IDS) on eth0 (DMZ)"
echo "  - Suricata (IDS) on eth1 (Office)"
echo "  - Suricata (IDS) on eth2 (SOC)"
echo "  - Filebeat (log shipping) to SOC"
echo ""
echo "Log locations:"
echo "  - Suricata: /var/log/suricata/eve.json"
echo "  - Filebeat: /var/log/filebeat/"
echo "=========================================="

# 显示防火墙规则摘要
echo ""
echo "Current firewall rules summary:"
iptables -L FORWARD -n -v --line-numbers | head -20

# 保持容器运行
tail -f /dev/null
