#!/usr/bin/env bash
set -Eeuo pipefail
export LC_ALL=C
export PS4='$ '
set -x
date -u +'%Y-%m-%dT%H:%M:%SZ'
uname -m
cat /etc/os-release
lscpu | sed -n '/^CPU(s):/p;/^Model name:/p;/^Hypervisor vendor:/p'
free -h
df -h /
systemd-detect-virt || true
nvidia-smi --query-gpu=name,memory.total,driver_version --format=csv
gpu_memory_mib=$(nvidia-smi --query-gpu=memory.total --format=csv,noheader,nounits | head -n 1 | tr -d ' ')
test "$gpu_memory_mib" -ge 23774
if command -v docker >/dev/null 2>&1; then
  docker --version
  docker compose version || true
  docker info --format '{{range $name,$runtime := .Runtimes}}{{$name}} {{end}}' || true
else
  printf '%s\n' 'Docker is not installed yet.'
fi
command -v nvidia-container-cli || true
command -v curl || true
command -v jq || true
exit
