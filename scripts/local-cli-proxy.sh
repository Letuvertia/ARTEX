#!/usr/bin/env bash
# Sourced by install.sh and update.sh when ARTEX_LOCAL_CLIPROXY=1.
local_cliproxy_setup() {
  mkdir -p "${CLI_PROXY_AUTH_DIR:-$HOME/CLIProxyAPI/auths}"
  export ARTEX_LLM_PROVIDER=openai
  export ARTEX_LLM_MODEL="${ARTEX_LLM_MODEL:-gpt-6.1-terra}"
  export ARTEX_LLM_BASE_URL=http://cliproxy:8317/v1
  export ARTEX_LLM_PRIVATE_ENDPOINTS=cliproxy:8317
  # ARTEX's OpenAI provider requires a non-empty key; the proxy ignores it.
  export OPENAI_API_KEY=unused
  export ARTEX_CLIPROXY_NETWORK=cliproxy-net
  export ARTEX_CLIPROXY_NETWORK_EXTERNAL=true
  docker network inspect cliproxy-net >/dev/null 2>&1 || docker network create cliproxy-net >/dev/null
  COMPOSE_CMD+=(--profile local-cliproxy)
  "${COMPOSE_CMD[@]}" up -d cliproxy
}
