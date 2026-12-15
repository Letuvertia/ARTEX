#!/usr/bin/env bash
# Sourced by install.sh and update.sh when ARTEX_LOCAL_CLIPROXY=1.
local_cliproxy_setup() {
  local proxy="${CLI_PROXY_CONTAINER:-cli-proxy-api}"
  docker start "$proxy" >/dev/null || die "Create the CLIProxyAPI container '$proxy' first"
  docker network inspect artex-cliproxy >/dev/null 2>&1 || docker network create artex-cliproxy >/dev/null
  if [ "$(docker inspect -f '{{if index .NetworkSettings.Networks "artex-cliproxy"}}yes{{end}}' "$proxy")" != yes ]; then
    docker network connect artex-cliproxy "$proxy"
  fi
  # OPENAI_API_KEY comes from .env, or can be overridden via CLI_PROXY_API_KEY.
  if [ -n "${CLI_PROXY_API_KEY:-}" ]; then export OPENAI_API_KEY="$CLI_PROXY_API_KEY"; fi
  export ARTEX_LLM_PROVIDER=openai
  export ARTEX_LLM_MODEL="${ARTEX_LLM_MODEL:-gpt-6.1-terra}"
  export ARTEX_LLM_BASE_URL="http://${proxy}:8317/v1"
  export ARTEX_LLM_PRIVATE_ENDPOINTS="${proxy}:8317"
  export ARTEX_CLIPROXY_NETWORK=artex-cliproxy
  export ARTEX_CLIPROXY_NETWORK_EXTERNAL=true
}
