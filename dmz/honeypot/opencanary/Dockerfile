FROM python:3.11-slim

RUN apt-get update && apt-get install -y --no-install-recommends openssh-client && rm -rf /var/lib/apt/lists/*

RUN pip install --no-cache-dir --timeout=120 --default-timeout=120 \
    opencanary

RUN mkdir -p /var/log/opencanary /etc/opencanaryd \
    && mkdir -p /usr/local/lib/python3.11/site-packages/opencanary/modules/data/http/skin/basicLogin \
    && printf '<!DOCTYPE html>\n<html><head><meta http-equiv="refresh" content="0;url=/login"></head><body></body></html>\n' \
       > /usr/local/lib/python3.11/site-packages/opencanary/modules/data/http/skin/basicLogin/redirect.html

COPY opencanary/opencanary.conf /etc/opencanaryd/opencanary.conf
COPY opencanary/opencanary-launcher.py /opencanary-launcher.py

EXPOSE 80 443 3306 21 445 22 23

CMD ["python3", "/opencanary-launcher.py"]