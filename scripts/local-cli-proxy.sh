#!/usr/bin/env bash
# Sourced by install.sh and update.sh when ARTEX_LOCAL_CLIPROXY=1.
local_cliproxy_setup() {
  local proxy_container="${CLI_PROXY_CONTAINER:-cli-proxy-api}"
  local proxy_config="${CLI_PROXY_CONFIG:-$HOME/CLIProxyAPI/config.yaml}"
  if [ "$(docker inspect -f '{{.State.Running}}' "$proxy_container" 2>/dev/null || true)" != true ]; then
    die "Start the CLIProxyAPI container '$proxy_container' first"
  fi
  if [ -z "${CLI_PROXY_API_KEY:-}" ]; then
    [ -r "$proxy_config" ] || die "Set CLI_PROXY_API_KEY or provide a readable CLI_PROXY_CONFIG"
    CLI_PROXY_API_KEY="$(python3 - "$proxy_config" <<'PY'
import re
import sys
from pathlib import Path

text = Path(sys.argv[1]).read_text()
match = re.search(r'(?m)^access:\s*$', text)
if match:
    section = text[match.end():].split('\n', 1)[1]
    section = re.split(r'(?m)^[a-zA-Z][\w-]*:', section, maxsplit=1)[0]
    keys = re.search(r'(?m)^  api-keys:\s*$', section)
    if keys:
        item = re.search(r'(?m)^    - ["\']([^"\']+)["\']\s*$', section[keys.end():])
        if item:
            print(item.group(1))
            sys.exit(0)
sys.exit('No quoted access.api-keys entry found; set CLI_PROXY_API_KEY explicitly.')
PY
)"
  fi
  export OPENAI_API_KEY="$CLI_PROXY_API_KEY"
  export ARTEX_LLM_PROVIDER=openai
  export ARTEX_LLM_MODEL="${ARTEX_LLM_MODEL:-gpt-6.1-terra}"
  export ARTEX_LLM_BASE_URL="http://${proxy_container}:8317/v1"
  export ARTEX_LLM_PRIVATE_ENDPOINTS="${proxy_container}:8317"
  export ARTEX_WORKER_IMAGE=artex-worker:custom
  docker network inspect artex_llm >/dev/null 2>&1 || docker network create artex_llm >/dev/null
  if [ "$(docker inspect -f '{{if index .NetworkSettings.Networks "artex_llm"}}yes{{end}}' "$proxy_container")" != yes ]; then
    docker network connect artex_llm "$proxy_container"
  fi
  COMPOSE_CMD+=(-f docker-compose.yml -f docker-compose.local-deploy.yml)
}

local_cliproxy_build_worker() {
  docker build -f Dockerfile.worker.custom -t "$ARTEX_WORKER_IMAGE" .
}
