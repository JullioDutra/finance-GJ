#!/usr/bin/env bash
# Backup do banco (um arquivo .sql.gz por dia em ./backups; guarda os últimos 30).
# Para agendar todo dia às 3h:  (crontab -l; echo "0 3 * * * bash $PWD/backup.sh") | crontab -
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p backups
docker compose exec -T db pg_dump -U financas -d financas --no-owner | gzip > "backups/financas-$(date +%F).sql.gz"
ls -1t backups/*.sql.gz | tail -n +31 | xargs -r rm -f
echo "backup: backups/financas-$(date +%F).sql.gz"
