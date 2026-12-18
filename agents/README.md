# Time de agentes

Fonte única dos papéis. `npx github:Pa1loh/PadraoAI agents` (ou `node bin/agents-sync.mjs [projeto]`) gera o mesmo time para os CLIs compatíveis (Claude Code, Codex, Antigravity, dsh); `init` já faz isso sem sobrescrever.

## Desenho (e por quê)
- **A aba/worktree da issue é uma sessão normal**: ela orquestra e programa. Para issue avulsa não há agent `dev`. A doc do Claude Code manda usar a conversa principal quando as fases (plano, código, teste) compartilham contexto, e subagents para isolamento, restrição de ferramentas e resultado em resumo.
- **`/proximas`: lote em paralelo.** Pergunte "quais issues são as próximas e o que dá pra fazer em paralelo?": a sessão lista as abertas, ordena e monta o lote (escopos de **Onde mexer** disjuntos, nada de arquivo compartilhado, sem dependência, teto de 3) e **para**. No "começa", dispara um agent `dev` por issue, cada um com `isolation: worktree` (worktree própria a partir da branch padrão `master`/`main`, branch `feature/<N>-<slug>`), roda o `revisor` sobre cada diff, devolve achados ao dev (até 2 rodadas), faz push e abre o PR. Branch e worktree ficam até o merge humano; após o merge (`merged_at`), apagam-se ambas (`fluxo-desenvolvimento`). O `dev` é o único papel que edita; não delega nem dá push. Só no Claude Code: no dsh/agy/Codex o lote roda em série com `/issue` em worktree.
- **Subagents**: `analista` e `revisor` (leitura, contexto limpo).
- **`infra` e `deploy`**: sessões separadas, abertas por você com `claude --agent infra|deploy`, porque ali a restrição de ferramentas e a aprovação humana fazem diferença.
- **`/issue-criar`**: escreve a issue para agente (problema, exemplo, critério de pronto, onde mexer, fora de escopo) com o analista e só abre após o seu "sim". O `/issue` recusa implementar issue sem critério de pronto verificável.
- **Portões por hook, valem em qualquer engine**: `bloqueia-segredos.sh` (leitura e escrita em `.env*`, chaves privadas/SSH), `bloqueia-comandos.sh` (`ssh` fora de `infra`/`deploy`, `--no-verify`, `push --force` (só `--force-with-lease` em `feature/` passa), push direto em `master`/`main`, `gh pr merge` para **todos** os papéis, `rm -rf` na raiz/home) e `valida-issue.sh` (barra `gh issue create` sem as 4 seções ou >400 palavras). Verificado em `claude -p` e `dsh headless`. **Nunca lance worker com `claude --bare`**: esse modo pula todos os hooks. Codex e agy dependem de sandbox/CI (`docs/benchmark-2026-10-27.md`).
- **Contexto por papel**: papel ≤25 linhas e ≤2 skills, sem `skills:` no frontmatter gerado (a lista vai como dica em texto, carga sob demanda). O revisor não carrega `security-audit` (343 linhas); ela é invocada só em auditoria dedicada. `node bin/lint-contexto.mjs` confere e roda no CI.
- **Engine por papel**: `docs/engines.yml` (perfil economico/base/qualidade, tiers, fallback e `indisponivel`) é lido pelo `/issue`, que **recomenda** e por padrão trabalha solo. `npx github:Pa1loh/PadraoAI engines plano` mostra a engine efetiva por papel (respeitando `indisponivel` e `fallback`; revisor `outra_familia` nunca cai na engine do dev) e `engines [--abrir]` abre a página local para editar (só 127.0.0.1, token por execução; lê o catálogo de modelos do Orca se existir). Acesso rápido no Omarchy: em `~/.config/hypr/bindings.conf` (ou `bindings.lua`, o que estiver ativo) uma linha como `bindd = SUPER ALT, E, Engines PadraoAI, exec, node /caminho/PadraoAI/bin/padraoai.mjs engines --abrir`. O plugin do Orca só aceita comandos e atalhos para ações internas (pluginApi 1), sem painel próprio; por isso o front é a página local. `docs/agent-log.md` registra engine, custo, CI de primeira e achados por issue, para decidir com dado.
- **`/issue <nº ou descrição>`**: o fluxo da issue como comando explícito (branch, analista, plano, TDD, revisor, PR). Delegação espontânea é pouco confiável; o comando não depende dela. No dsh headless não há slash command, então o `agents-sync` gera a cópia `.agents/skills/issue` sem `disable-model-invocation`; no Claude o `/issue` segue explícito.
- **Limites duros por hook**, não por prompt: `.claude/hooks/bloqueia-comandos.sh` barra `ssh`/`kubectl`/docker remoto (fora de `infra`/`deploy`), `--no-verify`, force push, push direto em `master`/`main` e `gh pr merge` (inclusive para `deploy`). `bloqueia-segredos.sh` barra `Read|Edit|Write` em `.env*` e chaves privadas.

## Por CLI
| CLI | Onde lê | Impõe `tools`? | Verificado |
|---|---|---|---|
| Claude Code | `.claude/agents/`, `.claude/skills/` | Sim | `/issue` rodado de ponta a ponta; hooks barram `ssh`, `.env`, `--no-verify`, push em `master`/`main` e `gh pr merge` |
| OpenAI Codex | `AGENTS.md`, `.agents/skills/` | Sandbox (`workspace-write`) + `approval_policy` | Padrão aberto AAIF / `agentskills.io` (hooks Claude não se aplicam) |
| Antigravity (`agy`) | `AGENTS.md`, `.agents/agents/`, `.agents/skills/` | Não, herda do pai | lista os papéis; `/issue` não testado |
| dsh (headless/tui) | `AGENTS.md`, `.agents/skills/` | Não (hook sim, via `dsh-setup`) | hooks barram ssh/.env/force push; AGENTS.md lido; `/issue` ponta a ponta no headless |

Só o Claude barra por ferramenta; Claude e dsh (com `dsh-setup`) barram por hook. No agy o alias `--dangerously-skip-permissions` e o `GEMINI.md` global em modo YOLO anulam a aprovação humana: use `infra`/`deploy` só no Claude.

### dsh (DeepSeek) — verificado em 2026-10-22 (dsh 0.2.1-rc.2)
- Lê o `AGENTS.md` do projeto (fallback `CLAUDE.md`) e descobre skills em `.agents/skills/` e `.dsh/skills/`; `~/.agents/skills` e `~/.dsh/skills` são os roots do usuário. **Não lê** `.claude/skills/` nem `.claude/agents/`: a cópia de `/issue` em `.claude/` é só do Claude.
- Não existe agent nomeado como no Claude: `.agents/agents/*.md` não é lido. Os papéis viram skills `papel-<n>`; para delegar, use a ferramenta `subagent` com o conteúdo do `SKILL.md` do papel no `prompt` (contexto limpo). Agent preset do dsh é YAML, não Markdown.
- `dsh headless` manda a tarefa crua ao modelo: não há slash command nem substituição de `$ARGUMENTS`. Por isso a cópia `.agents/skills/issue` é invocável pelo modelo (o Claude mantém `disable-model-invocation`) e manda usar o argumento da própria mensagem.
- Sem aprovação interativa no headless: a skill manda parar antes de editar se o prompt não concedeu o "sim".
- **Hooks de segurança valem no dsh depois de `node bin/dsh-setup.mjs`** (uma vez por máquina). O dsh não lê `.claude/settings.json`; o script instala nos perfis `dsh-tui` e `headless` o plugin `@deepseek-ai/dsh-hooks-claude-code` **mais** o `@deepseek-ai/dsh-hook-protocol` (sem ele o plugin falha ao carregar e nada é bloqueado) e liga `dsh/hooks.json`. Usa a versão igual à do `dsh --version`: a tag `latest` do npm está defasada e o dsh recusa. Verificado: `ssh` → "Bloqueado (acesso a host/cluster)", escrita de `.env` → "Bloqueado: ... é arquivo de segredo", `git push --force` → "Bloqueado (git push --force)", `npm test` segue liberado.
- Limites do bridge: a configuração é de processo (um arquivo para todos os projetos) e o `PreToolUse` não traz `agent_type`, então no dsh o hook é **sempre estrito**: `infra`/`deploy` seguem só no Claude. Analista/revisor ficam read-only por instrução (sem `tools`).
- Pré-requisito: `DEEPSEEK_API_KEY` no ambiente que lança o dsh (ou no cofre do dsh). Dentro do Orca o shell da ferramenta `bash` do dsh pode não herdá-la, e o git falha por `GIT_CONFIG_COUNT` sem `GIT_CONFIG_KEY_*` (do Orca): rode o dsh num terminal normal ou use `env -u GIT_CONFIG_COUNT -u GIT_CONFIG_VALUE_0 -u GIT_CONFIG_VALUE_1 git ...`. Confirme com uma chamada trivial (`dsh headless "Responda apenas: OK"`) antes de testar o fluxo.
- Evidência do teste: projeto temporário com `padraoai init`; `dsh headless --json` registrou `skill issue`, criação da branch, `subagent` analista com `web_fetch`/`web_search` no ViaCEP, `npm test` vermelho antes do código e verde depois, `subagent` revisor ("sem achados") e commit `feat: ... (#1)`.

## Quem acessa o quê
| Papel | Edita | Bash | Web | MCP | Aprovação humana |
|---|---|---|---|---|---|
| sessão da issue (orquestra + código) | sim | sim, menos host/merge/force push (hook) | não pede | ai-memory, sonarqube | merge e deploy são seus |
| dev (lote do `/proximas`) | sim, só na própria worktree | sim, menos host/merge/force push (hook); sem push | não | não | o "começa" do lote |
| analista | não | não | sim | ai-memory | não |
| revisor | não | só git diff/testes | não | sonarqube (leitura) | não |
| infra | não | sim (leitura) | não | ai-memory | **qualquer ação que muda estado** |
| deploy | não | sim (`gh`, script de deploy) | não | ai-memory | **antes de publicar** (nunca `gh pr merge`) |

Hotfix não é agent: é a sessão da issue com branch de `master`, teste de regressão e PR separado. No Orca, para coordenar sessões reais use a skill `orchestration` dele.

## Convivência
- Uma frente escreve; as demais leem. Revisor em contexto limpo e só sobre correção/requisito.
- Subagents não criam subagents. Resultado longo vai para arquivo; devolve resumo + caminho.
- Skills/MCP/plugins de projeto ligam por projeto (`CATALOGO-SOB-DEMANDA.md`).
- Hosts, comandos permitidos e script de deploy ficam no `AGENTS.md` do projeto. O homelab do mantenedor está em `extras/infra-pessoal/INFRA.md`: o PadraoAI é open source, e esse arquivo é pessoal, fora do padrão que se adota.
- Projeto que já tem `.claude/settings.json`: o `init` não sobrescreve. Some à mão o hook `bloqueia-comandos.sh` (matcher `Bash`).
