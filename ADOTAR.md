# Roteiro de adoção

Serve para projeto **novo** ou **existente**. Princípio: instalar o mínimo que muda o comportamento, com enforcement mecânico.

## 0. Descobrir (sem perguntar o que o repo responde)
Ler: manifestos (`*.sln`, `package.json`…), CI existente, README, `git log -20`. Perguntar só o que faltar:
stack e comando de build/teste · onde roda em produção e como faz deploy · há dados sensíveis/credenciais de terceiros? · um dev ou time?

## 1. Instrução do agente
- Criar `AGENTS.md` (≤ ~120 linhas, alvo 30–100) a partir de `templates/AGENTS.md`: stack, comandos, invariantes, armadilhas, fluxo rápido e ponteiros.
- `CLAUDE.md` = só `@AGENTS.md`. Não crie `GEMINI.md` (Gemini CLI é legado).
- Compatível com Claude Code, OpenAI Codex, Antigravity e dsh (`AGENTS.md` + `.agents/skills/`).
- Domínio extenso → `.claude/rules/*.md` com `paths:` ou `docs/`. Projeto com `AGENTS.md`/`CLAUDE.md` grande → **enxugar**.

## 2. Enforcement (o que torna as regras reais)
Escolher o que cabe na stack, a partir de `templates/`:
- pre-commit: gitleaks + format · pre-push: testes unitários
- hooks do agente (`.claude/settings.json`): `bloqueia-segredos.sh` (`Read|Edit|Write` em `.env*`, `*.pem`, `*.key`, `*.session`, chaves SSH; libera `*.example`/`*.exemplo`); `bloqueia-comandos.sh` (`--no-verify`, `push --force` salvo `--force-with-lease` em `feature/`, push direto em `master`/`main`, `gh pr merge`, `ssh` fora de `infra|deploy`); `valida-issue.sh`; comandos registrados como `"$CLAUDE_PROJECT_DIR"/.claude/hooks/...` para valer mesmo depois de `cd`; `PostToolUse` leve só para format/lint por arquivo
- CI: build + teste + gitleaks + `lint-contexto` + cache de build
- PR template (issue #, teste de regressão, evidência) e issue template de bug

## 3. Memória e fluxo do repositório
- **Branch única:** `master` (ou `main` onde o repo usa `main`), sem `develop` nem `release`. Ativar **Automatically delete head branches** no GitHub.
- `docs/adr/` com 1 ADR por decisão importante (data, contexto, decisão, porquê).
- Memória de sessão/handoff: ai-memory (se instalado), nunca arquivo paralelo.

## 4. Testes
- Convenção de regressão: `Regressao_Issue{N}_<comportamento>`.
- TDD vermelho antes do código; revisor independente confere se o teste realmente prova o requisito.

## 5. Ciclo de trabalho
issue → worktree própria (`feature/<N>-<slug>` ou `feature/<slug>`) → plano curto → TDD → revisão em contexto limpo → PR pequeno para `master`/`main` → CI verde → merge humano → apagar worktree e branch (`fluxo-desenvolvimento`) → kaizen.

## 6. Verificação da adoção (reporte com evidência)
- [ ] `AGENTS.md` ≤ ~120 linhas e sem `@import`; `CLAUDE.md` = `@AGENTS.md`
- [ ] Branch padrão é `master` ou `main` (sem `develop`) e **Automatically delete head branches** ligado no GitHub
- [ ] `gitleaks` roda e hook bloqueia leitura/escrita de `.env`/chaves, `--no-verify`, `push --force`, push direto na branch padrão e `gh pr merge`
- [ ] Build + testes verdes pelo comando documentado
- [ ] CI roda e está verde; ADRs das decisões principais existem
Relatar o que não coube e por quê. Não declarar "adotado" sem estes checks.
