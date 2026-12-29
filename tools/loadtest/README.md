# Load testing (1k RPS) — how to run


This folder contains example load-test scripts to validate a 1,000 requests/second target for the local SearXNG deployment. Use dedicated machines to generate load (your local laptop may be CPU/network limited).

Files

- `1k_k6.js` — k6 script using the constant-arrival-rate executor to generate 1000 RPS for 60s. The script now respects `TARGET` and `X_REAL_IP` environment variables and will add an `X-Real-IP` header to requests by default (helps avoid limiter 429 responses during local testing).
- `1k_wrk.lua` — a small wrk script (for wrk2) to vary queries; use wrk2's `-R` flag to fix the rate.
- `smoke_test.sh` — small sequential curl-based smoke test that issues a number of requests with an `X-Real-IP` header and reports status counts and latency percentiles. Useful to validate reachability before running heavy load tests.

Brief usage notes

- Run the smoke test first (quick and safe):

- Run the smoke test first (quick and safe):

```bash
./tools/loadtest/smoke_test.sh [COUNT] [URL] [X_REAL_IP]
# Example (direct to SearXNG port):
./tools/loadtest/smoke_test.sh 30 "http://127.0.0.1:7777/?q=test&format=json" 1.2.3.4

# Example (through Caddy reverse-proxy; preferred for local tests because Caddy forwards the client IP):
./tools/loadtest/smoke_test.sh 30 "http://127.0.0.1:80/?q=test&format=json"  # no X_REAL_IP needed when testing via Caddy with Host header
```

- Run the k6 1k script (install k6 first):

```bash
# default (localhost target):
k6 run tools/loadtest/1k_k6.js

# override target and IP header:
TARGET="http://127.0.0.1:7777/?q=test&format=json" X_REAL_IP=1.2.3.4 k6 run tools/loadtest/1k_k6.js
```

- wrk2 usage (add header with -H if limiter blocks):

```bash

# Example via Caddy (preferred): add the Host header so Caddy can route to the instance
wrk -t4 -c200 -d60s -R1000 -H 'Host: yourdomain.com' -s tools/loadtest/1k_wrk.lua --latency http://127.0.0.1:80

# If you want to send requests directly to SearXNG (bypass Caddy) and avoid 429, add X-Real-IP:
wrk -t4 -c200 -d60s -R1000 -H 'X-Real-IP: 1.2.3.4' -s tools/loadtest/1k_wrk.lua --latency http://127.0.0.1:7777
```

Notes about limiter 429 responses

- If you see HTTP 429 (Too Many Requests) during smoke tests, either run through the reverse proxy (Caddy) with proper Host/X-Forwarded headers or:
	- whitelist localhost in `searxng/limiter.toml` under `[botdetection.ip_lists]` (add `pass = ["127.0.0.1/32"]`), then ensure correct ownership and restart the `searxng` container; or
	- temporarily disable the limiter via environment (`SEARXNG_LIMITER=false`) in `docker-compose.yaml` for local testing only.


k6 example

1. Install k6: https://k6.io/docs/getting-started/installation
2. Run the script from one or more load-generating machines:

```bash
# single-machine run (may need multiple machines to achieve 1k RPS reliably)
k6 run tools/loadtest/1k_k6.js
```

wrk2 example

1. Use wrk2 (a fork of wrk that supports a fixed rate `-R`).
2. Example run (replace host with your Caddy or load-balancer hostname):

```bash
wrk -t4 -c200 -d60s -R1000 -s tools/loadtest/1k_wrk.lua --latency http://localhost:7777
```

Notes and advice

- Use multiple load generators if a single machine cannot produce 1k RPS.
- When testing, monitor the SearXNG containers and Redis metrics. Watch for 5xx errors and 429s which indicate throttling.
- If you plan to test through Caddy, run the load against Caddy's port (port 80/443) and include Host header if needed.
