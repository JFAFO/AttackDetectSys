# 信息安全综合实验 — 企业网络安全攻防演练平台

基于 Docker 的企业网络安全攻防演练平台，模拟真实企业网络拓扑（外网/DMZ/内网/SOC 四层安全域），部署多层次的攻击检测、防御和溯源体系。

## 快速开始

```bash
# 构建并启动
docker compose build
docker compose down -v
docker compose up -d

# 访问
# Kibana:  http://localhost:5601  (Dashboard → 安全态势总览)
# DVWA:   http://localhost:8080/dvwa/  (admin / password)
# OA:     http://localhost:5000/

# 运行攻击模拟
bash test/attack-dmz.sh        # DMZ 攻击（SQL注入/蜜罐交互）
bash test/attack-internal.sh   # 内网攻击（横向移动/数据窃取）
```

## 架构

```
Internet → ext-gw (Suricata+Zeek) → DMZ (Web+蜜罐) → int-fw (Suricata+iptables) → Office (OA+MySQL)
                                                                                    → SOC (ELK+Wazuh)
```

- **4 层网络**: Internet / DMZ (低安全域) / Office (高安全域) / SOC (管理域)
- **9 台容器**: ext-gw, int-fw, web, honeypot-cowrie, honeypot-opencanary, oa, mysql, soc-elasticsearch/kibana/logstash/wazuh
- **检测体系**: Suricata×2（南北向+东西向）+ Wazuh×4（主机行为）+ Cowrie+OpenCanary（蜜罐）+ ELK（溯源）

## 技术栈

| 类别 | 工具 |
|------|------|
| 网络 IDS | Suricata 8.0.6 ×2 |
| 流量分析 | Zeek 7.0 |
| 主机 IDS | Wazuh 4.13.0 (4 Agent) |
| 日志管道 | Elasticsearch + Logstash + Kibana 8.6.0 + Filebeat |
| 蜜罐 | Cowrie 2.6.0 (SSH) + OpenCanary 0.9.0 (多协议) |
| 漏洞靶场 | DVWA 1.10 |
| 办公系统 | Flask OA (Python 3.11) |
| 数据库 | MySQL 8.0 |
| 防火墙 | iptables (Ubuntu 22.04) |
| 编排 | Docker Compose v2 |

## 目录结构

```
code/
├── docker-compose.yml        # 顶层编排
├── external-gateway/          # 外网网关 (Suricata 南北向 + Zeek)
├── internal-firewall/         # 内网防火墙 (Suricata 东西向 + iptables)
├── dmz/                       # DMZ (Web DVWA + Honeypot Cowrie/OpenCanary)
├── office/                    # Office (OA 系统 + MySQL)
├── soc/                       # SOC (ELK + Wazuh Manager + Kibana Dashboard)
├── test/                      # 攻击模拟脚本
├── doc/                       # 项目文档
│   ├── 项目说明.md             # 详细项目说明
│   └── 溯源分析方法.md         # 攻击溯源分析方法
└── README.md
```

## 文档

- [项目说明](doc/项目说明.md) — 完整的架构设计、部署指南、攻击演示、Debug 记录
- [溯源分析方法](doc/溯源分析方法.md) — 跨数据源关联分析、攻击时间线重建、攻击者画像

## 环境要求

- Windows 10/11 + WSL2 + Docker Desktop 4.x
- 8GB+ 内存, 20GB+ 磁盘
- Docker 命令使用 `docker.exe`（WSL 环境）

## License

MIT
