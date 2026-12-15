#!/usr/bin/env bash
# Baixa a versão nova do código e reconstrói o app (os dados ficam no volume do banco).
set -euo pipefail
cd "$(dirname "$0")"
git -C ../.. pull --ff-only
docker compose up -d --build
docker image prune -f >/dev/null
echo "Atualizado."
