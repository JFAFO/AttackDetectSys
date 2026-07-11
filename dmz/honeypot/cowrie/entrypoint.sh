#!/bin/bash
echo "=== Cowrie Entrypoint ==="

# root 修复 volume 属主
mkdir -p /var/lib/cowrie/tty
chown -R cowrie:cowrie /var/log/cowrie /var/lib/cowrie /cowrie

# 以 cowrie 用户启动 + 保活
exec su -s /bin/bash cowrie -c '
cd /cowrie
mkdir -p /cowrie/etc /cowrie/var/log
ln -sf /cowrie/cowrie.cfg /cowrie/etc/cowrie.cfg 2>/dev/null
ln -sfn /var/log/cowrie /cowrie/var/log/cowrie 2>/dev/null
cowrie start
sleep 3
exec tail -F /var/log/cowrie/cowrie.json
'