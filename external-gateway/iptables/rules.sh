#!/bin/bash

# ============================================
# External Gateway Firewall Rules
# ============================================

# 清理现有规则（保留默认链）
iptables -F
iptables -t nat -F
iptables -t mangle -F

# 设置默认策略
iptables -P INPUT DROP
iptables -P FORWARD DROP
iptables -P OUTPUT ACCEPT

# 允许本地回环
iptables -A INPUT -i lo -j ACCEPT

# ============================================
# 允许已建立连接
# ============================================
iptables -A INPUT -m state --state ESTABLISHED,RELATED -j ACCEPT
iptables -A FORWARD -m state --state ESTABLISHED,RELATED -j ACCEPT

# ============================================
# 允许 ICMP (便于排障)
# ============================================
iptables -A INPUT -p icmp -j ACCEPT
iptables -A FORWARD -p icmp -j ACCEPT

# ============================================
# DNAT: 将外部请求转发到DMZ Web服务器
# ============================================
# Web HTTP (80)
iptables -t nat -A PREROUTING -i eth0 -p tcp --dport 80 -j DNAT --to-destination 10.20.0.10:80
iptables -A FORWARD -i eth0 -o eth1 -p tcp --dport 80 -d 10.20.0.10 -j ACCEPT

# Web HTTPS (443)
iptables -t nat -A PREROUTING -i eth0 -p tcp --dport 443 -j DNAT --to-destination 10.20.0.10:443
iptables -A FORWARD -i eth0 -o eth1 -p tcp --dport 443 -d 10.20.0.10 -j ACCEPT

# ============================================
# 允许外网访问网关自身的SSH（管理用，仅限特定IP）
# ============================================
# 请根据实际情况修改允许的IP段
# iptables -A INPUT -i eth0 -p tcp --dport 22 -s 10.10.0.0/24 -j ACCEPT
iptables -A INPUT -i eth1 -p tcp --dport 22 -s 10.20.0.0/24 -j ACCEPT

# ============================================
# 拒绝规则（明确拒绝）
# ============================================
# 拒绝外网直接访问DMZ SSH
iptables -A FORWARD -i eth0 -o eth1 -p tcp --dport 22 -d 10.20.0.10 -j DROP

# 拒绝外网访问蜜罐（任何端口）
iptables -A FORWARD -i eth0 -o eth1 -p tcp -d 10.20.0.20 -j DROP
iptables -A FORWARD -i eth0 -o eth1 -p udp -d 10.20.0.20 -j DROP

# 拒绝外网访问Office网段
iptables -A FORWARD -i eth0 -o eth1 -d 10.30.0.0/24 -j DROP

# 拒绝外网访问SOC网段
iptables -A FORWARD -i eth0 -o eth1 -d 10.40.0.0/24 -j DROP

# ============================================
# SNAT: 为转发流量做源地址转换
# ============================================
iptables -t nat -A POSTROUTING -o eth0 -j MASQUERADE
iptables -t nat -A POSTROUTING -o eth1 -j MASQUERADE

# ============================================
# 日志记录（记录被拒绝的流量，便于分析）
# ============================================
iptables -A INPUT -j LOG --log-prefix "IPTABLES-INPUT-DROP: " --log-level 4
iptables -A FORWARD -j LOG --log-prefix "IPTABLES-FORWARD-DROP: " --log-level 4

echo "iptables rules applied successfully."

# 显示当前规则
echo ""
echo "Current NAT rules:"
iptables -t nat -L -n -v

echo ""
echo "Current FORWARD rules:"
iptables -L FORWARD -n -v

echo ""
echo "Current INPUT rules:"
iptables -L INPUT -n -v