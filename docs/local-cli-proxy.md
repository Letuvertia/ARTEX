# Local ARTEX with CLIProxyAPI

The opt-in local deployment builds ARTEX and a custom sandbox worker image with
Python `requests` and `beautifulsoup4`, then starts the stack with an existing
CLIProxyAPI container. It defaults to the OpenAI-compatible endpoint
`http://cli-proxy-api:8317/v1` and model `gpt-6.1-terra`.

Prerequisites: Docker Engine with Compose and buildx, Python 3, OpenSSL, and a
running `cli-proxy-api` container with an authenticated provider. The proxy must
listen on its container interface, not only on its container's loopback. The
script attaches the proxy and ARTEX panel to the `artex_llm` Docker network;
the task worker remains on its separate sandbox network.

```bash
ARTEX_LOCAL_CLIPROXY=1 ./install.sh
```

The script reads the first quoted client key from
`~/CLIProxyAPI/config.yaml` (`access.api-keys`), or uses the
`CLI_PROXY_API_KEY` environment variable. These are proxy client credentials,
not provider OAuth tokens. Keep them private. Set `CLI_PROXY_CONFIG` to read a
different proxy config, or `CLI_PROXY_CONTAINER` for a different container name.
Set `ARTEX_LLM_MODEL` to override the default model. The original install script
handles `.env` and the PostgreSQL and runner passwords.

The runner uses `artex-worker:custom`. Update with
`ARTEX_LOCAL_CLIPROXY=1 ./update.sh` to rebuild both the upstream
`artex-worker:local` base and the custom image. Existing task worker containers
do not automatically change images:
stop or pause the affected task, recreate its worker through the runner's
normal lifecycle, and verify the new image before resuming it. The custom image
does not change Worker prompts or remove approval and sandbox controls.

For subsequent Compose commands include both files, for example:

```bash
docker compose -f docker-compose.yml -f docker-compose.local-deploy.yml ps
docker compose -f docker-compose.yml -f docker-compose.local-deploy.yml stop
```

On first startup, retrieve the one-time setup token with:

```bash
docker compose -f docker-compose.yml -f docker-compose.local-deploy.yml logs artex | grep 'Setup token'
```
