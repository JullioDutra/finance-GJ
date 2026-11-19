import { NextResponse } from "next/server";
import { bancoConfigurado, carregarBanco, lerInterno } from "@/lib/server/db";
import { conexaoSalva, enviarTexto } from "@/lib/server/evolution";
import { estadoConexao, lerEventos, nomeDoGrupo } from "@/lib/server/diagnostico";
import { painelConfigurado } from "@/lib/server/painel";
import { cartao } from "@/lib/whatsapp-modelos";

// Verificação do WhatsApp para a tela de Ajustes (exige o login do app, pelo proxy).
//  GET: grupo vinculado (com nome), conexão com a Evolution, últimas decisões do robô e envios agendados.
//  POST {"acao":"teste"}: manda uma mensagem de teste no grupo vinculado.

export async function GET() {
  if (!bancoConfigurado()) return NextResponse.json({ erro: "Banco não configurado" }, { status: 503 });
  const [banco, conexao, eventos, agendados] = await Promise.all([carregarBanco(), conexaoSalva(), lerEventos(), lerInterno<{ id: string; quando: string }>("_whatsapp_bomdia")]);
  const cfg = banco.config;
  const [estado, nomeGrupo] = conexao ? await Promise.all([estadoConexao(conexao), cfg.grupoWhatsapp ? nomeDoGrupo(conexao, cfg.grupoWhatsapp) : null]) : [null, null];
  // nomes dos outros grupos que aparecem nas últimas mensagens
  const outros = [...new Set(eventos.filter((e) => e.grupo && e.grupo !== cfg.grupoWhatsapp).map((e) => e.grupo!))].slice(0, 5);
  const nomes: Record<string, string> = {};
  if (conexao) for (const g of outros) nomes[g] = (await nomeDoGrupo(conexao, g)) ?? "";
  const ultimo = (prefixo: string) => agendados.filter((a) => (prefixo ? a.id.startsWith(prefixo) : /^\d{4}-/.test(a.id))).map((a) => a.quando).sort().pop() ?? null;
  return NextResponse.json({
    grupo: cfg.grupoWhatsapp ? { id: cfg.grupoWhatsapp, nome: nomeGrupo } : null,
    somenteGrupo: !!cfg.whatsappSomenteGrupo,
    telefones: { p1: !!cfg.telefoneP1, p2: !!cfg.telefoneP2 },
    evolution: conexao ? { servidor: new URL(conexao.servidor).host, instancia: conexao.instancia, estado } : null,
    eventos: eventos.map((e) => ({ ...e, grupoNome: e.grupo ? (e.grupo === cfg.grupoWhatsapp ? nomeGrupo : nomes[e.grupo]) || null : null })),
    agendados: { bomDia: ultimo(""), evangelho: ultimo("evangelho-"), estudo: ultimo("estudo-") },
    painel: painelConfigurado(),
  });
}

export async function POST(req: Request) {
  const { acao } = (await req.json().catch(() => ({}))) as { acao?: string };
  if (acao !== "teste") return NextResponse.json({ erro: "Ação desconhecida" }, { status: 400 });
  const banco = await carregarBanco();
  const conexao = await conexaoSalva();
  if (!conexao) return NextResponse.json({ ok: false, erro: "A Evolution ainda não é conhecida: mande qualquer mensagem no grupo." });
  if (!banco.config.grupoWhatsapp) return NextResponse.json({ ok: false, erro: "Nenhum grupo vinculado." });
  const ok = await enviarTexto(conexao, banco.config.grupoWhatsapp, cartao("*Teste de envio*", ["Se você está lendo isto, o robô consegue mandar mensagens neste grupo."]), banco.config.nomeRobo);
  return NextResponse.json({ ok, erro: ok ? undefined : "A Evolution recusou o envio (veja se o WhatsApp está conectado)." });
}
