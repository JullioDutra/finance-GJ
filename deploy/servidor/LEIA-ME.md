# Finanças G&J no servidor próprio (VPS)

Tudo roda em Docker na mesma VPS da Evolution:

| Serviço | O que faz |
|---|---|
| `app` | o site (Next.js) |
| `db` | Postgres com os dados (volume `dados`) |
| `caddy` | HTTPS automático (Let's Encrypt) nas portas 80 e 443 |
| `agendador` | bom dia às 7h e lembrete de estudo às 20h (Brasília), em ponto |

## 1. Instalar

Na VPS (precisa de Docker; as portas 80 e 443 livres):

```bash
git clone https://github.com/JullioDutra/finance-GJ.git ~/financas-gj
cd ~/financas-gj && git checkout claude/eager-davinci-itfm8e
cd deploy/servidor && bash instalar.sh
```

O script pergunta o domínio, o PIN, o token do webhook do WhatsApp e o token do Painel dos Noivos,
cria o `.env` (senhas aleatórias para o resto) e sobe tudo.

Sem domínio próprio, aceite o sugerido: `financas.IP-COM-TRACOS.sslip.io` (o sslip.io aponta para o IP
da VPS e o Caddy tira o certificado HTTPS sozinho).

## 2. Trazer os dados da Vercel (Neon)

Pegue a URL do Neon (Vercel → projeto → Storage → Neon, ou o painel do Neon → Connection string) e rode:

```bash
bash migrar-neon.sh "postgresql://...neon.tech/neondb?sslmode=require"
```

Substitui o banco da VPS pelos dados do Neon. Pode rodar de novo se precisar (por exemplo, para pegar
lançamentos feitos na Vercel enquanto migrava).

## 3. Trocar os endereços

- **Evolution** (webhook da instância): `https://SEU_DOMINIO/api/whatsapp?token=SEU_TOKEN`
  ```bash
  APP_URL=https://SEU_DOMINIO bash ligar-webhook.sh financas SEU_TOKEN
  ```
- **PythonAnywhere** (Painel dos Noivos): `PAINEL_WEBHOOK_URL=https://SEU_DOMINIO/api/painel-noivos` e Reload.
- **Celular**: abrir o endereço novo, entrar com o PIN, cadastrar a digital de novo (Ajustes → Acesso)
  e instalar o app de novo na tela inicial. A digital da Vercel não vale no endereço novo.

## 4. Desligar a Vercel

Depois de confirmar que tudo funciona na VPS, pause o projeto na Vercel (Settings → Pause), senão o
bom dia de lá também é enviado.

## Dia a dia

```bash
docker compose logs -f app        # registros do site e do robô
docker compose logs -f agendador  # envios automáticos
bash atualizar.sh                 # puxa o código novo e reconstrói
bash backup.sh                    # backup do banco em ./backups
```

Backup automático todo dia às 3h:
```bash
(crontab -l 2>/dev/null; echo "0 3 * * * bash $PWD/backup.sh") | crontab -
```

Conferir as confirmações do Painel dos Noivos a cada 10 minutos: `AGENDAR_PAINEL=1` no `.env` e
`docker compose up -d`.
