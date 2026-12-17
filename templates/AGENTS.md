# <Projeto> — Instruções para agentes

> Fonte única (Claude Code, Codex, Antigravity, dsh). `CLAUDE.md` aponta para cá (`@AGENTS.md`). Máx. ~120 linhas: só o que o agente erraria sem saber.
> Padrão: https://github.com/Pa1loh/PadraoAI (leia `inegociaveis.md`).

## Comandos
- Build: `<comando>`
- Testes: `<comando>` (rode antes de todo commit)
- Rodar local: `<comando>`

## Invariantes (o que nunca pode quebrar)
- <ex.: credencial de terceiro nunca no .env; migration só aditiva>
- Nunca leia ou edite `.env*`, `*.pem`, `*.key`, `*.session` ou chaves privadas (hook `bloqueia-segredos.sh`).

## Armadilhas conhecidas
- <ex.: teste X é instável por Y; não rodar Z em produção>
- Worktree isola arquivos, **não** banco local, containers nem portas; arquivos `.env` ignorados não são copiados sozinhos.

## Fluxo rápido (só `master`/`main` + worktree)
- Branch única: `master` (ou `main`); não existe `develop` nem `release`.
- Toda mudança (feature ou bug) nasce em `feature/<N>-<nome>` (com issue) ou `feature/<nome>` (sem issue), com PR pequeno para a branch padrão.
- Agente **sempre** trabalha em `git worktree` própria (nunca no clone principal), mantém branch e worktree até o merge e apaga ambas após confirmar `merged_at` (skill `fluxo-desenvolvimento`).
- Nunca faça push direto em `master`/`main`, nunca `--no-verify`, nunca `git push --force`; merge é sempre humano.
- TDD: teste vermelho antes do código (bug: `Regressao_Issue{N}_...`), revisão em contexto limpo, CI verde.
- Decisões duráveis: `docs/adr/`. Domínio extenso: `.claude/rules/*.md` com `paths:`.

## Time de agentes (`npx github:Pa1loh/PadraoAI agents`)
Para criar a issue, rode `/issue-criar` (critério de pronto e onde mexer, ≤400 palavras). `docs/engines.yml` guarda a engine por papel e `docs/agent-log.md` o registro por issue.
Na aba/worktree da issue rode `/issue <nº>` (ou `/proximas` para lote em paralelo): analista, TDD, revisor e PR.
`infra` e `deploy` só em sessão própria (`claude --agent infra|deploy`), com aprovação humana para mudar estado.
- Máquinas e SSH: use a skill `infra-ssh` (aliases dedicados do OpenSSH, leitura por padrão). Hosts permitidos: `<a definir>`.
- Não copie `extras/infra-pessoal/` do PadraoAI. Script de deploy e healthcheck: `<comando>`.
- Não use `@import` neste arquivo: Antigravity e dsh leem o texto literal.
