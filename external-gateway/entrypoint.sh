#!/bin/bash
set -e

echo "=========================================="
echo "External Gateway Initializing..."
echo "=========================================="

# 获取网卡IP
EXT_IP=$(ip addr show eth0 | grep -oP '(?<=inet\s)\d+(\.\d+){3}')
INT_IP=$(ip addr show eth1 | grep -oP '(?<=inet\s)\d+(\.\d+){3}')

echo "External Interface (eth0): $EXT_IP"
echo "Internal Interface (eth1): $INT_IP"

# 启用IP转发
echo "Enabling IP forwarding..."
sysctl -w net.ipv4.ip_forward=1
echo 1 > /proc/sys/net/ipv4/ip_forward

# 加载iptables内核模块
modprobe iptable_nat || true
modprobe ip_conntrack || true

# 应用防火墙规则
echo "Applying iptables rules..."
if [ -f /etc/iptables/rules.sh ]; then
    bash /etc/iptables/rules.sh
else
    echo "WARNING: iptables rules file not found!"
fi

# 保存iptables规则（可选，用于持久化）
iptables-save > /etc/iptables/rules.v4

# 配置 Suricata
echo "Configuring Suricata..."
if [ -f /etc/suricata/suricata.yaml ]; then
    # ... 原有的 sed 命令 ...
    sed -i "s/af-packet:/# af-packet:/g" /etc/suricata/suricata.yaml
    sed -i "s/# pcap:/pcap:/g" /etc/suricata/suricata.yaml
    sed -i "s/# - interface: eth0/- interface: eth0/g" /etc/suricata/suricata.yaml
    sed -i "s/#   bpf-filter:/  bpf-filter:/g" /etc/suricata/suricata.yaml



    echo "Suricata configuration applied."
else
    echo "WARNING: Suricata config not found!"
fi


# 启动 Filebeat
echo "Starting Filebeat..."
chmod go-w /etc/filebeat/filebeat.yml
filebeat -e -c /etc/filebeat/filebeat.yml &

# 等待一下让Filebeat启动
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

# 启动 Suricata（在外部网卡上监听）
echo "Starting Suricata on eth0 (external interface)..."
rm -f /var/run/suricata.pid
mkdir -p /var/log/suricata
chown root:root /var/log/suricata
suricata -c /etc/suricata/suricata.yaml --pcap -D

# 等待Suricata启动
sleep 10

# 检查Suricata状态
if pgrep -x "suricata" > /dev/null; then
    echo "Suricata started successfully on eth0"
else
    #echo "WARNING: Suricata failed to start!"
fi

# 启动 Zeek（在外部网卡上监听）
echo "Starting Zeek on eth0 (external interface)..."
# 检查 zeek 命令是否存在
if command -v zeek >/dev/null 2>&1; then
    zeek -i eth0 /opt/zeek/share/zeek/site/local.zeek &
    sleep 3
    if pgrep -f "zeek.*eth0" > /dev/null; then
        echo "Zeek started successfully on eth0"
    else
        echo "WARNING: Zeek failed to start!"
    fi
else
    echo "WARNING: zeek command not found, skipping Zeek start."
fi

# 等待Zeek启动
sleep 3

# 检查Zeek状态
if pgrep -f "zeek.*eth0" > /dev/null; then
    echo "Zeek started successfully on eth0"
else
    echo "WARNING: Zeek failed to start!"
fi

echo "=========================================="
echo "External Gateway is ready!"
echo "=========================================="
echo "Services running:"
echo "  - Suricata (IDS) on eth0 (external)"
echo "  - Zeek (traffic analysis) on eth0"
echo "  - Filebeat (log shipping) to SOC"
echo ""
echo "Log locations:"
echo "  - Suricata: /var/log/suricata/eve.json"
echo "  - Zeek: /opt/zeek/logs/"
echo "  - Filebeat: /var/log/filebeat/"
echo "=========================================="

# 保持容器运行
tail -f /dev/null
