#!/usr/bin/env bash
# Boot-persistent Strix setup for kernels lacking ip_tables.
set -euo pipefail

: "${STRIX_LLM_API_KEY:?set STRIX_LLM_API_KEY to your OpenRouter key}"
[[ "$STRIX_LLM_API_KEY" =~ ^sk-or-v1-[A-Za-z0-9]+$ ]] || { echo "invalid OpenRouter key format" >&2; exit 1; }

# 1. Docker without legacy ip_tables/bridge NAT
mkdir -p /etc/docker /etc/systemd/system/docker.service.d
printf '{}\n' > /etc/docker/daemon.json
cat > /etc/systemd/system/docker.service.d/override.conf <<'UNIT'
[Service]
ExecStart=
ExecStart=/usr/sbin/dockerd --bridge=none -H fd:// --containerd=/run/containerd/containerd.sock
UNIT
systemctl daemon-reload
systemctl enable --now containerd docker.socket docker

# 2. LLM config (env only, mode 600; no key in this repo)
umask 077
cat > "$HOME/.strix-go.env" <<ENV
export STRIX_LLM="openrouter/z-ai/glm-5.3-flash"
export LLM_API_KEY="${STRIX_LLM_API_KEY}"
export LLM_API_BASE="https://openrouter.ai/api/v1"
export STRIX_API_TYPE="chat_completions"
export STRIX_EFFORT_LLMS="openrouter/z-ai/glm-5.3-flash"
export STRIX_OPENROUTER_STICKY_SESSIONS="0"
export STRIX_DOCKER_SANDBOX_NETWORK="host"
export STRIX_PROXY="0"
ENV
chmod 600 "$HOME/.strix-go.env"
# shellcheck disable=SC1091
. "$HOME/.strix-go.env"

# 3. Strix Caido proxy opt-in (default off)
RUNNER="/root/strix/strix/core/runner.py"
if [ -f "$RUNNER" ] && ! grep -q 'STRIX_PROXY' "$RUNNER"; then
  python3 - "$RUNNER" <<'PY'
import sys
p = sys.argv[1]
s = open(p).read()
if 'import os\n' not in s:
    s = s.replace('import logging\n', 'import logging\nimport os\n', 1)
s = s.replace(
    '    proxy: bool = True,\n',
    '    proxy: bool = os.environ.get("STRIX_PROXY", "").lower() in ("1", "true", "yes"),\n',
    1,
)
open(p, 'w').write(s)
PY
fi

printf 'strix-ready: OK (%s)\n' "$(strix --version)"
