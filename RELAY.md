# Optional restricted SSH bridge

Use this only when the GPU host cannot receive direct trusted HTTPS and you already control a suitable public HTTPS gateway. It is not a second GPU host. The model and worker stay on the GPU VM. If you do not have such a gateway, choose a host with direct public 80/443 or arrange a stable tunnel provider before requesting sponsorship.

Requirements: a hostname with trusted TLS, permission to configure its reverse proxy, SSH access to the gateway, and an unused loopback port 18645. The commands below use Ubuntu/OpenSSH. Replace `RELAY_HOST`, `RELAY_SSH_PORT`, `RELAY_FINGERPRINT`, and the public-key placeholder with your own values. Do not copy our deployment identifiers.

## 1. GPU host: create a dedicated tunnel key

```bash
set -e
umask 077
install -d -m 700 /opt/flop-miner/relay
test ! -e /opt/flop-miner/relay/id_ed25519
ssh-keygen -q -t ed25519 -N '' -C flop-miner-relay \
  -f /opt/flop-miner/relay/id_ed25519
cat /opt/flop-miner/relay/id_ed25519.pub
```

Only the `.pub` value is copied to the gateway. Never copy the private file into the guide or video.

## 2. Gateway: authorize only the required remote listener

Run as root on the gateway. Use a dedicated account; do not replace another user's authorized_keys.

```bash
set -e
test ! -e /etc/ssh/sshd_config.d/60-flop-miner-tunnel.conf
if id flop-miner-tunnel >/dev/null 2>&1; then
  echo "Dedicated tunnel account already exists; review it before continuing." >&2
  exit 1
fi
useradd --system --create-home --home-dir /var/lib/flop-miner-tunnel \
  --shell /usr/sbin/nologin flop-miner-tunnel
usermod --password '*' flop-miner-tunnel
install -d -m 700 -o flop-miner-tunnel -g flop-miner-tunnel \
  /var/lib/flop-miner-tunnel/.ssh
cat > /var/lib/flop-miner-tunnel/.ssh/authorized_keys <<'KEY'
restrict,port-forwarding,permitlisten="127.0.0.1:18645",command="/usr/sbin/nologin" ssh-ed25519 YOUR_GPU_TUNNEL_PUBLIC_KEY
KEY
chown flop-miner-tunnel:flop-miner-tunnel \
  /var/lib/flop-miner-tunnel/.ssh/authorized_keys
chmod 600 /var/lib/flop-miner-tunnel/.ssh/authorized_keys
cat > /etc/ssh/sshd_config.d/60-flop-miner-tunnel.conf <<'SSH'
Match User flop-miner-tunnel
    AllowTcpForwarding remote
    PermitListen 127.0.0.1:18645
    PermitOpen none
    AllowAgentForwarding no
    X11Forwarding no
    PermitTTY no
    PasswordAuthentication no
Match all
SSH
sshd -t && systemctl reload ssh
```

Run this account-creation block once on a host without that account or configuration file. Keep your current administrator session open while validating SSH. This combination denies a command shell and permits only the named remote TCP listener.

## 3. Gateway: configure trusted HTTPS

In an existing Caddy gateway, add a separate site for your miner hostname:

```caddyfile
miner.your-domain.example {
    reverse_proxy 127.0.0.1:18645 {
        header_up X-Forwarded-For {remote_host}
    }
}
```

Have the gateway administrator validate and reload its configuration. Do not overwrite an existing server's configuration. Automatic certificates need correct public DNS and external 80/443 access on the gateway; an already managed certificate is another option. Configure renewal. A certificate for a different hostname or a self-signed certificate is insufficient.

## 4. GPU host: pin the gateway identity

Obtain the expected fingerprint independently from the gateway administrator. `ssh-keyscan` alone does not authenticate it.

```bash
RELAY_HOST=YOUR_RELAY_HOST
RELAY_SSH_PORT=22
RELAY_FINGERPRINT=SHA256:YOUR_VERIFIED_FINGERPRINT
ssh-keyscan -p "$RELAY_SSH_PORT" -t ed25519 "$RELAY_HOST" \
  > /opt/flop-miner/relay/known_hosts.pending 2>/dev/null
ssh-keygen -lf /opt/flop-miner/relay/known_hosts.pending
actual_fingerprint=$(ssh-keygen -lf /opt/flop-miner/relay/known_hosts.pending | awk '{print $2}')
if [ "$actual_fingerprint" != "$RELAY_FINGERPRINT" ]; then
  echo "Gateway fingerprint mismatch; stop." >&2
  exit 1
fi
mv /opt/flop-miner/relay/known_hosts.pending /opt/flop-miner/relay/known_hosts
chmod 600 /opt/flop-miner/relay/known_hosts
```

Continue only when the comparison succeeds.

## 5. GPU host: keep the bridge running

Replace the hostname and SSH port in `ExecStart` before enabling the unit:

```bash
cat > /etc/systemd/system/flop-miner-tunnel.service <<'UNIT'
[Unit]
Description=FLOP miner HTTPS bridge
After=network-online.target
Wants=network-online.target
[Service]
ExecStart=/usr/bin/ssh -NT -p RELAY_SSH_PORT -i /opt/flop-miner/relay/id_ed25519 -o BatchMode=yes -o IdentitiesOnly=yes -o StrictHostKeyChecking=yes -o UserKnownHostsFile=/opt/flop-miner/relay/known_hosts -o ExitOnForwardFailure=yes -o ServerAliveInterval=30 -o ServerAliveCountMax=3 -R 127.0.0.1:18645:127.0.0.1:8645 flop-miner-tunnel@RELAY_HOST
Restart=always
RestartSec=5
NoNewPrivileges=true
PrivateTmp=true
ProtectSystem=strict
ProtectHome=true
[Install]
WantedBy=multi-user.target
UNIT
systemd-analyze verify /etc/systemd/system/flop-miner-tunnel.service
systemctl daemon-reload
systemctl enable --now flop-miner-tunnel.service
systemctl is-active flop-miner-tunnel.service
```

If the service does not become active, inspect `journalctl -u flop-miner-tunnel.service` privately. Set `SESSION_PUBLIC_HOST` to the public HTTPS hostname (not the SSH hostname unless they intentionally match) and omit the pack's TLS sidecar. Do not expose the model backend or the gateway's loopback listener publicly.

Once the actual worker starts, check anonymous `/session/info` for HTTP 401, then use the official miner self-check with `--no-tls`. A running SSH service or a temporary route probe alone does not establish worker readiness, calibration or gateway admission.

References: [OpenSSH server configuration](https://man.openbsd.org/sshd_config), [authorized key options](https://man.openbsd.org/sshd.8), [Caddy automatic HTTPS](https://caddyserver.com/docs/automatic-https). These are generic placeholders for the same restricted forwarding pattern used by this installation; the reader's gateway/DNS configuration still needs its own validation.
