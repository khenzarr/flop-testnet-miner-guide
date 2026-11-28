# Official sources

Checked on 27 November 2026. Recheck moving releases and service availability before installing.

| Source | Used for |
| --- | --- |
| [FLOP Testnet miner onboarding](https://docs.flop.network/docs/run-miner?network=testnet) | Network, host requirements, published pack and integrity hash |
| [Testnet miner pack README](https://flop.network/releases/cli/miner-pack-testnet-20261126/README.md) | Account creation, sponsorship, model, serving profile, TLS, startup and checks |
| [FLOP release manifest](https://flop.network/releases.json) | Current image versions and decode policy |
| [Live sponsor limits](https://faucet.flop.network/limits) | Sponsor status and request availability |
| [FLOP miner manual](https://docs.flop.network/docs/run-miner) | Endpoint requirements and operational context |
| [FLOP upgrade manual](https://docs.flop.network/docs/upgrade) | Compatibility and rollback |
| [Vast Linux VMs](https://docs.vast.ai/linux-virtual-machines) | VM selection, preconfigured SSH keys and Docker support |
| [Public miner record](https://testnet.flopscan.io/mining/5FZfNGT8hwtUr6b4xMPGFAvkRn4hFpH5WkKPavYoNBADxnG2) | This installation's registration and declared GPU |
| [Public miner API](https://testnet.flopscan.io/api/miners/5FZfNGT8hwtUr6b4xMPGFAvkRn4hFpH5WkKPavYoNBADxnG2) | Registration, worker liveness and calibration state; checked 28 November 2026 |

## Published pack

- File: `flop-miner-pack-testnet-20261126.tar.gz`
- SHA-256: `2d9a2046286fe84ad75f33cb1a9586c8c1977efec7c50e3a9a31aa7167e41b8b`
- Pack default model: `Qwen/Qwen3-8B`
- Pack default revision: `b968826d9c46dd6066d109eabc6255188de91218`
- Testnet genesis: `0x918abd58fb16306b30ef3886514cfaebffecb4de43e82b6f8ec4795c43cfd800`

Testnet registration and state are separate from Devnet. Test FLOP has no monetary value; installing a miner does not promise traffic, earnings or acceptance.

## Selected model in this guide

- `Qwen/Qwen3-4B`, source revision `1cfa9a7208912126459214e8b04321603b3df60c`.
- Registered root `0xf2a08aee12ffc0695999ece482a09fc85dd3d6abed479ea7445533f42cc4da21`.
- Policy `0x943f56ab781177a5a54784de4e1181a426f8dbcb232317b4e3738679235abdcc`.
- Policy resolution was verified against finalized Testnet state; actual checkpoint bytes reproduced the root on this installation.
- [Official Qwen3-4B source revision](https://huggingface.co/Qwen/Qwen3-4B/tree/1cfa9a7208912126459214e8b04321603b3df60c).
- [NVIDIA Container Toolkit installation](https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/latest/install-guide.html).

See [VALIDATION.md](VALIDATION.md) for actual local tests and their scope.
