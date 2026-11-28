# Public HTTPS for the miner

FLOP needs to reach the miner's session endpoint from outside the host. SSH access lets you administer a machine, but it does not provide this public endpoint.

## Direct HTTPS on the GPU host

Use the pack's Caddy sidecar when a stable hostname resolves to the GPU host and public TCP ports 80 and 443 actually reach that host. Verify external port mappings before renting. A provider listing's port count does not guarantee these two ports are available.

Keep the worker on `127.0.0.1:8645` and the inference backend off public interfaces.

## Persistent tunnel or an existing HTTPS gateway

When direct ingress is unavailable, the pack also permits an operator-controlled tunnel with a fixed hostname. This does not inherently require a second VPS. If you already operate a suitable HTTPS gateway, it can forward requests through a restricted outbound SSH tunnel to the GPU's loopback worker port:

```text
Internet -> trusted HTTPS gateway -> restricted SSH tunnel -> GPU 127.0.0.1:8645
```

The gateway does not run the model and does not need the miner seed. Restrict SSH forwarding to the single required loopback listener. Preserve the observed client address in `X-Forwarded-For`; never trust an arbitrary client-supplied value unchanged.

Use a canonical lowercase `SESSION_PUBLIC_HOST`, optionally including a non-default port. Omit the scheme, path and explicit `:443`. All resolved addresses must be public, and the certificate must match the hostname. Admission rejects redirects and private/CGNAT destinations.

Temporary quick-tunnel URLs are unsuitable because their hostname changes on restart. A stable address from a tunnel provider still needs enough traffic and request capacity for the workload; a free plan is not automatically sufficient.

## Verify the worker, not just the gateway

A valid certificate or an established tunnel is only a networking check. Once the actual worker runs, an external anonymous request to `/session/info` should return `401`. Then run the official pack's self-check for the signed proof and readiness checks. Treat backend health, calibration and gateway admission as separate results.

References: [FLOP miner documentation](https://docs.flop.network/docs/run-miner), [official Testnet pack](https://flop.network/releases/cli/miner-pack-testnet-20261126/README.md), [Vast VM networking](https://docs.vast.ai/linux-virtual-machines).
