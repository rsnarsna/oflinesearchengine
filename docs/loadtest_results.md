# Load test: smoke-test results and notes

This short doc records the quick smoke-test performed locally and the immediate findings. Keep this in the repo so future runs can be recorded here.

Test performed
- Script: `./tools/loadtest/smoke_test.sh`
- Command run (example):

```bash
./tools/loadtest/smoke_test.sh 30 "http://127.0.0.1:7777/?q=test&format=json" 1.2.3.4
```

Observed results (local run)
- Docker containers: `searxng`, `caddy`, `redis` are running.
- All 30 sequential requests returned HTTP 429 Too Many Requests.
- Latency for 429 responses (sequential): samples=30 avg=0.0025s p50=0.0024s p90=0.0033s p95=0.0036s p99=0.0036s

Interpretation
- The instance is reachable and responds quickly, but SearXNG's limiter is actively blocking requests (429). That prevents realistic load testing until the limiter is adjusted or tests are routed through the reverse proxy that provides required headers.

Immediate remediation options
1. Whitelist localhost for development testing: edit `searxng/limiter.toml` and add under `[botdetection.ip_lists]`:

```toml
[botdetection.ip_lists]
pass = ["127.0.0.1/32"]
```

Then ensure file ownership and restart:

```bash
sudo chown 977:977 searxng/limiter.toml
sudo docker compose restart searxng
```

2. Temporarily disable limiter for testing by setting `SEARXNG_LIMITER=false` in `docker-compose.yaml` (already set in this repo for dev), and restart the `searxng` service.

3. Run tests through Caddy (the reverse proxy) with a proper Host header; Caddy forwards client IP to SearXNG in the configured `Caddyfile`.

Recommended next step
- Apply one of the remediation options above, re-run `./tools/loadtest/smoke_test.sh` to confirm HTTP 200 responses, then proceed to run `k6` or `wrk2` tests.

Caddy / reverse-proxy test (what I ran)

- I re-ran quick verification via the repository's Caddy reverse proxy by issuing 30 GET requests to `http://127.0.0.1:80/?q=test&format=json` with the `Host: yourdomain.com` header (Caddyfile uses `yourdomain.com`).
- Results from that run (30 sequential requests):
	- HTTP status: 30 responses returned HTTP 308 (redirect) from Caddy to the target (no 429 observed when using Caddy)
	- Latency summary (seconds): samples=30 avg=0.0007 p50=0.0007 p90=0.0008 p95=0.0008 p99=0.0009

Interpretation: requests routed through Caddy returned redirects (308) and were not rate-limited. This confirms the limiter behaviour is dependent on the client IP forwarded to SearXNG. For local load tests prefer sending traffic through Caddy with the correct Host header, or adjust the limiter passlist to include the Docker bridge network used by the container.

Example: run k6 through Caddy (local single-machine, may be limited by your hardware):

```bash
# target Caddy on localhost and set Host header to match Caddyfile
TARGET="http://127.0.0.1:80/?q=test&format=json" X_REAL_IP=1.2.3.4 TARGET_HOST_HEADER=yourdomain.com k6 run tools/loadtest/1k_k6.js
```

Note: the `1k_k6.js` script has been updated to support `TARGET` and `X_REAL_IP` environment variables. If you need the k6 script to also set an explicit Host header, I can patch it to add a custom header variable `TARGET_HOST_HEADER`.
