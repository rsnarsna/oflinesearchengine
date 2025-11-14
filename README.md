Very very simple guide — SearXNG (Docker Compose)

Quick summary

This is a tiny, local Docker Compose setup that runs:
- Caddy (reverse proxy)
- SearXNG (the search app)
- Redis / Valkey (used by SearXNG for limiter/link_token)

Location: /home/rsna/Documents/oflinesearchengine

1) Start the stack

```bash
cd /home/rsna/Documents/oflinesearchengine
sudo docker compose up -d
```

2) Test the web UI

- localhost => http://127.0.0.1:8888/

- Preferred (goes through Caddy and forwards client IP):

```bash
curl -I -H "Host: yourdomain.com" http://localhost:80
```

- Quick local test (direct to SearXNG):

```bash
curl -I -H "X-Real-IP: 1.2.3.4" http://localhost:8888
```

Notes: if you `curl` the searxng port directly without an X-Real-IP or via Caddy, the limiter may block the request (HTTP 429) because no client IP headers are present.

3) If SearXNG returns 429 (Too Many Requests)

- Either test via Caddy (see Host header example above), or
- Add localhost to the limiter passlist (quick dev option): edit `searxng/limiter.toml` and add under `[botdetection.ip_lists]`:

```toml
pass = ["127.0.0.1/32"]
```

Then ensure file ownership is correct and restart SearXNG:

```bash
sudo chown 977:977 searxng/limiter.toml
sudo docker compose restart searxng
```

4) Quick ways to disable limiter (dev only)

- Edit `searxng/settings.yml` and set:

```yaml
server:
  limiter: false
  public_instance: false
```

Then restart the service:

```bash
sudo docker compose restart searxng
```

5) Useful commands

```bash
sudo docker ps --format "{{.ID}} {{.Names}} {{.Status}} {{.Ports}}"
sudo docker logs --tail 200 searxng
curl -I http://localhost:8888
```

6) Files you may edit

- `docker-compose.yaml` — ports and mounts
- `searxng/settings.yml` — main SearXNG settings
- `searxng/limiter.toml` — limiter rules (must use `botdetection.*` sections)
- `Caddyfile` — reverse proxy; must forward `X-Real-IP`/`X-Forwarded-For` to use limiter correctly

If you want, I can add a conservative `limiter.toml` example, tune timeouts/pools for higher load, or enable/disable specific engines. Say which of those you want next.

----
Small and focused — that's all for now.

