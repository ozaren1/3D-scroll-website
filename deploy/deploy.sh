#!/usr/bin/env bash
# Run on the Mac from the repo root: builds the committed HEAD into linux/amd64 images here,
# loads them on the server and restarts the stack. The server never builds (1 GB of RAM).
# Usage: deploy/deploy.sh [root@host]   (key: DEPLOY_KEY, default ~/.ssh/portfolio_nl)
set -euo pipefail
HOST=${1:-root@193.7.203.191}
KEY=${DEPLOY_KEY:-$HOME/.ssh/portfolio_nl}
SSH=(ssh -i "$KEY" -o IdentitiesOnly=yes -o ServerAliveInterval=30 "$HOST")
TAG=$(git rev-parse --short HEAD)

[ -z "$(git status --porcelain)" ] || echo "Внимание: незакоммиченные изменения не попадут на сервер"
docker info > /dev/null 2>&1 || { echo "Docker на Mac не запущен (open -a Docker)"; exit 1; }

# Build from a clean copy of HEAD, so uncommitted files never end up in an image.
SRC=$(mktemp -d)
trap 'rm -rf "$SRC"' EXIT
git archive --format=tar HEAD | tar -x -C "$SRC"

echo "Собираю $TAG под linux/amd64…"
docker buildx build --platform linux/amd64 --load -t "portfolio-web:$TAG" -t portfolio-web:latest "$SRC"
docker buildx build --platform linux/amd64 --load -t "portfolio-api:$TAG" -t portfolio-api:latest "$SRC/backend"

# Send only the images the server doesn't already have (same image id = nothing changed).
send=()
for name in web api; do
  local_id=$(docker image inspect --format '{{.Id}}' "portfolio-$name:$TAG")
  remote_id=$("${SSH[@]}" "docker image inspect --format '{{.Id}}' portfolio-$name:latest 2>/dev/null || true" < /dev/null)
  [ "$local_id" = "$remote_id" ] && echo "portfolio-$name не изменился" || send+=("portfolio-$name:$TAG")
done
if [ ${#send[@]} -gt 0 ]; then
  echo "Отправляю ${send[*]}…"
  # The current images stay as :prev for a quick rollback (see README).
  "${SSH[@]}" 'for n in web api; do docker image inspect portfolio-$n:latest >/dev/null 2>&1 && docker tag portfolio-$n:latest portfolio-$n:prev; done; true' < /dev/null
  docker save "${send[@]}" | gzip -1 | "${SSH[@]}" 'gunzip | docker load'
  for img in "${send[@]}"; do "${SSH[@]}" "docker tag $img ${img%:*}:latest" < /dev/null; done
fi

# Compose file, Caddyfile and scripts: only the deploy folder lives on the server.
git archive --format=tar HEAD deploy | "${SSH[@]}" 'mkdir -p /opt/portfolio/app && tar -x -C /opt/portfolio/app && chmod +x /opt/portfolio/app/deploy/*.sh'
"${SSH[@]}" "/opt/portfolio/app/deploy/remote-update.sh $TAG" < /dev/null
