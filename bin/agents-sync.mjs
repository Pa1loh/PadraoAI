#!/usr/bin/env node
// agents-sync [projeto=.]  → gera, a partir de agents/*.md, os papéis nos 3 CLIs:
//   Claude Code  → .claude/agents/<n>.md        (tools/disallowedTools reais)
//   Antigravity  → .agents/agents/<n>.md        (model flash|pro; subagent nativo)
//   dsh-tui etc. → .agents/skills/papel-<n>/    (SKILL.md: lido por dsh, agy e claude)
//   + skills /issue, /issue-criar e /proximas em .claude/skills e .agents/skills.
//   O dev de issue avulsa é a sessão da aba; o agent dev existe só para o lote paralelo do /proximas (worktree própria).
import { readdirSync, readFileSync, writeFileSync, mkdirSync, existsSync } from 'node:fs';
import { join, dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const SKILLS_DE_FLUXO = ['issue', 'issue-criar', 'proximas', 'fluxo-desenvolvimento'];
const MODELO_AGY ={ haiku: 'flash', sonnet: 'pro', opus: 'pro', inherit: 'inherit' };

export function lerAgente(texto) {
  const m = texto.match(/^---\n([\s\S]*?)\n---\n([\s\S]*)$/);
  if (!m) throw new Error('agente sem frontmatter');
  const meta = Object.fromEntries(m[1].split('\n').map((l) => {
    const i = l.indexOf(':');
    return [l.slice(0, i).trim(), l.slice(i + 1).trim()];
  }));
  return { meta, corpo: m[2].trim() };
}

const linhaSkills = (meta) => (meta.skills ? `\n\nSkills deste papel (carregue sob demanda): ${meta.skills}.` : '');
const fm = (campos) => `---\n${Object.entries(campos).filter(([, v]) => v).map(([k, v]) => `${k}: ${v}`).join('\n')}\n---\n`;

export function gerar({ meta, corpo }) {
  const texto = corpo + linhaSkills(meta) + '\n';
  const n = meta.name;
  return {
    [`.claude/agents/${n}.md`]: fm({ name: n, description: meta.description, model: meta.model, tools: meta.tools, disallowedTools: meta.disallowedTools, isolation: meta.isolation }) + texto,
    [`.agents/agents/${n}.md`]: fm({ name: n, description: meta.description, model: MODELO_AGY[meta.model] ?? 'inherit' }) + texto,
    [`.agents/skills/papel-${n}/SKILL.md`]: fm({ name: `papel-${n}`, description: `Assuma o papel ${n}. ${meta.description}` })
      + `${texto}\nLimites do papel (acesso: ${meta.acesso}): ferramentas permitidas = ${meta.tools}; proibidas = ${meta.disallowedTools ?? 'nenhuma'}. Respeite mesmo que a ferramenta não imponha.\n`,
  };
}

export function sincronizar(projeto, origem, { sobrescrever = true } = {}) {
  const escritos = [];
  for (const f of readdirSync(origem).filter((x) => x.endsWith('.md') && x !== 'README.md')) {
    const arquivos = gerar(lerAgente(readFileSync(join(origem, f), 'utf8')));
    for (const [rel, conteudo] of Object.entries(arquivos)) {
      const alvo = join(projeto, rel);
      if (!sobrescrever && existsSync(alvo)) continue;
      mkdirSync(dirname(alvo), { recursive: true });
      writeFileSync(alvo, conteudo);
      escritos.push(rel);
    }
  }
  // skills /issue (analista → TDD → revisor → PR) e /issue-criar (escreve a issue para agente): comandos explícitos, não esperança de delegação
  for (const nome of SKILLS_DE_FLUXO) {
    const skill = readFileSync(join(origem, '..', 'skills', nome, 'SKILL.md'), 'utf8');
    // Claude mantém o comando explícito (disable-model-invocation). dsh headless não tem slash
    // command e só enxerga skills invocáveis pelo modelo, então a cópia .agents perde o bloqueio.
    const skillModelo = skill.replace(/^disable-model-invocation: true\n/m, '');
    for (const [rel, conteudo] of [
      [`.claude/skills/${nome}/SKILL.md`, skill],
      [`.agents/skills/${nome}/SKILL.md`, skillModelo],
    ]) {
      const alvo = join(projeto, rel);
      if (!sobrescrever && existsSync(alvo)) continue;
      mkdirSync(dirname(alvo), { recursive: true });
      writeFileSync(alvo, conteudo);
      escritos.push(rel);
    }
  }
  return escritos;
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const origem = join(dirname(fileURLToPath(import.meta.url)), '..', 'agents');
  const escritos = sincronizar(resolve(process.argv[2] ?? '.'), origem);
  console.log(`Gerados (${escritos.length}):\n  ${escritos.join('\n  ')}`);
}
