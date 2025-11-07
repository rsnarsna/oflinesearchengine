SearXNG — local Docker Compose developer & test environment

This repository provides a compact, production-informed local environment to run
SearXNG behind Caddy with Valkey (Redis) for limiter/link_token features. It is
designed for development, functional testing, and controlled load-testing.

What this repo contains

- `docker-compose.yaml` — Caddy (reverse proxy), SearXNG, and Valkey (Redis)
- `Caddyfile` — example reverse proxy configuration that forwards client IP headers
- `searxng/settings.yml` — shipped sample configuration for SearXNG
- `searxng/limiter.toml` — limiter configuration (botdetection.* sections)
- `docs/` — focused documentation and runbooks (see list below)
- `tools/loadtest/` — k6 and wrk2 scripts for 1k and distributed 50k RPS tests, plus a smoke-test helper

Top-level quick start

1) Start the stack

```bash
cd /home/rsna/Documents/oflinesearchengine
sudo docker compose up -d
```

2) Preferred functional test (through Caddy)

```bash
curl -I -H "Host: yourdomain.com" http://127.0.0.1:80
```

3) Quick direct test to SearXNG (bypass Caddy)

```bash
curl -I -H "X-Real-IP: 1.2.3.4" http://127.0.0.1:8888
```

Notes on the limiter and testing

- SearXNG's limiter requires a client IP to make correct decisions. When you
  target SearXNG directly (port `8888`) you must provide `X-Real-IP` (or
  `X-Forwarded-For`) for tests, otherwise the limiter will often return HTTP
  429 (Too Many Requests).
- For local tests the recommended approach is to route traffic through Caddy and
  set the `Host` header (Caddyfile is configured for `yourdomain.com` by default).
  Caddy forwards the required headers so the limiter sees the correct client IP.
- For development only: you can whitelist the Docker host or docker-bridge range
  in `searxng/limiter.toml` (see `docs/loadtest_results.md` and
  `searxng/limiter.toml`) or set `SEARXNG_LIMITER=false` in `docker-compose.yaml`.

Useful commands

```bash
sudo docker ps --format "{{.ID}} {{.Names}} {{.Status}} {{.Ports}}"
sudo docker logs --tail 200 searxng
docker compose ps
```

Files you may edit

- `docker-compose.yaml` — ports, mounts and environment variables (e.g., `SEARXNG_LIMITER`)
- `searxng/settings.yml` — application settings and feature flags
- `searxng/limiter.toml` — limiter rules (use `botdetection.*` sections only)
- `Caddyfile` — your reverse-proxy configuration (replace `yourdomain.com` / email)

Documentation and runbooks (see `docs/`)

The `docs/` folder contains detailed guides that complement this README:

- `docs/docker_compose.md` — start/restart steps, testing and troubleshooting (429 guidance)
- `docs/settings.md` — annotated `settings.yml` fields and environment overrides
- `docs/usage_formats.md` — how to request `html`, `json`, `csv`, `rss` outputs
- `docs/features.md` — enabling/disabling limiter, image proxy, plugins and engines
- `docs/scaling_1k.md` — pragmatic guide to reach ~1k RPS from this compose setup
- `docs/advanced_scaling.md` — in-depth architecture & checklist for large-scale (50k RPS) deployments
- `docs/loadtest_results.md` — recorded smoke-test results and immediate remediation steps

Load testing (quick runbook)

1) Validate reachability with the smoke test (fast):

```bash
./tools/loadtest/smoke_test.sh 30 "http://127.0.0.1:80/?q=test&format=json"
# or, if you want to hit SearXNG directly (include X-Real-IP):
./tools/loadtest/smoke_test.sh 30 "http://127.0.0.1:8888/?q=test&format=json" 1.2.3.4
```

2) Run 1k RPS test (single machine or split across machines):

```bash
# using k6 (install first: https://k6.io/docs/getting-started/installation)
TARGET="http://127.0.0.1:80/?q=test&format=json" X_REAL_IP=1.2.3.4 k6 run tools/loadtest/1k_k6.js

# or wrk2 (fixed-rate):
wrk -t4 -c200 -d60s -R1000 -H 'Host: yourdomain.com' -s tools/loadtest/1k_wrk.lua --latency http://127.0.0.1:80
```

3) Distributed high-rate tests (50k RPS):

- Use `tools/loadtest/50k_k6.js` and run it across multiple load-generator machines.
- Use `run_distributed_k6.sh` to launch multiple local k6 processes for lab experiments
  (not a substitute for true distributed generation).

Safety & monitoring

- Do not run large-scale tests against public production endpoints without
  permission. Always use a controlled test environment.
- During tests monitor container and host metrics (CPU, memory, file-descriptors,
  network), and Redis latency/ops. Consider adding Prometheus/Grafana for live
  dashboards (I can add a compose profile if you want).

Developer notes and contribution

- This repository is intentionally small and opinionated so you can quickly test
  SearXNG behavior. The `docs/` content is curated to help you extend the
  instance safely.
- If you'd like, I can:
  - Add a conservative `docs/limiter_example.md` and a safe `limiter.toml` for dev
  - Add a mock engine backend and a compose profile to make origin work deterministic for load tests
  - Add Prometheus/Grafana compose setup for test-time metrics collection

Contact / next steps

Tell me which follow-up you want and I will implement it: add the limiter example, add the mock backend, add metrics, or prepare per-engine config guides.


