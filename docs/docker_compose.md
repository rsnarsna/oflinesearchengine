# Docker Compose — start, test and troubleshoot

This repository contains a minimal `docker-compose.yaml` to run Caddy, SearXNG and Valkey/Redis locally.

Start the stack

```bash
cd /home/rsna/Documents/oflinesearchengine
sudo docker compose up -d
```

Test the instance

- Through Caddy (recommended, preserves client IP):

```bash
curl -I -H "Host: yourdomain.com" http://localhost:80
```

- Direct to SearXNG (useful for quick local checks):

```bash
curl -I -H "X-Real-IP: 1.2.3.4" http://localhost:7777
```

Useful docker commands

```bash
sudo docker ps --format "{{.ID}} {{.Names}} {{.Status}} {{.Ports}}"
sudo docker logs --tail 200 searxng
sudo docker compose restart searxng
```

Troubleshooting 429 Too Many Requests

- If you see HTTP 429 when curling `localhost:7777`, ensure the request includes `X-Real-IP` or use Caddy so
  the limiter can determine the client IP.
- For development, add `127.0.0.1/32` to `searxng/limiter.toml` under `[botdetection.ip_lists]` to whitelist local calls.
- After editing `limiter.toml`, make sure ownership is set and restart the container:

```bash
sudo chown 977:977 searxng/limiter.toml
sudo docker compose restart searxng
```

Expose ports carefully

- The `caddy` service maps `80` and `443` to the host. If you prefer not to expose Caddy's ports, comment out the
  `ports:` mapping and use the local testing block in `Caddyfile` (or use direct port mapping for searxng only).
- `redis` (valkey) is not exposed to the host by default. If you need external access, update `docker-compose.yaml` with
  a port mapping carefully and avoid exposing it to the public internet.

Enabling custom limiter.toml

- The compose file currently includes a minimal `searxng/limiter.toml`. If you replace it with a custom limiter,
  ensure it uses `botdetection.*` keys. An invalid top-level schema can prevent the worker process from starting.
