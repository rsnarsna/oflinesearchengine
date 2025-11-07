# Features and how to enable them

This page explains how to enable/disable common SearXNG features in this project and what files to edit.

Limiter (bot detection / rate limit)

- Configuration: `searxng/limiter.toml` (use `botdetection.*` sections — do NOT add a top-level `limiter` key)
- Enable/Disable: `server.limiter` in `searxng/settings.yml` or the environment variable `SEARXNG_LIMITER`
- When running behind a reverse proxy (Caddy), ensure Caddy forwards `X-Real-IP` and `X-Forwarded-For` so
  SearXNG can see the real client IP address.

Valkey / Redis (link tokens, caching)

- Configuration: `searxng/settings.yml` → `valkey.url` (default in this repo: `valkey://redis:6379/0`)
- The `redis` service in `docker-compose.yaml` provides this service.

Image proxy

- `server.image_proxy` toggles whether SearXNG proxies images. When enabled, images are fetched server-side
  which improves privacy for users.

Autocompleter

- `search.autocomplete` selects the default autocompleter (e.g. `duckduckgo`). Change it in `settings.yml`.

Plugins

- The `plugins` section in `settings.yml` allows enabling plugin configuration. See SearXNG docs for plugin
  formats and plugin-specific options.

Engines

- Engines are declared under the `engines:` section in `settings.yml`.
- Many engines require API keys or extra configuration; do not commit secrets into the repository. Prefer
  environment variables or external secrets for production.

Mounting custom config files (Docker Compose)

- `docker-compose.yaml` in this repo mounts `searxng/settings.yml` into the container at `/etc/searxng/settings.yml`.
- If you add a custom `searxng/limiter.toml`, update the `searxng` service to mount it and ensure ownership:

```bash
sudo chown 977:977 searxng/limiter.toml
sudo docker compose restart searxng
```

Security and production tips

- Do not expose Redis to the public internet unless you secure it.
- Keep `secret_key` and API keys out of the repository.
- Use a proper base_url and TLS (Caddy can obtain certs automatically for public domains).

If you'd like I can prepare an `docs/engines.md` for configuring specific engines (Google, DuckDuckGo, Bing,
etc.) and show how to store API keys using environment variables.
