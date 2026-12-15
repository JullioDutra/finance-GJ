#!/usr/bin/env bash
# Copia os dados do Neon (banco usado na Vercel) para o Postgres da VPS.
#   bash migrar-neon.sh "postgresql://usuario:senha@ep-xxxx.neon.tech/neondb?sslmode=require"
# Onde achar a URL: Vercel > projeto financas-gj > Storage > Neon > ".env.local" (DATABASE_URL),
# ou no painel do Neon > Connection string.
# ATENÇÃO: substitui o que já estiver no banco da VPS pelos dados do Neon.
set -euo pipefail
cd "$(dirname "$0")"
NEON="${1:?Informe a URL do Neon entre aspas}"
set -a; . ./.env; set +a

echo ">> Lendo do Neon…"
docker run --rm --network host postgres:17-alpine pg_dump "$NEON" --table=registros --no-owner --no-privileges --clean --if-exists > /tmp/gj-registros.sql
echo "   dump ok ($(wc -c < /tmp/gj-registros.sql) bytes)"

echo ">> Gravando no Postgres da VPS…"
docker compose exec -T db psql -v ON_ERROR_STOP=1 -q -U financas -d financas < /tmp/gj-registros.sql
docker compose exec -T db psql -U financas -d financas -c "select colecao, count(*) as registros from registros group by 1 order by 1"
rm -f /tmp/gj-registros.sql
docker compose restart app >/dev/null
echo ">> Pronto: dados migrados. Abra o site e confira os lançamentos."
