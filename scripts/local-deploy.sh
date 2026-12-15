#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

proxy_container="${CLI_PROXY_CONTAINER:-cli-proxy-api}"
proxy_config="${CLI_PROXY_CONFIG:-$HOME/CLIProxyAPI/config.yaml}"
compose=(docker compose -f docker-compose.yml -f docker-compose.local-deploy.yml)

docker info >/dev/null
docker compose version >/dev/null
if [ "$(docker inspect -f '{{.State.Running}}' "$proxy_container" 2>/dev/null || true)" != true ]; then
  echo "Start the CLIProxyAPI container '$proxy_container' before running this script." >&2
  exit 1
fi

# Read the proxy's client key without printing it or checking it into Git.
if [ -z "${CLI_PROXY_API_KEY:-}" ]; then
  if [ ! -r "$proxy_config" ]; then
    echo "Set CLI_PROXY_API_KEY or provide a readable CLI_PROXY_CONFIG ($proxy_config)." >&2
    exit 1
  fi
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

if [ ! -f .env ]; then
  umask 077
  cat > .env <<EOF
POSTGRES_USER=artex
POSTGRES_DB=artex
POSTGRES_PASSWORD=$(openssl rand -hex 24)
ARTEX_RUNNER_TOKEN=$(openssl rand -hex 32)
EOF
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

"${compose[@]}" build artex artex-runner
"${compose[@]}" --profile build-only build artex-worker artex-egress-proxy
docker build -f Dockerfile.worker.custom -t "$ARTEX_WORKER_IMAGE" .
"${compose[@]}" up -d
echo "ARTEX: http://localhost:8787 (model: $ARTEX_LLM_MODEL)"
echo "Initial setup token: docker compose -f docker-compose.yml -f docker-compose.local-deploy.yml logs artex | grep 'Setup token'"
echo "Existing task worker containers must be recreated before they use the custom image."
