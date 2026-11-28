#!/usr/bin/env bash
set -Eeuo pipefail
export LC_ALL=C DEBIAN_FRONTEND=noninteractive
export PS4='$ '
set -x
apt-get install -y --no-install-recommends gnupg2
curl --fail --silent --show-error --location https://nvidia.github.io/libnvidia-container/gpgkey --output /tmp/nvidia-container-toolkit.asc
gpg --batch --yes --dearmor --output /usr/share/keyrings/nvidia-container-toolkit-keyring.gpg /tmp/nvidia-container-toolkit.asc
curl --fail --silent --show-error --location https://nvidia.github.io/libnvidia-container/stable/deb/nvidia-container-toolkit.list |
  sed 's#deb https://#deb [signed-by=/usr/share/keyrings/nvidia-container-toolkit-keyring.gpg] https://#g' > /etc/apt/sources.list.d/nvidia-container-toolkit.list
apt-get update
NVIDIA_CONTAINER_TOOLKIT_VERSION=1.20.2-1
apt-get install -y "nvidia-container-toolkit=$NVIDIA_CONTAINER_TOOLKIT_VERSION" "nvidia-container-toolkit-base=$NVIDIA_CONTAINER_TOOLKIT_VERSION" "libnvidia-container-tools=$NVIDIA_CONTAINER_TOOLKIT_VERSION" "libnvidia-container1=$NVIDIA_CONTAINER_TOOLKIT_VERSION"
cp -a /etc/docker/daemon.json /etc/docker/daemon.json.before-flop-toolkit
nvidia-ctk runtime configure --runtime=docker
systemctl restart docker
docker run --rm --gpus all nvidia/cuda:12.9.1-base-ubuntu22.04 nvidia-smi
install -d -m 700 /opt/flop-miner
cd /opt/flop-miner
B=https://flop.network/releases/cli/miner-pack-testnet-20261126
curl --fail --show-error --location --output flop-miner-pack-testnet-20261126.tar.gz "$B/flop-miner-pack-testnet-20261126.tar.gz"
printf '%s\n' '2d9a2046286fe84ad75f33cb1a9586c8c1977efec7c50e3a9a31aa7167e41b8b  flop-miner-pack-testnet-20261126.tar.gz' | sha256sum --check -
tar xzf flop-miner-pack-testnet-20261126.tar.gz --strip-components=1
sha256sum README.md docker-compose.miner.yml docker-compose.backend.yml docker-compose.tls.yml
curl --fail --silent --show-error https://faucet.flop.network/limits > sponsor-limits.json
jq '{network, asOf, miner: (.sponsor.miner | {status,asOf,stale,automatic})}' sponsor-limits.json
exit
