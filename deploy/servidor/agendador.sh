#!/bin/sh
# Agendador das mensagens automáticas (roda dentro do container "agendador").
# Horários em UTC (o Brasil não tem horário de verão): 10h UTC = 7h de Brasília, 23h UTC = 20h.
# Chama o próprio app pela rede interna do Docker; o app manda no máximo uma vez por dia cada mensagem.
set -e
URL="http://app:3000"
{
  echo "0 10 * * * wget -qO- '$URL/api/bom-dia?token=$TOKEN' >/proc/1/fd/1 2>&1"
  echo "0 23 * * * wget -qO- '$URL/api/estudo?token=$TOKEN' >/proc/1/fd/1 2>&1"
  # confirmações do Painel dos Noivos (liga com AGENDAR_PAINEL=1 no .env)
  if [ "$AGENDAR_PAINEL" = "1" ]; then
    echo "*/10 * * * * wget -qO- '$URL/api/painel-noivos?token=$TOKEN' >/proc/1/fd/1 2>&1"
  fi
} > /etc/crontabs/root
echo "agendador: $(date) — tarefas:"
sed "s/token=[^']*/token=***/" /etc/crontabs/root
exec crond -f -l 8
