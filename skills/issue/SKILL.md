---
name: issue
description: Executa uma issue de ponta a ponta (worktree, analista, plano, TDD, revisor, PR). Use quando o usuário pedir /issue, "faça a issue N" ou descrever uma tarefa com esse fluxo.
disable-model-invocation: true
---
Execute a issue indicada pelo usuário (`$ARGUMENTS`, ou no `dsh` o número/descrição da própria mensagem). Padrão é **solo** (ou lote via `/proximas`). Se existir `docs/engines.yml`, leia-o e mostre a engine recomendada por papel (só troque com aprovação).

1. Leia a issue com `gh issue view` (se houver remote). Portão: exige critério de pronto verificável e onde mexer; se faltar, liste e peça complemento (ou `/issue-criar`).
2. Trabalhe **sempre em `git worktree` própria** criada da branch padrão remota (`master`/`main`, nunca `develop`), na branch `feature/<N>-<slug>` (ou `feature/<slug>` sem issue), conforme a skill `fluxo-desenvolvimento`. Nunca edite o clone principal nem use `--no-verify` ou `push --force` (depois de rebase, só `--force-with-lease` na própria `feature/`).
3. Se envolve API, serviço, doc externa ou área desconhecida do código, delegue ao **analista** (read-only, web) para trazer fatos com `arquivo:linha` ou fonte oficial:
   - Claude Code: subagente `analista` (`.claude/agents/analista.md`).
   - dsh / agy / Codex: subagente com `.agents/skills/papel-analista/SKILL.md` (ou assuma o papel sem editar).
4. Havendo dúvida real, faça perguntas numeradas antes de seguir. Mostre plano curto (passos, arquivos, testes, riscos, fora de escopo) e espere o "sim" (em execução headless só continue se o prompt já aprovou).
5. Implemente com TDD: teste vermelho primeiro (bug: `Regressao_Issue{N}_...`), depois o código mínimo. Rode build e testes do `AGENTS.md` e cole a saída.
6. Delegue revisão ao **revisor** em contexto limpo (só diff e issue):
   - Claude Code: subagente `revisor`; dsh / agy / Codex: subagente com `.agents/skills/papel-revisor/SKILL.md` + diff + issue.
   Corrija apenas achados de correção ou requisito; ignore estilo.
7. Push da branch e `gh pr create` para a branch padrão linkando a issue (`Closes #N`). Pare aí: **merge e deploy são humanos**. Mantenha branch e worktree até o merge; após o merge confirmado (`merged_at`), apague ambas (`fluxo-desenvolvimento`).
8. Registre uma linha em `docs/agent-log.md` (se existir): data, issue, engine/modelo, tokens/custo, CI verde de primeira e achados do revisor.
9. Não faça `ssh`, `docker` remoto nem deploy na sessão da issue; se exigir infra, use a skill `infra-ssh` com aprovação ou reporte o que falta.
