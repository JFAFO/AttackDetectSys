# Office OA

This container provides a small Flask REST API for the Office network.

## Fixed Values

```text
container: oa
ip: 10.30.0.10
port: 5000 for local test, final topology can place HTTPS on 443
```

## API

```text
GET  /health
POST /api/login
GET  /api/employees
GET  /api/employees/search?keyword=IT
GET  /api/salaries
GET  /api/finance-records
GET  /api/export/employees
POST /api/employees/<id>
```

## Logs

The OA app writes JSON lines exactly for the lab log contract:

```text
/var/log/oa/access.log
/var/log/oa/app.log
```

`access.log` fields:

```text
timestamp, remote_ip, method, url, status, response_time_ms, response_size, user_agent
```

`app.log` fields:

```text
timestamp, event, user, remote_ip, detail
```

## Demo Accounts

```text
admin / admin123
web_user / web123
analyst / analyst123
```
