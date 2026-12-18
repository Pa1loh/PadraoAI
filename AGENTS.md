# PadraoAI — Instruções para agentes

> Fonte única (Claude Code, Codex, Antigravity, dsh). `CLAUDE.md` aponta para cá (`@AGENTS.md`). Máx. ~120 linhas.
> Regras duras (cada uma com o porquê e a imposição): `inegociaveis.md`.

## O que é
Repo do padrão, não um app: `templates/`, `skills/`, `agents/`, `rules/` e `bin/` são copiados ou gerados para os projetos que adotam (`npx github:Pa1loh/PadraoAI init`).

## Comandos
- Testes: `npm test` (`node --test test/*.test.mjs`). Rode antes de todo commit.
- Contexto: `npm run lint:contexto`. Confere `AGENTS.md` ≤120 linhas e sem `@import`; skills ≤120 linhas com `description` ≤350 chars; papel ≤25 linhas e ≤2 skills.
- Guia: `npm run guia:check` (caminhos em `<code>`, âncoras, links e seções). `npm run guia` serve em `127.0.0.1`.
- CI (`.github/workflows/ci.yml`) roda `lint-contexto`, `guia:check` e `npm test`, e instala `jq` (hooks em `templates/.claude/hooks/*.sh`).

## Invariantes (o que nunca pode quebrar)
- `init` nunca sobrescreve: arquivo existente no projeto vai para "Já existiam, mantidos".
- `package.json` `files` define o que vai no pacote (`bin`, `agents`, `templates`, `dsh`, `skills/{issue,issue-criar,proximas,fluxo-desenvolvimento}`).
- `extras/infra-pessoal/` é homelab do mantenedor, fora do padrão. Não copie nem cite em template.
- `AGENTS.md` ≤120 linhas e sem `@import` (Antigravity e dsh leem o texto literal). `templates/AGENTS.md` também passa no lint.
- `templates/.claude/settings.json` e `dsh/hooks.json` registram os mesmos hooks (`test/agents-sync.test.mjs` falha se divergirem).
- Gemini CLI é legado: não crie `GEMINI.md` nem o cite como fonte de instrução.
- Exceção ao lint de contexto só em `.contexto-allow`, com motivo escrito.

## Armadilhas conhecidas
- `skills/ai-memory-*` são gerenciadas pelo ai-memory (`ai-memory-managed`); `skills/security-audit` e `skills/worktrees` são vendorizadas (`.contexto-allow`). Não edite à mão.
- `agents/*.md` é a fonte dos papéis; `.claude/agents/`, `.agents/` e `papel-*` são saída de `bin/agents-sync.mjs`.
- Claude impõe `tools` e hooks; `dsh` impõe hooks via `bin/dsh-setup.mjs`; Codex usa sandbox + `AGENTS.md`/`.agents/skills/`; Antigravity lê `AGENTS.md` + `.agents/` (enforcement no CI).
- Escrita single-threaded por worktree; pesquisa e revisão podem ser paralelas.

## Fluxo rápido
Só `master` (sem `develop`/`release`). Toda mudança nasce em `feature/<N>-<slug>` (ou `feature/<slug>` sem issue) em `git worktree` própria, com PR para `master`, CI verde e merge humano. Sem `--no-verify`, sem `push --force` (só `--force-with-lease` na própria `feature/` após rebase). Após confirmar `merged_at`, apague branch e worktree (`fluxo-desenvolvimento`).
Decisões duráveis: `docs/adr/` (modelo `0000-modelo.md`). Pesquisa base: `docs/pesquisa-padrao-2026-12.md`.

## Guia de desenvolvimento
- Produto, regras e receitas: `docs/guia-de-desenvolvimento/index.html` (`npm run guia`).
- Mudou regra, fluxo, convenção ou comando? Atualize a seção do guia no mesmo PR e rode `npm run guia:check`.

## Time de agentes (`node bin/padraoai.mjs agents`)
`/issue-criar`, `/issue <nº>` e `/proximas` seguem `skills/`. `docs/engines.yml` guarda engine por papel e `docs/agent-log.md` o registro por issue.
Este repo não tem infra nem deploy próprios (`infra`/`deploy` sem host). Não use `@import` neste arquivo.
