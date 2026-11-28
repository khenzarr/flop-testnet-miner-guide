# FLOP Testnet Miner — GPU Installation Guide

A step-by-step guide to preparing an NVIDIA GPU host for the public FLOP Testnet miner pack.

**Testnet is separate from Devnet.** Use a fresh miner account and separate persistent storage. Test FLOP has no monetary value. A running container does not establish successful calibration, gateway admission or earnings.

**Verified result:** our single RTX 3090 installation completed 64 network calibration jobs. The finalized accepted capacity is **34,912 GFLOP/s**. [Validation and public evidence](VALIDATION.md#finalized-network-calibration).

## Requirements

This guide uses **Qwen/Qwen3-4B BF16 on one RTX 3090**, with its published 40,960-token serving profile. FLOP's pack defaults to Qwen3-8B; the commands below deliberately select a different Verified Testnet model and verify its allowlisted policy.

| Component | Tested installation / practical starting point |
| --- | --- |
| GPU | 1 x RTX 3090, 24,576 MiB VRAM |
| Host type | Full Linux VM with Docker and GPU passthrough |
| OS | Ubuntu 22.04.5 LTS, x86-64 |
| CPU / RAM | 6 visible vCPUs / 32 GiB usable RAM |
| Disk | 130 GB provider allocation, 126 GiB root filesystem; about 39 GiB used after runtime/model preparation |
| Software | Docker, Compose and NVIDIA Container Toolkit |
| Public endpoint | Stable public hostname, trusted HTTPS and a persistent route to the worker |
| GPU count / precision | One GPU, TP=1, BF16; no quantization |

These are tested resources, not FLOP-published minimums. Provider listing allocations can differ from what the guest actually receives. Check the VM itself before continuing.

The default Qwen3-8B profile failed its KV-cache capacity check on our single 24 GB RTX 3090. Qwen3-4B subsequently passed measured identity, full-profile startup and five local GPU/evidence tests on this machine, including 40,944 prompt tokens plus 16 generated tokens. See [the local validation results](VALIDATION.md). That result does not establish network calibration, gateway admission or available work. Do not pool two cards' advertised VRAM or lower the policy-bound limits to call a deployment successful.

If renting on Vast, select **Ubuntu 22.04 VM**, not a container-only template. Add your SSH public key **before** creating the VM. Prefer On-Demand when you need continuous operation; interruptible rentals can be stopped. Network traffic and storage may incur additional charges.

**Check HTTPS networking before renting.** A listing with “open ports” does not guarantee that public ports 80 and 443 reach your VM. Vast may map internal ports to different external ports on a shared IP. The direct Caddy method needs externally reachable 80/443, a hostname you control and a trusted certificate. Otherwise arrange a persistent tunnel with a fixed hostname. An SSH connection alone is insufficient, and temporary `trycloudflare.com` links are unsuitable. No second VPS is inherently required.

## 1. Connect to the GPU host

Create a dedicated SSH key on **your own computer** if you do not already have one. Keep passphrase entry outside recordings. Never overwrite an existing private key.

Linux/macOS:

```bash
install -d -m 700 ~/.ssh
test ! -e ~/.ssh/flop_testnet || exit 1
ssh-keygen -t ed25519 -f ~/.ssh/flop_testnet -C flop-testnet
cat ~/.ssh/flop_testnet.pub
```

Windows PowerShell (alternative to the Linux/macOS block):

```powershell
$flopSshKey = Join-Path $env:USERPROFILE '.ssh\flop_testnet'
if (Test-Path -LiteralPath $flopSshKey) { throw 'Keep the existing SSH key.' }
New-Item -ItemType Directory -Force (Split-Path $flopSshKey) | Out-Null
ssh-keygen -t ed25519 -f $flopSshKey -C flop-testnet
Get-Content -LiteralPath ($flopSshKey + '.pub')
```

Add only the displayed `.pub` key to your provider's SSH key settings **before creating the VM**. The private key stays on your computer. On Vast, select a full Ubuntu VM template and check the actual GPU and HTTPS networking allocation before paying.

Use the SSH host and port shown in your provider's connection panel (Linux/macOS):

```bash
ssh -i ~/.ssh/flop_testnet -p SSH_PORT root@SERVER_IP
```

On Windows PowerShell, connect with your local key path instead:

```powershell
ssh -i "$env:USERPROFILE\.ssh\flop_testnet" -p SSH_PORT root@SERVER_IP
```

Keep the private SSH key on your own machine. Check the server identity when first connecting. The following commands run as root on the GPU VM.

## 2. Check the actual GPU, RAM and disk

```bash
cat /etc/os-release
uname -m
free -h
df -h /
nvidia-smi --query-gpu=name,memory.total,driver_version --format=csv
```

![Actual GPU VM resources and measured model](assets/screenshots/02-host-and-model.png)

Check memory per card, rather than adding independent cards together. This guide was tested on a card reporting **24,576 MiB**; a smaller card requires its own compatibility test.

## 3. Install the basic tools

```bash
apt-get update
apt-get install -y ca-certificates curl jq openssl python3 python3-venv python3-pip gnupg2
docker --version
docker compose version
```

The selected VM template already includes Docker and Compose. A different host may require installing them from Docker's official repository first.

## 4. Enable GPU access inside Docker

If GPU access is not already working, install the NVIDIA Container Toolkit using the [official NVIDIA instructions](https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/latest/install-guide.html). For this installation:

```bash
curl -fsSL https://nvidia.github.io/libnvidia-container/gpgkey \
  | gpg --dearmor -o /usr/share/keyrings/nvidia-container-toolkit-keyring.gpg
curl -fsSL https://nvidia.github.io/libnvidia-container/stable/deb/nvidia-container-toolkit.list \
  | sed 's#deb https://#deb [signed-by=/usr/share/keyrings/nvidia-container-toolkit-keyring.gpg] https://#g' \
  > /etc/apt/sources.list.d/nvidia-container-toolkit.list
apt-get update
VERSION=1.20.2-1
apt-get install -y nvidia-container-toolkit=$VERSION \
  nvidia-container-toolkit-base=$VERSION \
  libnvidia-container-tools=$VERSION libnvidia-container1=$VERSION
nvidia-ctk runtime configure --runtime=docker
systemctl restart docker
docker run --rm --gpus all nvidia/cuda:12.9.1-base-ubuntu22.04 nvidia-smi
```

The last command must show your GPU inside the container. A host-only `nvidia-smi` result is insufficient. Restarting Docker interrupts other containers; use a dedicated miner VM.

## 5. Download and verify the official Testnet pack

```bash
install -d -m 700 /opt/flop-miner
cd /opt/flop-miner
B=https://flop.network/releases/cli/miner-pack-testnet-20261126
curl -fLO "$B/flop-miner-pack-testnet-20261126.tar.gz"
printf '%s\n' \
  '2d9a2046286fe84ad75f33cb1a9586c8c1977efec7c50e3a9a31aa7167e41b8b  flop-miner-pack-testnet-20261126.tar.gz' \
  | sha256sum --check -
tar xzf flop-miner-pack-testnet-20261126.tar.gz --strip-components=1
```

Continue only after the archive reports `OK`. The archive is not signed; compare its hash with the current official onboarding page before unpacking.

![Official pack checksum verification](assets/screenshots/05-pack-verification.png)

## 6. Pin the runtime images

```bash
cd /opt/flop-miner
curl -fsS https://flop.network/releases.json -o releases-current.json
CLI=$(jq -er '.cli.image' releases-current.json)
WORKER=$(jq -er '."miner-worker".image' releases-current.json)
BACKEND=$(jq -er '."miner-vllm-toploc".image' releases-current.json)
docker pull "$CLI"
docker pull "$WORKER"
docker pull "$BACKEND"
docker image inspect "$CLI" "$WORKER" "$BACKEND" \
  --format '{{json .RepoDigests}}' > resolved-image-digests.jsonl
docker run --rm --network none "$CLI" --version
```

Use the version-and-digest references from the current release manifest. Keep the resolved digests for upgrades and troubleshooting; a moving `stable` tag does not identify immutable bytes.

Before downloading the model, verify actual CUDA computation inside that same backend image:

```bash
docker run --rm --gpus all --network none --entrypoint python3 "$BACKEND" \
  -c 'import torch; assert torch.cuda.is_available(); print(torch.ones(16, device="cuda").sum().item())'
```

The result must be `16.0`. Seeing the card in `nvidia-smi` alone does not verify that PyTorch can use it. If `nvidia-smi` reports a driver/library version mismatch, finish any running NVIDIA package update before rebooting the VM. Do not interrupt `dpkg` or reboot during a driver-module build. Repeat the CUDA check after rebooting, then recreate the backend container so it uses the current driver libraries.


## 7. Download the exact checkpoint

```bash
cd /opt/flop-miner
./fetch-model.sh Qwen/Qwen3-4B \
  1cfa9a7208912126459214e8b04321603b3df60c \
  /opt/flop-miner/models/qwen3-4b
du -sh models/qwen3-4b
df -h /
```

Use the pack's downloader. The worker and backend measure the checkpoint against its registered model identity. Do not substitute a quantized model or shorten the serving profile to make a smaller GPU fit.

![Pinned model checkpoint download](assets/screenshots/07-qwen3-4b-download.png)

## 8. Prepare a separate Testnet miner account

Keep key generation outside screen recordings, screenshots and shared shell logs. Run these commands in a private terminal. They write the recovery files without printing the phrase:

```bash
cd /opt/flop-miner
set -e
set +x
umask 077
if [ -e miner-key.json ] || [ -e signer ] || [ -e miner.json ]; then
  echo "Existing miner identity found; stop and use the restart steps." >&2
  exit 1
fi
CLI=$(jq -er '.cli.image' releases-current.json)
docker run --rm --network none "$CLI" --offline keys generate \
  --type sr25519 --name khenzarweb3-testnet-miner --show-secret --json > miner-key.json
jq -er .mnemonic miner-key.json > signer
read -rs -p 'Keystore password: ' FLOP_KEY_PASSWORD; echo
test -n "$FLOP_KEY_PASSWORD"
export FLOP_KEY_PASSWORD
printf '%s\n' "$FLOP_KEY_PASSWORD" > miner-keystore-password
chmod 600 miner-keystore-password
export MINER_SECRET="$(cat signer)"
docker run --rm --network none -e MINER_SECRET -e FLOP_KEY_PASSWORD \
  -v /opt/flop-miner:/work "$CLI" --offline keys import --type sr25519 \
  --secret-env MINER_SECRET --out /work/miner.json --password-env FLOP_KEY_PASSWORD
unset MINER_SECRET FLOP_KEY_PASSWORD
chmod 600 miner-key.json signer miner.json
jq -r .address miner-key.json
```

![Public miner account confirmation](assets/screenshots/08-public-account-confirmation.png)

The address is public. The phrase, signer and keystore password are private. Use a new account for this host; keep Devnet and validator identities separate. Save the chosen password in your private recovery backup.

Create the independent session and audit keys **once**:

```bash
install -d -m 700 session-keys audit-keys
test ! -e session-keys/enclave.seed && openssl rand -hex 32 > session-keys/enclave.seed
test ! -e audit-keys/evidence.key && openssl rand -hex 32 > audit-keys/evidence.key
chmod 600 session-keys/enclave.seed audit-keys/evidence.key
```

Never overwrite these files during restarts or upgrades.

## 9. Arrange the public HTTPS route

Choose one:

- **Direct:** point your hostname at the GPU VM, verify external TCP 80/443, and use the pack's Caddy sidecar.
- **Persistent tunnel:** use a fixed trusted HTTPS hostname forwarding to GPU loopback `127.0.0.1:8645`. An existing gateway can provide this route; the miner and model still run on the GPU host.

![HTTPS route check](assets/screenshots/09-https-route-check.png)

See [NETWORKING.md](NETWORKING.md) for the route branches and [RELAY.md](RELAY.md) for an optional restricted SSH bridge. A second VPS is not a universal requirement. A changing quick-tunnel URL is unsuitable. Test the route before sponsorship; a certificate alone does not verify the actual worker.

## 10. Configure the selected model

Set your public hostname first, without `https://` or a path. A non-default public port may be included:

```bash
cd /opt/flop-miner
NAME=miner.your-domain.example
cp -n miner.env.example miner.env
chmod 600 miner.env
export NAME
python3 - <<'PY'
import json, os, pathlib, secrets
manifest = json.loads(pathlib.Path('releases-current.json').read_text())
model_hash = '0xf2a08aee12ffc0695999ece482a09fc85dd3d6abed479ea7445533f42cc4da21'
policy_hash = '0x943f56ab781177a5a54784de4e1181a426f8dbcb232317b4e3738679235abdcc'
model = manifest['models'][model_hash]
assert model['name'] == 'Qwen/Qwen3-4B'
assert model['decode_policies'][policy_hash]['serving']['max_model_len'] == 40960
path = pathlib.Path('miner.env')
existing = dict(line.split('=', 1) for line in path.read_text().splitlines() if '=' in line and not line.startswith('#'))
assert not existing.get('INFERENCE_API_KEY', '').strip(), 'Existing installation: use the restart commands instead'
assert not existing.get('SESSION_AUTH_TOKEN', '').strip(), 'Existing installation: preserve its credentials'
values = {
    'FLOP_CLI': manifest['cli']['image'],
    'FLOP_WORKER_IMAGE': manifest['miner-worker']['image'],
    'FLOP_BACKEND_IMAGE': manifest['miner-vllm-toploc']['image'],
    'COMPOSE_PROJECT_NAME': 'flop-testnet-miner',
    'WORKER_NAME': 'khenzarweb3-testnet',
    'MODEL_NAME': 'Qwen/Qwen3-4B',
    'OPENROUTER_MODEL_SLUG': 'qwen/qwen3-4b',
    'MODEL_HASH': model_hash,
    'MODEL_CHECKPOINT_DIR': '/opt/flop-miner/models/qwen3-4b',
    'MODEL_PRECISION': 'BF16', 'TOPLOC_PRECISION': 'bf16',
    'DECODE_POLICY': '', 'DECODE_POLICY_HASH': policy_hash,
    'SESSION_PUBLIC_HOST': os.environ['NAME'],
    'INFERENCE_API_KEY': secrets.token_hex(32),
    'SESSION_AUTH_TOKEN': secrets.token_hex(32),
}
path = pathlib.Path('miner.env')
lines, found = [], set()
for line in path.read_text().splitlines():
    key = line.split('=', 1)[0]
    if key in values:
        assert key not in found
        found.add(key)
        line = key + '=' + values[key]
    lines.append(line)
assert found == set(values)
path.write_text('\n'.join(lines) + '\n')
path.chmod(0o600)
PY
export FLOP_CLI=$(jq -er '.cli.image' releases-current.json)
./decode-policy.sh miner.env
```

Run this configuration block only for a fresh installation. Re-running it rotates bearer tokens; do not use it as a restart command.

The resolver must verify the policy against finalized Testnet state and write both limits as **40,960**. Stop on an unknown model, disallowed policy or checkpoint-root mismatch. The name/revision alone is insufficient: backend startup must reproduce the registered root from the actual files.

Enable the official backend's calibration capture capability:

```bash
cat > docker-compose.operation.yml <<'YAML'
services:
  backend:
    environment:
      CALIBRATION_ENABLED: "1"
  worker:
    environment:
      POLL_INTERVAL: "15000"
YAML
```

For a tunnel, define the Compose helper without the TLS sidecar:

```bash
dc() { docker compose --env-file /opt/flop-miner/miner.env \
  -f /opt/flop-miner/docker-compose.miner.yml \
  -f /opt/flop-miner/docker-compose.backend.yml \
  -f /opt/flop-miner/docker-compose.operation.yml "$@"; }
```

For **direct Caddy HTTPS**, use this alternative helper instead. Choose only the helper matching your route:

```bash
dc() { docker compose --env-file /opt/flop-miner/miner.env \
  -f /opt/flop-miner/docker-compose.miner.yml \
  -f /opt/flop-miner/docker-compose.backend.yml \
  -f /opt/flop-miner/docker-compose.tls.yml \
  -f /opt/flop-miner/docker-compose.operation.yml "$@"; }
```

Re-enter your chosen helper after reconnecting. The `POLL_INTERVAL=15000` worker setting matches this installation's supported force-ack polling configuration on worker 0.1.520. It does not change the separate calibration mailbox polling interval or guarantee that shared RPC rate limits disappear.

## 11. Verify the backend before sponsorship

```bash
dc config --quiet
dc up -d backend
dc logs --tail 40 backend
```

Require a successful measured root, weight loading, KV-cache allocation and server startup. Then query health without printing the bearer token:

```bash
dc exec -T backend python3 - <<'PY'
import json, os, urllib.request
request = urllib.request.Request('http://127.0.0.1:8000/health',
    headers={'Authorization': 'Bearer ' + os.environ['INFERENCE_API_KEY']})
with urllib.request.urlopen(request, timeout=10) as response:
    data = json.load(response)
assert data['ok'] and data['model_identity'] == 'measured'
assert data['model_hash'].removeprefix('0x') == 'f2a08aee12ffc0695999ece482a09fc85dd3d6abed479ea7445533f42cc4da21'
assert data['decode_policy_hash'].removeprefix('0x') == '943f56ab781177a5a54784de4e1181a426f8dbcb232317b4e3738679235abdcc'
assert data['serving_profile']['max_model_len'] == 40960
assert data['serving_profile']['max_output_tokens'] == 40960
assert data['precision'] == 'bf16' and data['tensor_parallel_size'] == 1
assert data['calibration']['available']
print(json.dumps(data, indent=2))
PY
```

![Measured Qwen3-4B backend on the RTX 3090](assets/screenshots/11-measured-backend.png)

Wait for startup before running the probe. An initial connection refusal is not a successful check. Keep the model backend private; never publish port 8000.

## 12. Request sponsorship once capacity is open

```bash
curl -fsS https://faucet.flop.network/limits | jq '{asOf,stale,miner:.sponsor.miner}'
```

Check fresh data and `sponsor.miner.status: open`. If `automatic_full` or another limit is shown, wait. Do not repeatedly submit requests. Once open:

```bash
cd /opt/flop-miner
export FLOP_CLI=$(jq -er '.cli.image' releases-current.json)
FLOP_NETWORK=testnet ./sponsor.sh
```

The sponsor handles registration, locked test stake and the initial fee grant. **Do not run `miner register` separately.** Preserve the response and follow its instructions if refused. Do not replace the miner identity to bypass limits.

![Successful sponsorship: settled stake and fee support](assets/screenshots/13-sponsorship-confirmed.png)

## 13. Start the worker and leave it running

After successful sponsorship:

```bash
dc up -d
dc ps --all
dc logs --tail 60 worker
```

The GPU inventory job should exit successfully. Look for `[gpu] declared`, the calibration/mailbox registration and endpoint advertisement. The worker answers calibration jobs automatically. FLOP's current pack describes 64 jobs and acceptance after at least 600 blocks; a healthy backend or an online row is not accepted calibration.

![GPU inventory completed and miner worker started](assets/screenshots/14-worker-started.png)

![Accepted network calibration after 64 verified jobs](assets/screenshots/15-network-calibration-accepted.png)

Keep the same signer, session/audit keys, Compose project and worker-data volume. Do not run `docker compose down -v`.

## 14. Verify each milestone

For the tunnel route:

```bash
cd /opt/flop-miner
./self-check.sh --no-tls
```

For the direct Caddy route, use `./self-check.sh` without `--no-tls`.

For a compact status list with the tunnel route:

```bash
./self-check.sh --json --no-tls \
  | jq -r '"overall: \(.ok)", (.checks[] | "\(.id): \(.status)")'
```

![Official self-check: required checks pass; gateway listing remains separate](assets/screenshots/16-official-self-check.png)

Verify separately:

1. Backend measured identity and full serving profile.
2. Worker authenticated local readiness.
3. Finalized Testnet registration and accepted calibration cap.
4. External anonymous `https://YOUR_HOST/session/info` returns **401**.
5. Fresh `/session/info-proof` response matches this miner and network.
6. Endpoint advertisement, then actual gateway/catalog admission.

The official self-check does not verify the proof signature or capacity bond and cannot prove gateway listing. Traffic and settled inference work are further milestones. Use the miner's public address in the [Testnet explorer](https://testnet.flopscan.io/mining).

## 15. Back up recovery files privately

Back up `miner-key.json`, `signer`, the encrypted `miner.json`, its password, `miner.env`, `session-keys/enclave.seed` and `audit-keys/evidence.key` to your own private offline storage. Keep the worker-data volume for persistent calibration/mailbox and encrypted audit state.

Create an owner-only recovery archive on the **GPU host** after the worker has created its calibration identity. This copies secrets into an archive without printing them:

```bash
cd /opt/flop-miner
umask 077
worker_data=$(docker volume inspect --format '{{.Mountpoint}}' flop-testnet-miner_worker-data)
test -s "$worker_data/ghost-x25519.json"
tar -czf /root/flop-miner-recovery.tar.gz \
  -C /opt/flop-miner miner-key.json signer miner.json miner-keystore-password \
  miner.env docker-compose.miner.yml docker-compose.backend.yml \
  docker-compose.operation.yml releases-current.json session-keys audit-keys \
  -C "$worker_data" ghost-x25519.json
chmod 600 /root/flop-miner-recovery.tar.gz
sha256sum /root/flop-miner-recovery.tar.gz
```

On **your own computer**, download the archive and compare its hash with the host's value. This is a local command, not a command to run inside the GPU SSH session:

```bash
scp -i ~/.ssh/flop_testnet -P SSH_PORT \
  root@SERVER_IP:/root/flop-miner-recovery.tar.gz ./
```

Windows PowerShell alternative, in the local destination folder:

```powershell
scp -i "$env:USERPROFILE\.ssh\flop_testnet" -P SSH_PORT `
  root@SERVER_IP:/root/flop-miner-recovery.tar.gz .
Get-FileHash -Algorithm SHA256 .\flop-miner-recovery.tar.gz
```

Keep the archive in private offline storage. It contains signing material and passwords; do not upload it with tutorial media. Preserve the full worker-data volume separately for encrypted audit/session state. If you changed `COMPOSE_PROJECT_NAME`, use that project's worker-data volume name.

After the worker's first startup, also back up `ghost-x25519.json` from its persistent `worker-data` volume. Preserve your Compose configuration and pinned image references so that a restored host uses the same settings. Do not regenerate these identities during a normal restart.

Never upload these files to GitHub, issues, chat attachments or public recordings. Never print a filled `miner.env` or expanded Compose configuration in a tutorial. Restore the same identities rather than generating replacements after a restart.

## 16. Restart, inspect and retire

```bash
cd /opt/flop-miner
./decode-policy.sh miner.env && dc up -d
dc logs --tail 50 worker
```

Use the [official upgrade manual](https://docs.flop.network/docs/upgrade) before changing image pins. Preserve previous digests and backups.

For permanent retirement, follow the pack's `retire.sh` instructions and check open sessions/disputes before deleting the rented machine. Deleting a sponsored active miner is not a normal restart.

## Troubleshooting: RPC rate limits

`-32999 RPC rate limit exceeded` is a failed RPC read, not proof that the worker stopped. Check current readiness and finalized calibration separately. Avoid extra duplicate polling processes, use the supported worker configuration and respect the RPC service limits. Do not rotate miner identities to work around limits. Persistent errors still need investigation even when calibration has been accepted.

## Official references

See [SOURCES.md](SOURCES.md) for the official onboarding page, pack, live sponsor limits and provider documentation.

Prepared by [@khenzarweb3](https://x.com/khenzarweb3).
