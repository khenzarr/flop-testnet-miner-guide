#!/usr/bin/env bash
set -Eeuo pipefail
export LC_ALL=C
export PS4='$ '
set -x
cd /opt/flop-miner
curl --fail --silent --show-error https://flop.network/releases.json --output releases-current.json
CLI=$(jq -er '.cli.image' releases-current.json)
WORKER=$(jq -er '."miner-worker".image' releases-current.json)
BACKEND=$(jq -er '."miner-vllm-toploc".image' releases-current.json)
WORKER_VERSION=$(jq -er '."miner-worker".latest' releases-current.json)
dpkg --compare-versions "$WORKER_VERSION" ge 0.1.488
printf '%s\n' "$CLI" "$WORKER" "$BACKEND" > image-pins.txt
cat image-pins.txt
docker pull "$CLI"
docker pull "$WORKER"
docker pull "$BACKEND"
docker image inspect "$CLI" "$WORKER" "$BACKEND" --format '{{json .RepoDigests}}' > resolved-image-digests.jsonl
cat resolved-image-digests.jsonl
docker run --rm --network none "$CLI" --version
./fetch-model.sh Qwen/Qwen3-4B 1cfa9a7208912126459214e8b04321603b3df60c /opt/flop-miner/models/qwen3-4b
du -sh models/qwen3-4b
df -h /
exit
