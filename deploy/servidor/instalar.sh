#!/usr/bin/env bash
# Instala o Finanças G&J na VPS (Docker). Rode de dentro desta pasta:
#   bash instalar.sh
# Pergunta o que precisa, cria o .env (senhas aleatórias onde dá) e sobe tudo.
set -euo pipefail
cd "$(dirname "$0")"

command -v docker >/dev/null || { echo "Docker não encontrado. Instale com: curl -fsSL https://get.docker.com | sh"; exit 1; }
docker compose version >/dev/null 2>&1 || { echo "Falta o plugin 'docker compose'."; exit 1; }

# portas 80/443 livres? (o HTTPS precisa delas)
for p in 80 443; do
  if (ss -ltn 2>/dev/null || netstat -ltn 2>/dev/null) | awk '{print $4}' | grep -Eq "[:.]$p\$"; then
    if ! docker compose ps --services --status running 2>/dev/null | grep -q caddy; then
      echo "A porta $p já está em uso por outro programa (nginx/apache?). Libere-a antes de continuar."; exit 1
    fi
  fi
done

aleatorio() { head -c 48 /dev/urandom | base64 | tr -dc 'A-Za-z0-9' | head -c "${1:-32}"; }

if [ -f .env ]; then
  echo ".env já existe: mantendo as configurações atuais."
else
  IP="$(curl -fsS -4 https://ifconfig.me 2>/dev/null || hostname -I | awk '{print $1}')"
  PADRAO="financas.${IP//./-}.sslip.io"
  echo "Endereço do site. Sem domínio próprio, aceite o sugerido (sslip.io aponta para o IP da VPS)."
  read -r -p "Domínio [$PADRAO]: " DOMINIO; DOMINIO="${DOMINIO:-$PADRAO}"
  read -r -p "PIN de acesso ao app (o mesmo de hoje): " APP_PIN
  read -r -p "Token do webhook do WhatsApp (Enter = criar um novo): " TOKEN; TOKEN="${TOKEN:-$(aleatorio 32)}"
  read -r -p "Token da API do Painel dos Noivos (Enter = deixar sem): " PAINEL
  cat > .env <<ENV
DOMINIO=$DOMINIO
APP_PIN=$APP_PIN
APP_SECRET=$(aleatorio 48)
DB_SENHA=$(aleatorio 32)
WHATSAPP_WEBHOOK_TOKEN=$TOKEN
PAINEL_API_TOKEN=$PAINEL
AGENDAR_PAINEL=0
ENV
  chmod 600 .env
  echo ".env criado."
fi

set -a; . ./.env; set +a
echo ">> Construindo e subindo (a primeira vez leva alguns minutos)…"
docker compose up -d --build

echo ">> Esperando o site responder…"
for i in $(seq 1 60); do
  if docker compose exec -T app node -e "fetch('http://127.0.0.1:3000/api/saude').then(r=>r.json()).then(j=>{console.log(JSON.stringify(j));process.exit(j.banco==='ok'?0:1)}).catch(()=>process.exit(1))" 2>/dev/null; then break; fi
  sleep 3
done

cat <<FIM

==========================================================
 Finanças G&J no ar: https://$DOMINIO
==========================================================
 Próximos passos:
  1. Trazer os dados da Vercel/Neon:   bash migrar-neon.sh "URL_DO_NEON"
  2. Apontar o webhook da Evolution para:
       https://$DOMINIO/api/whatsapp?token=$WHATSAPP_WEBHOOK_TOKEN
     (cd ~/evolution e rode: bash ligar-webhook.sh financas $WHATSAPP_WEBHOOK_TOKEN
      com APP_URL=https://$DOMINIO na frente)
  3. No PythonAnywhere: PAINEL_WEBHOOK_URL=https://$DOMINIO/api/painel-noivos
  4. Entrar no site com o PIN e cadastrar a digital de novo (Ajustes > Acesso).
 Logs:       docker compose logs -f app
 Atualizar:  bash atualizar.sh
FIM
