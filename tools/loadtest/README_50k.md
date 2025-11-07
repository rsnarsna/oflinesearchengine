# Advanced distributed load testing (50k RPS)

This file explains how to perform high-throughput tests (target: ~50,000 requests/sec) against your load balancer + SearXNG origin. Achieving 50k RPS requires multiple load-generator machines or cloud-based generators. The scripts below help you run coordinated tests.

Files

- `50k_k6.js` — k6 script prepared for constant-arrival-rate tests. Use the `RATE` env var per instance to split the global target across machines.
- `50k_wrk.lua` — wrk2 script for fixed-rate testing. Use `-R` with wrk2 and run multiple wrk2 instances across clients.
- `run_distributed_k6.sh` — helper to run multiple local k6 instances (lab use). For true distributed tests, run k6 on separate machines.


How to split rate across machines

- Determine the number of load-generator machines (N). Compute per-instance rate = TOTAL_RATE / N.

Example: to reach 50k RPS from 10 machines:

```bash
# per-instance rate
RATE=5000
# on each machine run
TARGET="http://lb.example.com/?q=test&format=json" X_REAL_IP=1.2.3.4 RATE=${RATE} k6 run tools/loadtest/50k_k6.js
```

Important local testing notes

- The `50k_k6.js` script respects `TARGET`, `RATE` and `X_REAL_IP` environment variables. When testing locally, prefer running the smaller `smoke_test.sh` first to validate reachability and to check for `429` responses from the limiter.
- If you see 429 responses during local smoke tests, either run your load through Caddy (which forwards client IP headers) or whitelist localhost in `searxng/limiter.toml` (add `[botdetection.ip_lists]\npass = ["127.0.0.1/32"]`) then restart the container.


k6 tips

- Use the constant-arrival-rate executor and set `preAllocatedVUs`/`maxVUs` high enough for your per-instance load.
- Aggregate results after runs — the k6 summary from each machine can be combined to understand global latency distribution.
- For more precise distributed coordination (single result aggregation), consider k6 Cloud or an orchestration tool.

wrk2 tips

- Use wrk2 with `-R` to fix request rate per process. Run multiple wrk2 processes across machines to reach the global target.
- Example (single machine, 10k RPS):

```bash
wrk -t8 -c200 -d60s -R10000 -s tools/loadtest/50k_wrk.lua --latency http://lb.example.com:80
```

Running many instances from one host (lab helper)

- `run_distributed_k6.sh` helps launch multiple local k6 processes that split the total RATE across local instances. It's useful for multi-core machines. It is NOT a substitute for distributed load generation across multiple network locations.

Monitoring and validation

- While testing, monitor:
  - LB metrics (connections, request rate, errors)
  - Origin SearXNG: CPU, memory, file descriptors, worker queues
  - Redis/Valkey: ops/sec, latency, blocked clients
  - Network: NIC utilization, packet loss/retransmits

- Look for:
  - rising P95/P99 latencies
  - 5xx errors and 429s
  - Redis latency spikes

Safety notes

- Do not run 50k RPS against a production-facing endpoint without authorisation; perform tests in a controlled environment and obey network policies.
