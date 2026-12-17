# Pesquisa de Boas Práticas com Agentes de IA (2026-12) e Comparação com o PadraoAI

Levantamento feito em 2026-12-17 com documentação oficial da Anthropic e da OpenAI, especificações abertas, repositórios populares no GitHub e discussões recentes no Hacker News e Reddit.

## 1. Consenso amplo (fontes oficiais, comunidade e pesquisa)

1. **`AGENTS.md` / `CLAUDE.md` enxuto, como mapa e não enciclopédia.**
   Arquivos inchados ou gerados por `/init` causam *context rot* e aumentam o custo em >20% sem ganho (ou reduzindo a taxa de sucesso). Manter o arquivo raiz curto (~30–120 linhas), só com comandos reais, invariantes e armadilhas não inferíveis do código; detalhes extensos vão para `.claude/rules/` (com `paths:`) ou `docs/`.
   - Anthropic — Memory & Best Practices: https://code.claude.com/docs/en/memory · https://code.claude.com/docs/en/best-practices
   - Anthropic — Effective context engineering: https://www.anthropic.com/engineering/effective-context-engineering-for-ai-agents
   - OpenAI — `AGENTS.md` (orçamento padrão 32 KiB) e Harness Engineering (~100 linhas como índice): https://developers.openai.com/codex/guides/agents-md · https://openai.com/index/harness-engineering/
   - Especificação aberta `AGENTS.md` (AAIF / Linux Foundation): https://agents.md/ · https://github.com/agentsmd/agents.md
   - Estudos empíricos: ETH Zurich (arXiv:2602.11988, https://arxiv.org/abs/2602.11988 · HN https://news.ycombinator.com/item?id=47120614), Chroma Context Rot (https://research.trychroma.com/context-rot · HN https://news.ycombinator.com/item?id=44564248), IFScale (https://arxiv.org/abs/2507.11538), HumanLayer (https://www.humanlayer.dev/blog/writing-a-good-claude-md · HN https://news.ycombinator.com/item?id=46095204).
2. **Progressive Disclosure via Agent Skills (`.agents/skills/` e `.claude/skills/`).**
   Carregar no início da sessão apenas `name` e `description` (~50–100 tokens/skill); corpo do `SKILL.md` e `references/`/`scripts/` entram só sob demanda. Formato aberto adotado por Claude Code, Codex, Antigravity, Cursor e Copilot.
   - Especificação aberta: https://agentskills.io/specification · https://github.com/agentskills/agentskills
   - Anthropic Skills: https://www.anthropic.com/engineering/equipping-agents-for-the-real-world-with-agent-skills · https://code.claude.com/docs/en/skills · https://github.com/anthropics/skills
   - OpenAI Codex Skills: https://developers.openai.com/codex/skills · https://github.com/openai/skills
   - Antigravity Skills: https://antigravity.google/docs/skills
3. **Hooks determinísticos e CI > pedir por favor em Markdown.**
   Regras críticas (segredos, comandos destrutivos, formatação/lint, bloqueio de `--force` e `--no-verify`) devem ser impostas por hooks (`PreToolUse` com `exit 2`, `PostToolUse` leve por arquivo, pre-commit e CI). Hooks `Stop` pesados precisam de guarda contra loop infinito (`stop_hook_active`).
   - Claude Code Hooks: https://code.claude.com/docs/en/hooks · https://code.claude.com/docs/en/hooks-guide
   - OpenAI Sandboxing & Approvals: https://developers.openai.com/codex/concepts/sandboxing · https://developers.openai.com/codex/agent-approvals-security
   - Comunidade: https://github.com/shanraisshan/claude-code-best-practice · https://github.com/humanlayer/12-factor-agents · https://www.reddit.com/r/ClaudeCode/comments/1k4t142/best_hooks_you_use/
4. **CLI + Skills sob demanda vencem MCPs sempre ligados.**
   MCPs sempre ativos cobram 15k–60k tokens de schemas no contexto. Preferir CLIs nativos (`gh`, `git`, `jq`) + skills sob demanda, deixando MCP apenas quando o protocolo externo é necessário e por projeto.
   - Anthropic — Code execution with MCP: https://www.anthropic.com/engineering/code-execution-with-mcp
   - Simon Willison: https://simonwillison.net/2025/Oct/16/claude-skills/ (HN https://news.ycombinator.com/item?id=45619537)
   - Armin Ronacher: https://lucumr.pocoo.org/2025/12/13/skills-vs-mcp/
   - Mario Zechner: https://mariozechner.at/posts/2025-08-15-mcp-vs-cli/
5. **Isolamento físico via `git worktree`, com atenção a recursos externos.**
   Padrão "1 tarefa = 1 branch = 1 worktree = 1 agente", suportado nativamente por Claude Code (`--worktree`, `.worktreeinclude`) e Codex App/CLI. Armadilha consensual: worktree isola arquivos, **não** banco local, containers ou portas, e nasce sem arquivos `.env` ignorados.
   - Claude Code Worktrees: https://code.claude.com/docs/en/common-workflows
   - Codex Worktrees: https://developers.openai.com/codex/app/worktrees
   - Discussões HN/Reddit: https://news.ycombinator.com/item?id=43735398 · https://news.ycombinator.com/item?id=46782315 · https://www.reddit.com/r/ExperiencedDevs/comments/1ndz8w5/what_did_you_add_before_agents_got_useful_on_your/
6. **Planejamento curto, diffs pequenos, TDD contra *reward hacking* e revisor independente.**
   Explorar → Planejar → TDD → Implementar → Revisar em contexto limpo (separando quem faz de quem verifica). O gargalo mudou para a revisão humana: PRs pequenos e verificáveis reduzem erros e fadiga. Usar `/clear` entre tarefas e `/compact` antes de saturar a janela.
   - Anthropic — Building effective agents & Harnesses: https://www.anthropic.com/engineering/building-effective-agents · https://www.anthropic.com/engineering/effective-harnesses-for-long-running-agents
   - OpenAI Codex Best Practices: https://developers.openai.com/codex/learn/best-practices
   - Comunidade: https://github.com/obra/superpowers · https://www.reddit.com/r/ExperiencedDevs/comments/1lyu3u5/what_is_the_actual_skill_in_ai_dev/

## 2. Opiniões de uma pessoa só / abordagens sem consenso

- **Ralph Wiggum loops** (`while true; do claude ...`): úteis em backlogs bem fechados, mas criticados no HN por *reward hacking* e *overcooking* (https://ghuntley.com/ralph/ · HN https://news.ycombinator.com/item?id=44552431).
- **Dark Factory / "no human review"** (StrongDM): exige simuladores/holdouts completos e custo altíssimo; ceticismo amplo para uso cotidiano (https://factory.strongdm.ai · HN https://news.ycombinator.com/item?id=46924462).
- **Enxames / frotas autônomas e Agent Teams experimentais**: `Gas Town` (HN https://news.ycombinator.com/item?id=46458936), `beads` com Dolt (https://github.com/steveyegge/beads), `CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS` (https://code.claude.com/docs/en/agent-teams) e rodar 5+ agentes paralelos — sem consenso fora de casos de *power users*; Anthropic recomenda simplificar o harness conforme modelos evoluem (https://www.anthropic.com/engineering/harness-design-long-running-apps).
- **Spec-Driven Development pesado vs brownfield leve**: `github/spec-kit` (https://github.com/github/spec-kit) e `BMAD-METHOD` (https://github.com/bmad-code-org/BMAD-METHOD) vs `OpenSpec` (https://github.com/Fission-AI/OpenSpec) — crítica de cerimônia excessiva para mudanças pequenas (Martin Fowler / Birgitta Böckeler: https://martinfowler.com/articles/exploring-gen-ai/sdd-3-tools.html).
- **Valor líquido do `AGENTS.md` humano vs `CONTRIBUTING.md`**: debate aberto no HN sobre custo × ganho (https://news.ycombinator.com/item?id=47120614).

## 3. Comparação com o PadraoAI anterior (por ordem de impacto)

### O que já seguíamos bem (alinhado ao consenso)
- `AGENTS.md` enxuto (≤120 linhas) como fonte única com `CLAUDE.md` → `@AGENTS.md`, imposto no CI por `bin/lint-contexto.mjs`.
- Skills sob demanda (≤120 linhas, `description` curta) e catálogo desligado do global (`CATALOGO-SOB-DEMANDA.md`).
- Hooks determinísticos (`PreToolUse` com `exit 2`) sincronizados entre Claude Code e `dsh` (`test/agents-sync.test.mjs`).
- Preferência por `gh`/CLI em vez de MCP e proibição de `skills:` no frontmatter de subagentes.
- Papéis separados (`analista` / `revisor` read-only em contexto limpo) e escrita single-threaded por árvore/worktree (teto 3 no `/proximas`).
- TDD vermelho antes do código com convenção de regressão.

### O que estava desatualizado
1. **Fluxo de branches e ambientes:** referências a `develop`, `release/*`, `feat/issue-*`, `fix/*`, `QA` e IPs pessoais hardcoded (`agents/infra.md`, `rules/clean-architecture.md`, `skills/issue`, `inegociaveis.md`). Novo padrão: só `master`/`main`, toda mudança em `feature/<N>-<nome>` (ou `feature/<nome>`), trabalho sempre em worktree, limpeza após merge e acesso via `infra-ssh`.
2. **Suporte a Codex e padrão aberto:** documentação e templates citavam apenas 3 CLIs (Claude, Antigravity, dsh), sem mencionar OpenAI Codex (`.agents/skills/`, `AGENTS.md` na AAIF).
3. **Limpeza de worktree no `/proximas`:** mandava remover a worktree logo ao abrir o PR; a regra atual mantém branch e worktree até o merge confirmado (`merged_at`) e então apaga ambas.

### O que faltava (ordenado por impacto)
1. **Bloqueio determinístico nos hooks para as regras novas:** `bloqueia-comandos.sh` ainda permitia `--no-verify`, push direto na branch padrão (`master`/`main`) e `gh pr merge` para o papel `deploy`; `bloqueia-segredos.sh` bloqueava `Edit|Write`, mas não `Read` (inclusive chaves SSH como `id_ed25519` / `id_rsa`).
2. **Skill canônica `fluxo-desenvolvimento` no núcleo distribuído:** faltava consolidar o ciclo completo (branch `feature/*`, worktree obrigatória, checagem em duas máquinas, limpeza pós-merge e uso da `infra-ssh`, como no PR #328 do DEVVault).
3. **Avisos de armadilhas reais em worktrees e hooks:** documentar que worktree não isola banco/portas e nasce sem `.env` (`.worktreeinclude`), prevenção de *reward hacking* em TDD, e guarda contra loop infinito em hooks `Stop` / custo de hooks `PostToolUse` lentos.
