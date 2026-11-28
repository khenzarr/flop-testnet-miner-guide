# RTX 3090 local validation

Tested on 27 November 2026 with one RTX 3090 (24,576 MiB), Ubuntu 22.04.5, 6 visible vCPUs and 32 GiB RAM. NVIDIA driver after update/reboot: **580.178.04**.

## Model and runtime

- Model: `Qwen/Qwen3-4B`, BF16, TP=1.
- Source revision: `1cfa9a7208912126459214e8b04321603b3df60c`.
- Backend measured identity: `content-v1`; the checkpoint reproduced the registered root.
- Model root: `0xf2a08aee12ffc0695999ece482a09fc85dd3d6abed479ea7445533f42cc4da21`.
- Decode policy: `0x943f56ab781177a5a54784de4e1181a426f8dbcb232317b4e3738679235abdcc`.
- Both policy-bound limits: **40,960**.
- Official backend: `v0.1.505@sha256:5048f6c28174caf33a7cd53c0700a13230c4697a48c27137e5ac9bb24ab285eb`.
- Backend build revision: `031165b27d2e54033c929e101d6ea12fc32b96c0`.
- Weights loaded: **7.56 GiB**; available KV cache: **10.39 GiB**.
- Health reported measured identity and calibration capture available.

## Actual local GPU checks

| Prompt tokens | Generated tokens | Captured evidence rows | Evidence root independently verified | Elapsed |
| ---: | ---: | ---: | :---: | ---: |
| 32 | 16 | 47 | Yes | 1.763 s |
| 512 | 64 | 575 | Yes | 3.113 s |
| 2,048 | 128 | 2,175 | Yes | 7.724 s |
| 4,096 | 256 | 4,351 | Yes | 15.455 s |
| 40,944 | 16 | 40,959 | Yes | 90.135 s |

Each call used the official `/v1/calibration/generate` route with explicit token IDs. Checks covered output count, hidden width, capture shape, unique coordinate indices and independently recomputed evidence roots. Peak reported GPU memory after the full-context call was **23,319 MiB**.

These are synthetic local tests on one machine. They establish backend execution and evidence consistency, not oracle acceptance, a performance guarantee, gateway admission or settled work. Real network calibration must be checked independently.

## Registration and network checks

Registration and endpoint checks: 28 November 2026 at 00:29 UTC. Calibration and explorer availability refreshed at 09:49 UTC. [Public miner record](https://testnet.flopscan.io/mining/5FZfNGT8hwtUr6b4xMPGFAvkRn4hFpH5WkKPavYoNBADxnG2).

| Milestone | Observed result |
| --- | --- |
| Sponsor response | HTTP 200; stake and initial fee support settled |
| Registration | Block 285,219; registered and active confirmed at a finalized head |
| GPU declaration | 1 x RTX 3090, 24,576 MiB; declaration indexed at block 285,356 |
| Worker | Version 0.1.520; explorer reports `available` at 09:49 UTC |
| HTTPS session endpoint | Unauthenticated `/session/info` returns 401 |
| Endpoint advertisement | Published to the Testnet mailbox |
| Authenticated local readiness | HTTP 200, `is_ready=true`, `calibration.ready=true`; checked at 14:24 UTC |
| Accepted network calibration | **Accepted at finalized block 303,915; version 2, 64 verified jobs, 34,912 GFLOP/s (09:49 UTC)** |
| Gateway admission and settled work | **Not confirmed** |

The [explorer API](https://testnet.flopscan.io/api/miners/5FZfNGT8hwtUr6b4xMPGFAvkRn4hFpH5WkKPavYoNBADxnG2) identifies this account and its declared GPU. Registration and online status establish those milestones only; they do not establish completed calibration or mining income.

Stake transaction: `0xf0d7c92ddf5448298ea1454d2e162d4c5d659e2cb1daa7ebf7ab6ec187ad4555`.

Initial fee support transaction: `0xca4c0f4f53fc121d9206a1e3fbdcd2c272b17d111aa61c7f51813f226d5518e1`.

## Driver mismatch encountered

Ubuntu unattended-upgrade replaced the user-space NVIDIA libraries while the old kernel module was still loaded. After the update finished, one VM reboot brought both to 580.178.04. A real CUDA tensor computation then passed in the unchanged official image, and the backend container was recreated.

Do not reboot or interrupt `dpkg` during a driver/module update. A successful `nvidia-smi` read alone is not a sufficient CUDA test.

![Five actual local generation and evidence checks](assets/screenshots/12-local-capture-tests.png)

## Finalized network calibration

Checked on 28 November 2026 at 09:49 UTC through the official explorer API. The miner has an active finalized calibration, version 2, accepted at block **303915**, with **64 verified jobs** and an accepted capacity of **34,912 GFLOP/s**. The explorer reports availability as `available`.

This confirms network calibration. Gateway admission, completed production work and earnings require separate verification; the explorer gateway field `checked` alone does not establish admission.

## Official self-check

On 28 November 2026 at 15:27 UTC, the official `self-check.sh --json --no-tls` completed with `ok: true` and exit code 0. Stack, local session, genesis, finalized chain state, DNS, public endpoint, info proof and endpoint advertisement passed. Gateway listing was `skip`: the tool does not establish admission or paid work. A second read-only check at 15:29 UTC reproduced the same statuses.

## Release compatibility note

The [official release manifest](https://flop.network/releases.json) was rechecked on 28 November 2026: its latest worker is 0.1.537 and its declared minimum is 0.1.172. The recorded installation and tests above used worker 0.1.520. The guide resolves immutable image references from the current manifest; these recorded results do not establish testing of every subsequent release. Use the official upgrade procedure for an existing deployment. The Qwen3-4B model and its 40,960-token serving profile remain present in the checked manifest.
