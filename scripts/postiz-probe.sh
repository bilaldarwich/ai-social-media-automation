#!/usr/bin/env bash
set -euo pipefail

CONTAINER="${1:-postiz}"

state="$(docker inspect -f '{{.State.Status}}' "$CONTAINER" 2>/dev/null || true)"
[[ "$state" == "running" ]] || exit 1

# Prefer PM2's own process list, but never let a stale PM2 socket hang the
# backup health check. If PM2's CLI is unavailable, verify the three real
# application processes from Docker's host-side process table instead.
if ! timeout 10 docker exec "$CONTAINER" pm2 jlist 2>/dev/null | python3 -c '
import json, sys
data = json.load(sys.stdin)
required = {"backend", "frontend", "orchestrator"}
states = {
    p.get("name"): p.get("pm2_env", {}).get("status")
    for p in data
}
sys.exit(0 if all(states.get(x) == "online" for x in required) else 1)
'; then
    process_table="$(timeout 10 docker top "$CONTAINER" -eo cmd 2>/dev/null || true)"
    grep -Fq './dist/apps/backend/src/main.js' <<<"$process_table" || exit 1
    grep -Fq './dist/apps/orchestrator/src/main.js' <<<"$process_table" || exit 1
    grep -Fq 'next-server' <<<"$process_table" || exit 1
fi

# The real backend AND frontend must actually answer.
docker exec -i "$CONTAINER" node <<'NODE' >/dev/null 2>&1
const http = require("http");

function check(port) {
  return new Promise(resolve => {
    let finished = false;

    const finish = ok => {
      if (finished) return;
      finished = true;
      resolve(ok);
    };

    const req = http.get(
      { hostname: "127.0.0.1", port, path: "/", timeout: 5000 },
      res => {
        const ok = res.statusCode < 500;
        res.resume();
        finish(ok);
      }
    );

    req.on("error", () => finish(false));
    req.on("timeout", () => {
      req.destroy();
      finish(false);
    });
  });
}

Promise.all([check(3000), check(5000)]).then(results => {
  process.exit(results.every(Boolean) ? 0 : 1);
});
NODE
