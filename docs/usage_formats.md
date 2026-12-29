# Output formats and how to request them

SearXNG can produce results in several formats. This document explains the commonly used formats
and how to request them from the instance.

Supported formats in this repo (default `searxng/settings.yml`):

- html — Default web user interface (full result page)
- json — Machine-readable JSON (useful for integrations)
- rss — RSS feed of results (useful for feed readers)
- csv — Comma-separated values; compact tabular export

Requesting formats

You can generally request a format by using the `format` parameter in the URL. Examples:

- HTML (default)

```bash
curl -s "http://localhost:7777/?q=privacy"
```

- JSON

```bash
curl -s "http://localhost:7777/?q=privacy&format=json"
```

- RSS

```bash
curl -s "http://localhost:7777/?q=privacy&format=rss"
```

- CSV

```bash
curl -s "http://localhost:7777/?q=privacy&format=csv"
```

Notes and caveats

- Some engines may not produce results in every format. When an engine does not support a given
  output type, SearXNG will include results from engines that do.
- For privacy, SearXNG can be configured to accept POST queries in preference to GET. If your
  instance is configured with `server.method: "POST"` you may need to use a simple script or
  the web UI to run searches. Default is often POST in modern SearXNG setups.
- The `formats` list in `searxng/settings.yml` controls which formats are available. Remove a format
  from that list to deny access to it.

Examples

- Basic JSON search with human-readable output (pretty) using `jq`:

```bash
curl -s "http://localhost:7777/?q=privacy&format=json" | jq
```

- Save CSV results to file:

```bash
curl -s "http://localhost:7777/?q=privacy&format=csv" -o results.csv
```

If you want me to add examples for authenticated engine exports or for specific engines (Google, DuckDuckGo,
etc.), tell me which engines you plan to enable and I will extend this guide.
