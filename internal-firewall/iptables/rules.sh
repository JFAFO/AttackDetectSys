#!/bin/bash

# ============================================
# Internal Firewall - iptables Rules
# 职责：东西向流量访问控制，隔离安全域
# 参数：$1=DMZ接口名 $2=Office接口名 $3=SOC接口名
# ============================================

DMZ=${1:-eth0}
OFFICE=${2:-eth1}
SOC=${3:-eth2}

echo "Using interfaces: DMZ=$DMZ  Office=$OFFICE  SOC=$SOC"

# 清理现有规则
iptables -F
iptables -t nat -F
iptables -t mangle -F

# 设置默认策略（DROP）
iptables -P INPUT DROP
iptables -P FORWARD DROP
iptables -P OUTPUT ACCEPT

# 允许本地回环
iptables -A INPUT -i lo -j ACCEPT

# ============================================
# 允许已建立连接（状态检测）
# ============================================
iptables -A INPUT -m state --state ESTABLISHED,RELATED -j ACCEPT
iptables -A FORWARD -m state --state ESTABLISHED,RELATED -j ACCEPT

# ============================================
# 允许 ICMP（便于排障）
# ============================================
iptables -A INPUT -p icmp -j ACCEPT
iptables -A FORWARD -p icmp -j ACCEPT

# ============================================
# 允许管理访问防火墙自身
# ============================================
# 允许来自DMZ、Office、SOC的SSH访问（便于管理）
iptables -A INPUT -i $DMZ -p tcp --dport 22 -s 10.20.0.0/24 -j ACCEPT
iptables -A INPUT -i $OFFICE -p tcp --dport 22 -s 10.30.0.0/24 -j ACCEPT
iptables -A INPUT -i $SOC -p tcp --dport 22 -s 10.40.0.0/24 -j ACCEPT

# ============================================
# ============================================
# 第一部分：DMZ → Office（严格控制）
# ============================================

# --- 业务必需 ---
# Web → MySQL (3306)
iptables -A FORWARD -i $DMZ -o $OFFICE -s 10.20.0.10 -d 10.30.0.20 -p tcp --dport 3306 -j ACCEPT

# Web → OA (5000)
iptables -A FORWARD -i $DMZ -o $OFFICE -s 10.20.0.10 -d 10.30.0.10 -p tcp --dport 5000 -j ACCEPT

# --- 明确拒绝 ---
# 拒绝 Web → MySQL 非业务端口
iptables -A FORWARD -i $DMZ -o $OFFICE -s 10.20.0.10 -d 10.30.0.20 -p tcp --dport 22 -j LOG --log-prefix "FW-DROP-WEB-MYSQL-SSH: "
iptables -A FORWARD -i $DMZ -o $OFFICE -s 10.20.0.10 -d 10.30.0.20 -p tcp --dport 22 -j DROP

# 拒绝 Web → OA 非业务端口
iptables -A FORWARD -i $DMZ -o $OFFICE -s 10.20.0.10 -d 10.30.0.10 -p tcp --dport 22 -j LOG --log-prefix "FW-DROP-WEB-OA-SSH: "
iptables -A FORWARD -i $DMZ -o $OFFICE -s 10.20.0.10 -d 10.30.0.10 -p tcp --dport 22 -j DROP

iptables -A FORWARD -i $DMZ -o $OFFICE -s 10.20.0.10 -d 10.30.0.10 -p tcp --dport 445 -j LOG --log-prefix "FW-DROP-WEB-OA-SMB: "
iptables -A FORWARD -i $DMZ -o $OFFICE -s 10.20.0.10 -d 10.30.0.10 -p tcp --dport 445 -j DROP

iptables -A FORWARD -i $DMZ -o $OFFICE -s 10.20.0.10 -d 10.30.0.10 -p tcp --dport 139 -j LOG --log-prefix "FW-DROP-WEB-OA-NETBIOS: "
iptables -A FORWARD -i $DMZ -o $OFFICE -s 10.20.0.10 -d 10.30.0.10 -p tcp --dport 139 -j DROP

# 拒绝 Web → OA 所有其他端口（默认）
iptables -A FORWARD -i $DMZ -o $OFFICE -s 10.20.0.10 -d 10.30.0.10 -j LOG --log-prefix "FW-DROP-WEB-OA-OTHER: "
iptables -A FORWARD -i $DMZ -o $OFFICE -s 10.20.0.10 -d 10.30.0.10 -j DROP

# --- 批量拒绝 DMZ → Office（除已放行的） ---
iptables -A FORWARD -i $DMZ -o $OFFICE -s 10.20.0.0/24 -d 10.30.0.0/24 -j LOG --log-prefix "FW-DROP-DMZ-OFFICE: "
iptables -A FORWARD -i $DMZ -o $OFFICE -s 10.20.0.0/24 -d 10.30.0.0/24 -j DROP

# ============================================
# 第二部分：DMZ → SOC（日志采集）
# ============================================

# --- 允许日志推送 ---
# 允许所有DMZ主机 → SOC :5044 (Filebeat → Logstash)
iptables -A FORWARD -i $DMZ -o $SOC -s 10.20.0.0/24 -d 10.40.0.11 -p tcp --dport 5044 -j ACCEPT

# 允许所有DMZ主机 → SOC :1514 (Wazuh Agent → Manager)
iptables -A FORWARD -i $DMZ -o $SOC -s 10.20.0.0/24 -d 10.40.0.13 -p tcp --dport 1514 -j ACCEPT

# 允许所有DMZ主机 → SOC :1515 (Wazuh Agent 注册 → Manager authd)
iptables -A FORWARD -i $DMZ -o $SOC -s 10.20.0.0/24 -d 10.40.0.13 -p tcp --dport 1515 -j ACCEPT

# --- 拒绝 DMZ → SOC 其他端口 ---
iptables -A FORWARD -i $DMZ -o $SOC -s 10.20.0.0/24 -d 10.40.0.0/24 -j LOG --log-prefix "FW-DROP-DMZ-SOC: "
iptables -A FORWARD -i $DMZ -o $SOC -s 10.20.0.0/24 -d 10.40.0.0/24 -j DROP

# ============================================
# 第三部分：Office → SOC（日志采集）
# ============================================

# --- 允许日志推送 ---
# Office → SOC :5044 (Filebeat → Logstash)
iptables -A FORWARD -i $OFFICE -o $SOC -s 10.30.0.0/24 -d 10.40.0.11 -p tcp --dport 5044 -j ACCEPT

# Office → SOC :1514 (Wazuh Agent → Manager)
iptables -A FORWARD -i $OFFICE -o $SOC -s 10.30.0.0/24 -d 10.40.0.13 -p tcp --dport 1514 -j ACCEPT

# Office → SOC :1515 (Wazuh Agent 注册 → Manager authd)
iptables -A FORWARD -i $OFFICE -o $SOC -s 10.30.0.0/24 -d 10.40.0.13 -p tcp --dport 1515 -j ACCEPT

# --- 拒绝 Office → SOC 其他端口 ---
iptables -A FORWARD -i $OFFICE -o $SOC -s 10.30.0.0/24 -d 10.40.0.0/24 -j LOG --log-prefix "FW-DROP-OFFICE-SOC: "
iptables -A FORWARD -i $OFFICE -o $SOC -s 10.30.0.0/24 -d 10.40.0.0/24 -j DROP

# ============================================
# 第四部分：SOC → DMZ/Office（禁止主动连接）
# ============================================

# SOC → DMZ - 全部拒绝
iptables -A FORWARD -i $SOC -o $DMZ -s 10.40.0.0/24 -d 10.20.0.0/24 -j LOG --log-prefix "FW-DROP-SOC-DMZ: "
iptables -A FORWARD -i $SOC -o $DMZ -s 10.40.0.0/24 -d 10.20.0.0/24 -j DROP

# SOC → Office - 全部拒绝
iptables -A FORWARD -i $SOC -o $OFFICE -s 10.40.0.0/24 -d 10.30.0.0/24 -j LOG --log-prefix "FW-DROP-SOC-OFFICE: "
iptables -A FORWARD -i $SOC -o $OFFICE -s 10.40.0.0/24 -d 10.30.0.0/24 -j DROP

# ============================================
# 第五部分：DMZ内部限制（防止横向移动）
# ============================================

# Web → Honeypot - 拒绝（防止Web被攻陷后横向移动）
iptables -A FORWARD -i $DMZ -o $DMZ -s 10.20.0.10 -d 10.20.0.20 -j LOG --log-prefix "FW-DROP-WEB-HONEYPOT: "
iptables -A FORWARD -i $DMZ -o $DMZ -s 10.20.0.10 -d 10.20.0.20 -j DROP

# Honeypot → Web - 拒绝
iptables -A FORWARD -i $DMZ -o $DMZ -s 10.20.0.20 -d 10.20.0.10 -j LOG --log-prefix "FW-DROP-HONEYPOT-WEB: "
iptables -A FORWARD -i $DMZ -o $DMZ -s 10.20.0.20 -d 10.20.0.10 -j DROP

# ============================================
# 第六部分：特殊规则 - 攻击溯源标签
# ============================================

# 为数据外传流量添加标记（用于Suricata检测）
# 这允许Suricata通过netflow或带标记的包检测数据外传
iptables -t mangle -A FORWARD -m conntrack --ctstate NEW -j CONNMARK --set-mark 0x1
iptables -t mangle -A FORWARD -m mark --mark 0x1 -j LOG --log-prefix "FW-NEW-CONNECTION: "

# ============================================
# 第七部分：速率限制（防止DoS）
# ============================================

# 限制每个源IP到Web的并发连接数
iptables -A FORWARD -p tcp --syn -d 10.20.0.10 --dport 80 -m connlimit --connlimit-above 100 --connlimit-mask 32 -j LOG --log-prefix "FW-DROP-CONNLIMIT: "
iptables -A FORWARD -p tcp --syn -d 10.20.0.10 --dport 80 -m connlimit --connlimit-above 100 --connlimit-mask 32 -j DROP

# ============================================
# 第八部分：日志审计
# ============================================

# 记录所有被拒绝的转发流量（用于安全审计）
iptables -A FORWARD -j LOG --log-prefix "FW-DROP-ALL: " --log-level 4 --log-tcp-sequence --log-tcp-options --log-ip-options

echo "=========================================="
echo "Internal Firewall iptables rules applied."
echo "=========================================="

# 显示规则统计
echo ""
echo "Rule statistics:"
iptables -L FORWARD -n -v | grep -v "Chain\|pkts"