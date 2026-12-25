#!/usr/bin/env bash
set -Eeuo pipefail
cd "$HOME/Web"
exec 9>.portfolio-deploy.lock
flock -n 9 || { echo "Ya hay un despliegue en curso"; exit 1; }
dc() { docker compose "$@"; }
state="$HOME/Web/.portfolio-previous"
live=$(dc ps -q frontend)
[[ -n "$live" && -n "$(dc ps -q nginx)" ]] || { echo "Comprueba los servicios de Compose"; exit 1; }
image=$(docker inspect -f '{{.Config.Image}}' "$live")
[[ "$image" == *-frontend:latest ]] && dc config --images | grep -Fx "$image" || { echo "Imagen inesperada"; exit 1; }
dc up --help | grep -F -- '--wait-timeout' >/dev/null
dc exec -T nginx nginx -t
probe() {
  docker exec "$1" wget -qO- http://127.0.0.1/healthz | grep -qx ok &&
  docker exec "$1" wget -qO /dev/null http://127.0.0.1/
}
activate() {
  docker tag "$1" "$image" &&
  dc up -d --no-deps --no-build --pull never --force-recreate --wait --wait-timeout 120 frontend &&
  probe "$(dc ps -q frontend)" &&
  dc exec -T nginx nginx -t &&
  dc exec -T nginx nginx -s reload
}
if [[ ${1:-} == rollback ]]; then
  read -r previous < "$state"
  [[ "$previous" == portfolio-backup:* ]]
  activate "$previous"
  echo "Restaurada $previous"
  exit
fi
rev=$(git -C Portfolio rev-parse --verify "${1:?Indica un commit o rollback}^{commit}")
candidate="portfolio-candidate:$rev"
tmp=$(mktemp -d)
test_id=''
cleanup() {
  if [[ -n "$test_id" ]]; then docker rm -f "$test_id" >/dev/null || true; fi
  rm -rf -- "$tmp"
}
trap cleanup EXIT
git -C Portfolio archive "$rev:Portfolio" | tar -x -C "$tmp"
docker build --pull -t "$candidate" "$tmp"
test_id=$(docker run -d --network none "$candidate")
for i in {1..20}; do if probe "$test_id"; then break; fi; sleep 1; done
probe "$test_id"
for f in Yago_CV.pdf Yago_CV_en.pdf; do
  docker exec "$test_id" wget -qO- "http://127.0.0.1/assets/$f" | cmp - "$tmp/src/assets/$f"
done
[[ "$live" == "$(dc ps -q frontend)" ]]
previous="portfolio-backup:$(date +%Y%m%d-%H%M%S)"
docker tag "$(docker inspect -f '{{.Image}}' "$live")" "$previous"
printf '%s\n' "$previous" > "$state"
echo "Imagen anterior guardada en $previous"
if activate "$candidate"; then
  echo "Publicado $rev"
  dc ps frontend nginx meteoro
else
  echo "Error de activación. Intentando restaurar $previous" >&2
  activate "$previous"
  exit 1
fi
