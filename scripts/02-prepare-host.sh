#!/usr/bin/env bash
set -Eeuo pipefail
export LC_ALL=C
export DEBIAN_FRONTEND=noninteractive
export PS4='$ '
set -x
apt-get update
apt-get install -y ca-certificates curl jq openssl python3 python3-venv python3-pip
docker --version
docker compose version
docker info --format '{{range $name,$runtime := .Runtimes}}{{$name}} {{end}}'
exit
