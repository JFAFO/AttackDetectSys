# Office MySQL

This container provides databases for DVWA and OA.

## Fixed Values

```text
container: mysql
ip: 10.30.0.20
port: 3306
```

## Databases

```text
dvwa: used by DVWA
oa: used by the Flask OA system
```

## Accounts

```text
root / root_password
dvwa / dvwa_password
oa_user / oa_password
```

## Logs

```text
/var/log/mysql/error.log
/var/log/mysql/slow.log
/var/log/mysql/general.log
```

The general log is enabled for lab visibility. In a real system it is often too noisy.
