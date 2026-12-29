# SearXNG settings reference (local project)

This document explains the important sections of `searxng/settings.yml` included in this repository
and how to change common values safely.

Important: SearXNG reads environment variables that can override values in the YAML file.
Common env vars used in this project:

- `SEARXNG_SETTINGS_PATH` — path to the settings file used by the container
- `SEARXNG_DEBUG` — enable debug mode
- `SEARXNG_PORT` / `SEARXNG_BIND_ADDRESS` — network binding
- `SEARXNG_BASE_URL` — public base URL
- `SEARXNG_LIMITER` — enable/disable limiter
- `SEARXNG_PUBLIC_INSTANCE` — enable public-instance features
- `SEARXNG_SECRET` — secret_key override
- `SEARXNG_VALKEY_URL` — valkey/redis URL
- `SEARXNG_IMAGE_PROXY` — enable/disable image proxy

Key sections

1) general

- `debug`: Set to `true` only for development. It increases logging and may expose extra information.
- `instance_name`: Displayed instance name.

2) search

- `safe_search`: 0 (off), 1 (moderate), 2 (strict)
- `autocomplete`: Enable an autocomplete backend such as `duckduckgo` or leave empty
- `formats`: The list of allowed output formats (e.g. `html`, `csv`, `json`, `rss`). Remove an item to disable that format.

Example to restrict formats to only HTML and JSON:

```yaml
search:
  formats:
    - html
    - json
```

3) server

- `port` / `bind_address`: Where SearXNG listens inside the container (default in this repo: `7777`, `0.0.0.0`).
- `base_url`: If set, ensures links in pages include the correct public URL. Highly recommended for reverse proxied setups.
- `limiter`: `true` or `false`. Controls whether the limiter (bot detection/rate limit) is active.
- `public_instance`: Enables features intended for public instances. If you are running a private instance, set to `false`.
- `secret_key`: Used for signing; override in production using `SEARXNG_SECRET`.
- `image_proxy`: Whether to proxy images through SearXNG (improves privacy when enabled).

To disable limiter via environment (useful when developing locally with an invalid `limiter.toml`):

```yaml
server:
  limiter: true
# or override in docker-compose environment
# - SEARXNG_LIMITER=false
```

4) valkey

- `url`: Example `valkey://redis:6379/0`. When running with Docker Compose, `redis` is the service name used in the `docker-compose.yaml`.

5) ui

- `default_theme`, `default_locale`, `infinite_scroll` and other UX options live here.

6) outgoing

- Controls outgoing timeouts and concurrency to search engines.
- `request_timeout` and `max_request_timeout` can be tuned if some engines are slow.

Plugins and engines

- `plugins:` - enable plugin configuration here.
- `engines:` - add or remove engine definitions here. Be careful: enabling some engines (like Google) may require API keys and proper tokens.

Files and overrides

- The container in this repo is set to read `/etc/searxng/settings.yml` via `SEARXNG_SETTINGS_PATH`.
- To test configuration changes locally: modify `searxng/settings.yml`, then run:

```bash
sudo docker compose restart searxng
```

Common edits and examples

- Add localhost to limiter passlist (dev helper):

```toml
[botdetection.ip_lists]
pass = ["127.0.0.1/32"]
```

- Change output formats to only html and rss:

```yaml
search:
  formats:
    - html
    - rss
```

Security notes

- Keep `secret_key` secret; do not commit production secrets into the repository.
- If exposing the instance publicly, review `public_instance`, `open_metrics`, and other flags that can leak information.

Further reading

See also `docs/usage_formats.md` for details on the available output formats and how to request them.
