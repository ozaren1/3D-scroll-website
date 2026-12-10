#!/usr/bin/env bash
# Runs on the server after deploy/deploy.sh has loaded the new images: restarts the stack on them,
# waits for the site to answer and drops images no tag points to any more.
set -euo pipefail
cd "$(dirname "$0")"
E=/opt/portfolio/.env

# Always new containers: nothing written inside the old ones survives a deploy.
docker compose --env-file "$E" up -d --force-recreate --remove-orphans
docker compose --env-file "$E" exec -T web node -e "
  (async () => { for (let i = 0; i < 30; i++) { try { const r = await fetch('http://localhost:3000/'); if (r.ok) return; } catch {} await new Promise(r => setTimeout(r, 1000)); } process.exit(1); })()
"
# Keep :latest and :prev of each image; older version tags go.
for n in web api; do
  # :prev is missing after the first deploy; inspect then fails, which is fine.
  keep="$(docker image inspect --format '{{.Id}}' portfolio-$n:latest portfolio-$n:prev 2>/dev/null || true)"
  docker image ls --format '{{.Repository}}:{{.Tag}} {{.ID}}' "portfolio-$n" | while read -r ref id; do
    case "$ref" in *:latest|*:prev) continue ;; esac
    case "$keep" in *"$id"*) ;; *) docker image rm "$ref" > /dev/null ;; esac
  done
done
docker image prune -f > /dev/null
docker compose --env-file "$E" ps --format '{{.Name}} {{.Status}}'
echo "DEPLOY-DONE ${1:-}"
