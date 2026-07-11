# DMZ Web

This container provides the DMZ web target:

- Apache + PHP
- DVWA at `/dvwa/`
- Apache access/error logs
- Filebeat and Wazuh configuration examples

## Fixed Values

```text
container: web
ip: 10.20.0.10
http: 80
local test url: http://localhost:8080/dvwa/
```

## Logs

```text
/var/log/apache2/access.log
/var/log/apache2/error.log
```

## DVWA Database

```text
host: 10.30.0.20
name: dvwa
user: dvwa
password: dvwa_password
```

DVWA default security level is `low` so SQL injection, file upload, and command injection are easy to demonstrate.
