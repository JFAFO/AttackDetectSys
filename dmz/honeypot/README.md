# Honeypot System - dmz/honeypot

���� Docker Compose ���۹�ϵͳ�������� DMZ �������ڲ���ͷ�����������Ϊ��

## �ܹ�����

| ��� | IP | ���� |
|------|-----|------|
| Cowrie | 10.20.0.20 | �߽��� SSH/Telnet �۹ޣ�ģ����ʵ shell ���� |
| OpenCanary | 10.20.0.21 | ��Э���۹� (HTTP/HTTPS/MySQL/FTP/SMB) |
| Filebeat | 10.20.0.22 | ��־�ɼ� sidecar�������� SOC :5044 |
| Wazuh Agent | 10.20.0.23 | ������� sidecar������ SOC :1514 |

## Ŀ¼�ṹ

```
honeypot/
  compose.yaml              # Docker Compose ����
  cowrie/
    cowrie.cfg               # Cowrie ����
    userdb.txt                # ģ���û�ƾ��
  opencanary/
    opencanary.conf           # OpenCanary ����
  filebeat/
    filebeat.yml              # Filebeat ����
  wazuh/
    Dockerfile                # Wazuh Agent �����ļ�
    ossec.conf                # Wazuh Agent ����
    entrypoint.sh             # Wazuh Agent ����ű�
  scripts/
    auto-recovery.sh          # �Զ��ָ��ű�
  README.md                   # ���ļ�
```

## �������

### ǰ������

- Docker Engine 24+
- Docker Compose v2.20+

### ����۹�

```bash
cd dmz/honeypot
docker compose up -d
docker compose ps
```

### ���ӵ��۹�

�� DMZ ������������

```bash
# SSH ���ӵ� Cowrie����ͻ��˰汾��������Ӧ������ Telnet �� dbclient��
ssh root@10.20.0.20 -p 2222
# ����: password123����� cowrie/userdb.txt��

# ��ʹ�� Dropbear �ͻ��ˣ������Ը��ã�
dbclient root@10.20.0.20 -p 2222

# Telnet ���ӣ��Ƽ�����������ѣ�
telnet 10.20.0.20 2223

# HTTP ���� OpenCanary
curl http://10.20.0.21:80

# MySQL ����
mysql -h 10.20.0.21 -u root -p
```

> **ע��**���߰汾 SSH �ͻ��ˣ�OpenSSH 10.0+��Dropbear 2025+���� Cowrie ���ڼ������⣬��¼��֤�ɹ���α Shell ��������ʾ������ʱ���������س����ɣ���ֱ��ʹ�� Telnet ��֤��

### ֹͣ�۹�

```bash
docker compose down -v
```

## ������֤

������ͨ�����·�ʽ������֤�۹��Ƿ�����������

### ��֤ Cowrie SSH

```bash
docker exec honeypot-cowrie python3 -c "import socket; s=socket.socket(); s.settimeout(5); s.connect(('127.0.0.1', 2222)); print('SSH Banner:', s.recv(200))"
# Ԥ�����: SSH-2.0-OpenSSH_8.9p1 Ubuntu-3ubuntu0.10
```

### ��֤ Cowrie Telnet

```bash
python3 -c "import telnetlib; tn=telnetlib.Telnet('127.0.0.1', 2223, timeout=5); print('Telnet:', tn.read_some())"
# Ԥ�����: b'login: '
```

### ��֤ OpenCanary HTTP

```bash
curl -v http://127.0.0.1:80 2>&1 | head -5
# Ԥ��: ���� 500������Ӧ����ʾ�۹��ڹ�����
```

### ��֤��¼��־

```bash
docker logs honeypot-cowrie 2>&1 | grep "login.success"
# Ԥ��: ��� cowrie.login.success �¼����û��� root������ password123��
```

## ��־���

### ��־·��

| ��־Դ | �ļ�·�� | ��ʽ | �ɼ���ʽ |
|-------|---------|------|---------|
| Cowrie | /var/log/cowrie/cowrie.json | Cowrie JSON (ÿ��һ��) | Filebeat ���ļ� |
| OpenCanary | /var/log/opencanary/opencanary.log | OpenCanary JSON (ÿ��һ��) | Filebeat ���ļ� |

### ��־����

Cowrie JSON �� OpenCanary JSON �� Filebeat ͨ�� TCP 5044 ������ SOC Logstash�����մ��� Elasticsearch��
Wazuh Agent ͨ�� TCP 1514 ���� SOC Wazuh Manager���ϱ�������Ϊ������ݡ�

### ��־�¼�����

Cowrie:
- cowrie.login.success / cowrie.login.failed - SSH ��¼�¼�
- cowrie.command.input - ����ִ�м�¼
- cowrie.session.connect / cowrie.session.disconnect - �Ự�¼�
- cowrie.direct-tcpip.request - ��վ���ӳ��ԣ����/�����
- cowrie.client.version - SSH �ͻ��˰汾
- cowrie.download - �ļ������¼�

OpenCanary:
- HTTP/HTTPS ����
- MySQL ���ӳ���
- FTP ��¼����
- SMB ���ӳ���

## �Զ��ָ�����

scripts/auto-recovery.sh ���������������۹޵��ɾ�״̬��

```bash
# �ֶ�ִ��
bash scripts/auto-recovery.sh

# ���� cron��ÿ 6 Сʱ��
0 */6 * * * /opt/dmz/honeypot/scripts/auto-recovery.sh >> /var/log/honeypot-recovery.log 2>&1
```

�ָ����̣�
1. ���ݵ�ǰ�ỰԪ���ݣ�ȡ֤��
2. ���� Cowrie �� OpenCanary ����
3. ��֤���񽡿�״̬
4. ��¼�ָ��¼��� Wazuh

## ����˵��

### �붥�� docker-compose.yml ���

```yaml
include:
  - dmz/honeypot/compose.yaml
networks:
  dmz:
    external: true
```

### ����ǽ����

int-fw ����У�
- Honeypot (10.20.0.20-23) -> SOC (10.40.0.10:5044) Filebeat -> Logstash
- Honeypot (10.20.0.20-23) -> SOC (10.40.0.10:1514) Wazuh Agent -> Manager

## ���Ҫ��

1. **�೵ģʽ**��Filebeat �� Wazuh Agent �Զ����������У�ͨ�������������־
2. **��СȨ��**��Cowrie ���� drop ALL capabilities���������ҪȨ��
3. **�������**�����з������� healthcheck
4. **״̬����**���Զ��ָ��ű�ͨ����������ʵ�ִ�״̬����
5. **֤�ݱ���**������ǰ���ݻỰԪ����

## ��ȫע������

- �۹޲�Ӧֱ�ӱ�¶�ڻ���������ͨ�� ext-gw / int-fw ���Ʒ���
- Cowrie �� OpenCanary �� MySQL �˿ھ�Ϊ 3306��ע������ͻ
- ������������ cowrie_data ��ӳ�䵽�־û��洢�Ա�������������
- Wazuh Agent ��Ҫ SYS_PTRACE �� SYS_ADMIN ����
- Docker socket ӳ�����������״̬��أ��߰�ȫҪ��ʱ���Ƴ�
