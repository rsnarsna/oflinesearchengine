# Scaling guide: target 1,000 requests/second (practical, repo-focused)

This guide explains a pragmatic path to scale the repository's SearXNG deployment to handle ~1,000 requests/second (RPS) for API-like usage. It's written to work from the current Docker Compose setup and includes validation steps using local or distributed load generators.

Goal & success criteria
- Target: 1,000 RPS sustained for short tests (1–5 minutes) with P95 latency under 500ms for cached/fast responses.
- Success criteria:
  - 1,000 RPS sustained without 5xx errors
  - Average (P50) latency < 200ms for cached responses
  - P95 latency < 500ms for typical queries
  - No Redis timeouts or obvious resource exhaustion on the origin hosts

Assumptions and constraints
- This repo uses Docker Compose and local files for configuration. The approach below works for a small cluster (multiple hosts) or multi-container single-host tests. For production-grade scaling, move to Kubernetes or a VM/autoscaling group.
- Many queries are cacheable. If your workload is mostly unique queries, origin load will be higher and these strategies will be less effective.

1) Minimal architecture to reach 1k RPS

- Edge cache / short TTL CDN
  - Add a caching layer (Cloudflare, Fastly, Varnish) in front of Caddy for GET requests. Cache TTLs can be short (10–60s) and still reduce origin load significantly for repeated queries.

- Scale SearXNG replicas horizontally
  - Run several SearXNG containers behind Caddy. In local tests use `docker compose up --scale searxng=4` to experiment. In production use at least 3–5 replicas per origin node.

- Dedicated Redis (Valkey) instance
  - Put Redis on a separate machine or managed service to avoid resource contention. Monitor Redis ops/sec and latency.

2) Configuration changes (quick wins)

- Limit per-request work
  - In `searxng/settings.yml` disable heavy features for API mode: images, thumbnails, and any optional plugins that make external requests.

- Restrict formats for API clients
  - If clients only need JSON, remove `csv/rss/html` from `search.formats` to reduce server-side rendering overhead.

- Use reduced result counts
  - Return fewer items per response (e.g., 10 instead of 30) to reduce processing and bandwidth.

3) Docker Compose tuning for testing

- Increase container resources
  - When testing on a single host, give more CPU and memory to containers (via host or Docker engine settings). For local stress tests, ensure the host has enough NIC and CPU resources.

- Example: quick scale in development

```bash
# start 4 replicas of searxng (dev/testing only)
docker compose up --scale searxng=4 -d
```

4) Caching strategy (most impact)

- Full-response cache
  - Cache the entire JSON response keyed by normalized query + format + language + client scope. TTL: 10–60s depending on freshness needs.

- Use SWR and request coalescing
  - Serve stale response quickly while refreshing cache in background. Coalesce concurrent cache-miss requests so a single fetch populates the cache.

5) Redis sizing and tuning for 1k RPS

- For 1k RPS you can use a single reasonably-sized Redis (1–2 CPU, 2–4GB RAM) if keys are small and ops are mostly GETs. Monitor Redis latency and scale to a cluster if needed.

- Avoid hot keys; use hashed key prefixes if many writes happen.

6) Network and kernel tuning (host-level)

- Increase file descriptors and somaxconn on test hosts

```bash
sudo sysctl -w fs.file-max=200000
sudo sysctl -w net.core.somaxconn=65535
ulimit -n 100000
```

7) Load testing: validate 1k RPS

- Use `k6` or `wrk2` from one or more dedicated client machines. The local machine often cannot generate 1k RPS reliably—use 2–4 load generators if necessary.

- k6 example (see `tools/loadtest/1k_k6.js`): constant arrival rate of 1000 iterations/sec for 60s.

- wrk2 example (single client):

```bash
# from a machine with enough CPU and network (wrk2 variant with fixed rate)
wrk -t8 -c200 -d60s -R1000 --latency "http://<caddy-or-lb>/?q=test&format=json"
```

Validation checklist during the test
- Check HTTP status distribution (no 5xx) and 429 spikes.
- Observe P95 latency from the load generator (k6/wrk reports latency percentiles).
- Monitor SearXNG containers for CPU, memory, FD usage.
- Monitor Redis latency (avg and P99) and ops/sec.

8) Observability

- Export metrics to Prometheus and watch:
  - requests_per_second, http_errors, http_latency_p95, redis_latency, redis_ops

9) Quick rollback and mitigation plans

- If origin saturates:
  - Increase cache TTLs at edge
  - Reduce per-request work (smaller result sets, fewer plugins)
  - Add more replicas behind the load balancer

10) Next steps (implementation & validation)

1. Apply the configuration changes (disable heavy plugins, reduce result count, limit to JSON) in `searxng/settings.yml`.
2. Add a full-response cache (Redis) or configure CDN caching for GETs.
3. Start 3–5 replicas locally and run k6/wrk2 scripts from `tools/loadtest/`.
4. Monitor metrics and iterate on cache TTLs and replica counts until validation criteria pass.

If you want, I'll add the k6 and wrk2 scripts and a short how-to (I have scripts ready in `tools/loadtest/` that I will add now). After that I can help you run them and interpret results.
