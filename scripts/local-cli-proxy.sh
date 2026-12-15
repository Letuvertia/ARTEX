#!/usr/bin/env bash
# Sourced by install.sh and update.sh when ARTEX_LOCAL_CLIPROXY=1.
local_cliproxy_setup() {
  local proxy="${CLI_PROXY_CONTAINER:-cli-proxy-api}"
  docker start "$proxy" >/dev/null || die "Create the CLIProxyAPI container '$proxy' first"
  docker network inspect cliproxy-net >/dev/null 2>&1 || docker network create cliproxy-net >/dev/null
  if [ "$(docker inspect -f '{{if index .NetworkSettings.Networks "cliproxy-net"}}yes{{end}}' "$proxy")" != yes ]; then
    docker network connect cliproxy-net "$proxy"
  fi
  # OPENAI_API_KEY comes from .env, or can be overridden via CLI_PROXY_API_KEY.
  if [ -n "${CLI_PROXY_API_KEY:-}" ]; then export OPENAI_API_KEY="$CLI_PROXY_API_KEY"; fi
  if ! "${COMPOSE_CMD[@]}" config --format json | python3 -c 'import json,sys; sys.exit(not json.load(sys.stdin)["services"]["artex"]["environment"].get("OPENAI_API_KEY"))'; then
    die "Set OPENAI_API_KEY in .env to a client key from CLIProxyAPI access.api-keys (or set CLI_PROXY_API_KEY)"
  fi
  export ARTEX_LLM_PROVIDER=openai
  export ARTEX_LLM_MODEL="${ARTEX_LLM_MODEL:-gpt-6.1-terra}"
  export ARTEX_LLM_BASE_URL="http://${proxy}:8317/v1"
  export ARTEX_LLM_PRIVATE_ENDPOINTS="${proxy}:8317"
  export ARTEX_CLIPROXY_NETWORK=cliproxy-net
  export ARTEX_CLIPROXY_NETWORK_EXTERNAL=true
}
