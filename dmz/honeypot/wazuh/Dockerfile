FROM python:3.11-slim

# 不用 apt-get，纯 pip 安装（仅需 requests 用于日志输出）
RUN pip install --no-cache-dir --timeout=120 --default-timeout=120 \
    requests

RUN mkdir -p /var/log/honeypot /var/log/cowrie /var/log/opencanary /var/ossec

COPY wazuh/monitor.py /monitor.py
RUN chmod +x /monitor.py

CMD ["python3", "/monitor.py"]
