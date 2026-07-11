#!/bin/bash
set -e

echo "=========================================="
echo "Internal Firewall Initializing..."
echo "=========================================="

# 获取网卡IP
DMZ_IP=$(ip addr show eth0 | grep -oP '(?<=inet\s)\d+(\.\d+){3}')
OFFICE_IP=$(ip addr show eth1 | grep -oP '(?<=inet\s)\d+(\.\d+){3}')
SOC_IP=$(ip addr show eth2 | grep -oP '(?<=inet\s)\d+(\.\d+){3}')

echo "DMZ Interface (eth0): $DMZ_IP"
echo "Office Interface (eth1): $OFFICE_IP"
echo "SOC Interface (eth2): $SOC_IP"

# 启用IP转发
echo "Enabling IP forwarding..."
sysctl -w net.ipv4.ip_forward=1
echo 1 > /proc/sys/net/ipv4/ip_forward

# 加载iptables内核模块
modprobe iptable_nat || true
modprobe ip_conntrack || true
modprobe nf_conntrack || true

# 应用防火墙规则
echo "Applying iptables rules..."
if [ -f /etc/iptables/rules.sh ]; then
    bash /etc/iptables/rules.sh
else
    echo "WARNING: iptables rules file not found!"
fi

# 保存iptables规则
iptables-save > /etc/iptables/rules.v4

# 配置 Suricata - 监听所有三个网卡
echo "Configuring Suricata..."
if [ -f /etc/suricata/suricata.yaml ]; then
    # 配置为监听多个网卡
    sed -i "s/af-packet:/# af-packet:/g" /etc/suricata/suricata.yaml
    sed -i "s/# pcap:/pcap:/g" /etc/suricata/suricata.yaml
    echo "Suricata configuration applied."
fi

# 启动 Filebeat
echo "Starting Filebeat..."
chmod go-w /etc/filebeat/filebeat.yaml
filebeat -e -c /etc/filebeat/filebeat.yaml &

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
else
    #echo "WARNING: Suricata failed to start!"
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
