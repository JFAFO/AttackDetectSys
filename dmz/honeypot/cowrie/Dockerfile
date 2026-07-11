FROM python:3.11-slim

RUN pip install --no-cache-dir --timeout=120 --default-timeout=120 \
    cowrie

RUN useradd -m -s /bin/bash cowrie && \
    mkdir -p /var/log/cowrie /var/lib/cowrie/tty /var/lib/cowrie/downloads /cowrie/data /cowrie/honeyfs && \
    chown -R cowrie:cowrie /var/log/cowrie /var/lib/cowrie /cowrie

COPY cowrie/cowrie.cfg /cowrie/cowrie.cfg
COPY cowrie/userdb.txt /cowrie/userdb.txt

RUN python3 <<'PYEOF'
import os
from pathlib import Path
from cryptography.hazmat.primitives import serialization
from cryptography.hazmat.primitives.asymmetric import rsa, ec, ed25519

data_dir = Path("/cowrie/data")
data_dir.mkdir(parents=True, exist_ok=True)

key = rsa.generate_private_key(public_exponent=65537, key_size=4096)
with open(data_dir / "ssh_host_rsa_key", "wb") as f:
    f.write(key.private_bytes(encoding=serialization.Encoding.PEM, format=serialization.PrivateFormat.TraditionalOpenSSL, encryption_algorithm=serialization.NoEncryption()))

key = ec.generate_private_key(ec.SECP521R1())
with open(data_dir / "ssh_host_ecdsa_key", "wb") as f:
    f.write(key.private_bytes(encoding=serialization.Encoding.PEM, format=serialization.PrivateFormat.TraditionalOpenSSL, encryption_algorithm=serialization.NoEncryption()))

key = ed25519.Ed25519PrivateKey.generate()
with open(data_dir / "ssh_host_ed25519_key", "wb") as f:
    f.write(key.private_bytes(encoding=serialization.Encoding.PEM, format=serialization.PrivateFormat.OpenSSH, encryption_algorithm=serialization.NoEncryption()))

os.chmod(data_dir / "ssh_host_rsa_key", 0o600)
os.chmod(data_dir / "ssh_host_ecdsa_key", 0o600)
os.chmod(data_dir / "ssh_host_ed25519_key", 0o600)
print("SSH host keys generated")
PYEOF

RUN mkdir -p /cowrie/etc && \
    ln -sf /cowrie/cowrie.cfg /cowrie/etc/cowrie.cfg && \
    chown -R cowrie:cowrie /cowrie/data /var/log/cowrie /var/lib/cowrie /cowrie/etc

COPY cowrie/entrypoint.sh /cowrie/entrypoint.sh
RUN chmod +x /cowrie/entrypoint.sh

WORKDIR /cowrie
EXPOSE 2222 2223
ENTRYPOINT ["/bin/bash", "/cowrie/entrypoint.sh"]