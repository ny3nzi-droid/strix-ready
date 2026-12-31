# strix-ready

Boot-persistent setup for [Strix](https://github.com/usestrix/strix) (v1.8.1) on kernels without `ip_tables` (e.g. PREEMPT_RT custom router kernels), plus `bb-master strix` integration.

## What this fixes

| Blocker | Fix |
|---|---|
| `dockerd`: `Module ip_tables not found` | `docker.service.d/override.conf` with `--bridge=none` |
| `docker.socket` not enabled on boot | `systemctl enable docker.socket containerd docker` |
| `LLM CONNECTION FAILED` (opencode console / session header) | `~/.strix-go.env` on OpenRouter with consistent `STRIX_LLM`, `STRIX_EFFORT_LLMS`, `LLM_API_BASE` |
| `STRIX_EFFORT_LLMS` provider mismatch | all models on the same provider |
| `port 48080 could not be resolved for host exposure` / Caido `PermissionDeniedUserError` | `STRIX_PROXY` opt-in (default off) in `strix/core/runner.py` |
| Slow / hanging reasoning model | `openrouter/z-ai/glm-5.3-flash` (quick scan ~52s, exit 0) |

## Quick install

```bash
export STRIX_LLM_API_KEY="<your-openrouter-key>"
bash setup.sh
bb-master strix <target> quick "optional instruction"
```

No API key is stored in this repository. `setup.sh` writes `~/.strix-go.env` with mode `600`.

## Verified commands

```bash
systemctl is-enabled docker containerd docker.socket   # enabled x3
bash -n /root/lab-isolated/bugbounty/bb-master.sh      # OK
bb-master tools | grep strix                           # strix OK /usr/local/bin/strix
bb-master strix /tmp/smoke quick "quick smoke"          # Penetration test completed, EXIT:0
```
