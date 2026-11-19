import "server-only";
import { gravarInterno, lerInterno } from "./db";
import type { ConexaoEvolution } from "./evolution";

// Verificação do WhatsApp (Ajustes): guarda as últimas decisões do robô sobre mensagens de vocês
// (os registros da Vercel no plano gratuito só duram 1 hora) e consulta a Evolution.

export interface EventoDiag {
  quando: string;
  onde: string; // "grupo de finanças", "outro grupo", "privado", "comigo mesmo"
  grupo?: string; // jid do grupo (para mostrar o nome)
  quem: string; // p1, p2, robô, desconhecido
  comando: string; // primeira palavra, sem o resto da mensagem
  decisao: string;
}

const MAX = 25;

export async function registrarEvento(e: EventoDiag) {
  try {
    const atual = (await lerInterno<{ id: string; eventos: EventoDiag[] }>("_whatsapp_diag"))[0];
    const eventos = [e, ...(atual?.eventos ?? [])].slice(0, MAX);
    await gravarInterno("_whatsapp_diag", "eventos", { id: "eventos", eventos });
  } catch (err) {
    console.error("diagnóstico: não registrou", err);
  }
}

export async function lerEventos(): Promise<EventoDiag[]> {
  return (await lerInterno<{ id: string; eventos: EventoDiag[] }>("_whatsapp_diag"))[0]?.eventos ?? [];
}

async function getEvolution<T>(c: ConexaoEvolution, caminho: string): Promise<T | null> {
  try {
    const res = await fetch(`${c.servidor}${caminho}`, { headers: { apikey: c.apikey }, signal: AbortSignal.timeout(8000), cache: "no-store" });
    if (!res.ok) return null;
    return (await res.json()) as T;
  } catch {
    return null;
  }
}

/** "open" = WhatsApp conectado; "close"/"connecting" = desconectado; null = Evolution não respondeu. */
export async function estadoConexao(c: ConexaoEvolution): Promise<string | null> {
  const r = await getEvolution<{ instance?: { state?: string }; state?: string }>(c, `/instance/connectionState/${encodeURIComponent(c.instancia)}`);
  return r ? (r.instance?.state ?? r.state ?? "desconhecido") : null;
}

/** Nome (assunto) de um grupo do WhatsApp. */
export async function nomeDoGrupo(c: ConexaoEvolution, jid: string): Promise<string | null> {
  const r = await getEvolution<{ subject?: string }>(c, `/group/findGroupInfos/${encodeURIComponent(c.instancia)}?groupJid=${encodeURIComponent(jid)}`);
  return r?.subject ?? null;
}
