FROM ubuntu:22.04

# 设置非交互式安装
ENV DEBIAN_FRONTEND=noninteractive

# 安装基础工具
RUN apt-get update && apt-get install -y \
    curl \
    wget \
    vim \
    net-tools \
    iproute2 \
    iptables \
    tcpdump \
    tshark \
    python3 \
    python3-pip \
    && rm -rf /var/lib/apt/lists/*

# 安装 Suricata
RUN apt-get update && apt-get install -y \
    software-properties-common \
    && add-apt-repository ppa:oisf/suricata-stable \
    && apt-get update \
    && apt-get install -y suricata \
    && rm -rf /var/lib/apt/lists/*

# 安装 Filebeat
RUN curl -fsSL https://artifacts.elastic.co/GPG-KEY-elasticsearch | apt-key add - \
    && echo "deb https://artifacts.elastic.co/packages/7.x/apt stable main" | tee /etc/apt/sources.list.d/elastic-7.x.list \
    && apt-get update \
    && apt-get install -y filebeat \
    && rm -rf /var/lib/apt/lists/*

# 安装 Python 依赖
RUN pip3 install netaddr scapy

# 创建必要的目录
RUN mkdir -p /var/log/suricata /var/log/filebeat

# 复制启动脚本
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

# 复制配置文件
COPY suricata/ /etc/suricata/
COPY iptables/ /etc/iptables/
COPY filebeat/ /etc/filebeat/

WORKDIR /root

CMD ["/entrypoint.sh"]