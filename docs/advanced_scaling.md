# Advanced scaling guide — target ~50k requests/second

This document explains a practical, multi-layer approach to scale a SearXNG-based API so it can serve very high throughput (example target: ~50,000 requests/second). Reaching 50k RPS reliably requires a combination of horizontal scaling, aggressive caching, request-coalescing, fast network and OS tuning, and good observability. The guidance below is technology-agnostic and contains concrete actions you can take with the current Docker Compose setup as a starting point.

Quick contract
- Inputs: incoming search requests (queries) from multiple applications/clients.
- Outputs: search results in requested format (html/json/csv/rss) within acceptable latency (target depends on SLA).
- Error modes to plan for: backend engine slowdowns, Redis/valkey saturation, rate limiting, network limits, file-descriptor exhaustion.

High-level strategy (summary)
- Push as much work out of the origin (SearXNG) as possible using caching and CDNs.
- Run many identical SearXNG instances behind a high-performance load balancer (Caddy, Nginx, HAProxy, or cloud LB).
- Use Redis/Valkey and result caches to avoid re-executing identical query pipelines.
- Tune OS and container networking (keepalive, connections, file-descriptors, epoll settings).
- Use asynchronous, pooled outgoing engine connections and limit per-request work.
- Autoscale worker pools based on real metrics and run load tests early.

1) Architecture and deployment patterns

- Edge caching / CDN
  - Put a caching layer in front of your instances for public, repeatable queries. Use a CDN (Fastly, Cloudflare) or Varnish to cache GET requests for short TTLs (e.g. 10–60s) and serve identical queries from cache instead of hitting origin.

- Load balancer + multiple SearXNG replicas
  - Run N replicas of SearXNG and load-balance across them. In Docker Compose you can scale with `docker compose up --scale searxng=10` but production should use Kubernetes or a container platform.
  - Use a load-balancer that supports connection re-use and health checks. Configure keep-alive and HTTP/2 if supported to reduce per-request handshake cost.

- Separate worker roles (optional)
  - If SearXNG performs blocking work (e.g., heavy engine calls), separate responsibilities: lightweight request frontends that serve cached or fast responses, and worker processes that perform heavy engine queries and populate caches.

2) Caching and request reduction (most impact)

- Result caching (best ROI)
  - Cache full responses for identical query+format+params combinations. Use Redis or an external cache (Memcached, Varnish). If typical queries are repeated, properly sized caches can reduce origin load by orders of magnitude.

- Partial caching / engine-level caching
  - Cache responses from downstream engines (search engines) for short TTLs so SearXNG can assemble results quickly.

- Fingerprinting and key design
  - Build cache keys from normalized query, language, filters, and format. Keep key size small. Consider prefixing keys by API client or application when per-client caching is required.

- Stale-while-revalidate and request coalescing
  - Serve stale cached results while revalidating in the background (SWR). Implement request coalescing to ensure one in-flight backend fetch populates the cache while other requests wait for that result.

3) Redis / Valkey scaling

- Use Redis dedicated instances and plan capacity
  - For 50k RPS you need Redis nodes sized for high ops/sec, low latency, and enough memory. Prefer managed Redis clusters or a Redis cluster with sharding.

- Avoid hot keys
  - Do not use a single key that all requests write to concurrently. Use sharded keys or client-specific prefixes.

- Configure persistence carefully
  - For high throughput use AOF with tuned fsync or RDB snapshots in non-blocking modes. Monitor write stalls.

4) Application tuning (SearXNG)

- Concurrency model
  - Ensure the application server (Gunicorn / uvicorn / ASGI workers used by SearXNG) is configured for many concurrent connections. Use async workers if the app is IO-bound.

- Reduce per-request work
  - Disable expensive features for API clients (images, thumbnails, heavy plugins) or provide a lightweight API path.

- Use connection pooling for outgoing engine calls
  - Reuse TCP connections, keep them alive, and limit the number of concurrent requests to each external engine to prevent head-of-line blocking.

5) Reverse-proxy and network tuning

- Caddy / HAProxy / Nginx tuning
  - Enable keep-alive, increase `max_conns` and tune timeouts. Example Caddy transport tuning (see Caddy docs) and configure `reverse_proxy` with appropriate `max_conns` and `lb_policy`.

- System kernel tuning (example Linux settings)
  - /proc/sys/net/core/somaxconn: increase to 10240
  - /proc/sys/net/ipv4/tcp_max_syn_backlog: increase
  - /proc/sys/fs/file-max: increase to allow many open FDs
  - ulimit -n (per process fd limit): increase to 100k+ for high loads
  - tcp_tw_reuse / tcp_fin_timeout: tune to reduce TIME_WAIT growth

6) Horizontal scaling and orchestration

- Kubernetes / container platform
  - Use a cluster with autoscaling (HPA) based on custom metrics (request rate, CPU, queue length). Use PodDisruptionBudgets and readiness/liveness probes.

- Service mesh / API gateway
  - For multi-application usage, consider an API gateway that handles API key management, rate-limiting, request routing and caching.

7) Load testing and capacity planning

- Start with realistic scenarios
  - Use k6, wrk2, or Locust. Test through the real path (CDN/LB -> Caddy -> SearXNG -> Redis -> engines) or use mocks for backend engines to measure origin capacity.

- Example wrk2 command (synthetic):

```bash
# Run from a machine with many CPU cores and network capacity
wrk -t32 -c4000 -d60s -R50000 --latency "http://<lb-or-caddy>/?q=test&format=json"
```

Notes: `wrk` puts large demands on the client machine; distribute load with multiple clients or use cloud-based load generators.

8) Observability and SLAs

- Metrics
  - Export application, Redis, and load-balancer metrics to Prometheus. Key metrics: request_rate, error_rate (5xx/429), P95/P99 latency, Redis ops/sec and latency, connection counts.

- Tracing and logs
  - Add distributed tracing (OpenTelemetry) to identify slow components. Keep structured logs and retain at least short-term traces for incidents.

9) Multi-application usage patterns

- Per-application API keys and quotas
  - Issue API keys per application and enforce quotas. Use a gateway or middleware to track usage and apply per-key caching.

- Client-specific caches and isolation
  - For heavy applications, give them dedicated cache namespaces so popular clients don’t evict each others' cache entries.

- Graceful degradation
  - If a backend engine is slow, serve partial results from cache and mark degraded state. Consider feature flags to reduce work per request.

10) Security, rate-limiting and fairness

- Keep a fair sharing model in place: per-IP or per-API-key rate limits.
- Use the limiter to protect origin; put conservative limits at ingress and allow higher internal rates from trusted internal services.

11) Operational checklist (practical steps)
 1. Add a CDN or Varnish in front of Caddy; cache GET responses for short TTLs.
 2. Implement result caching (Redis) with normalized keys and SWR.
 3. Run N replicas of SearXNG behind Caddy/HAProxy; configure keepalive, HTTP/2 and connection pooling.
 4. Move Redis to a cluster or managed service sized for high ops/sec.
 5. Tune OS kernel and ulimits on all nodes.
 6. Add Prometheus metrics and set up Grafana dashboards (RPS, latency P50/95/99, Redis latency, worker counts).
 7. Create k6/wrk2 scripts and run progressive load tests: 1k -> 5k -> 10k -> 25k -> 50k RPS. Identify bottlenecks and iterate.

Appendix: Practical tips and short commands

- Scale searxng in Docker Compose (development only):

```bash
docker compose up --scale searxng=5 -d
```

- Example k6 script (high-level): create `tools/loadtest/script.js` that replays varied queries and runs distributed from multiple machines.

Final notes
- Reaching 50k RPS from a single origin is expensive and fragile; the common pattern is to rely on caching and a global edge network to serve the majority of requests and only let the origin handle misses. If you want, I can:
  - Produce working `k6` and `wrk2` scripts to simulate multi-client traffic
  - Add example Kubernetes manifests and HPA configs for autoscaling
  - Draft a sample Redis cluster sizing guidance with CPU/memory estimates

Tell me which follow-up you prefer and I will implement it next (I can start with load-test scripts or a `docs/limiter_example.md`).
