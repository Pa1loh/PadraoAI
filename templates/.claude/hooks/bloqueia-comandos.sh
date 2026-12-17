#!/usr/bin/env bash
# PreToolUse (Bash): limites duros por papel. Saída 2 = bloqueia e avisa o agente.
# Casa o programa só em posição de comando (início, após ; & | ( $( ou `bash -c '`), então pega
# `bash -c 'ssh x'` e `git -C . push -f`, mas não a palavra "ssh" dentro de uma mensagem de commit.
# Papéis infra/deploy (claude --agent infra|deploy) podem acesso remoto; regras de segurança valem para todos.
in=$(cat)
cmd=$(jq -r '.tool_input.command // empty' <<<"$in")
papel=$(jq -r '.agent_type // empty' <<<"$in")
bloqueia() { echo "Bloqueado ($1). Peça ao usuário ou siga o fluxo em feature/ + PR." >&2; exit 2; }

Q=$'\''
P="(^|[;&|(\`]|\\\$\\(|(ba|z|da)?sh[[:space:]]+-c[[:space:]]+[${Q}\"])[[:space:]]*(sudo[[:space:]]+)?"
# Remove -m "..." / -m '...' (sem tocar em -nm) para evitar falso positivo em mensagens de commit.
cmd_sem_msg=$(sed -E "s/[[:space:]]+(-[a-mo-zA-Z]*m|--message)(=|[[:space:]]+)(\"[^\"]*\"|'[^']*')//g" <<<"$cmd")
tem() { grep -Eq "$P$1" <<<"$cmd_sem_msg"; }

# Sempre bloqueado, para qualquer papel
tem 'git([[:space:]]+-[^[:space:]]+([[:space:]]+[^-[:space:]][^[:space:]]*)?)*[[:space:]]+push[[:space:]]+(.*[[:space:]])?(--force[^[:space:]]*|-f)([[:space:]]|$)' && bloqueia "git push --force"
tem 'git([[:space:]]+-[^[:space:]]+([[:space:]]+[^-[:space:]][^[:space:]]*)?)*[[:space:]]+(commit|push|merge|rebase)([[:space:]]+.*)?[[:space:]]--no-verify([[:space:]]|$)' && bloqueia "--no-verify"
tem 'git([[:space:]]+-[^[:space:]]+([[:space:]]+[^-[:space:]][^[:space:]]*)?)*[[:space:]]+commit([[:space:]]+-[^[:space:]m]+)*[[:space:]]+-[a-zA-Z]*n[a-zA-Z]*([[:space:]]|$)' && bloqueia "git commit -n (--no-verify)"
tem 'git([[:space:]]+-[^[:space:]]+([[:space:]]+[^-[:space:]][^[:space:]]*)?)*[[:space:]]+push([[:space:]]+-[^[:space:]]+|[[:space:]]+[^[:space:]-]+)*[[:space:]]+(master|main|HEAD:master|HEAD:main|[^[:space:]]+:master|[^[:space:]]+:main)([[:space:]]|$)' && ! grep -Eq '(--delete|[[:space:]]-d([[:space:]]|$))' <<<"$cmd_sem_msg" && bloqueia "push direto na branch padrão (use feature/ + PR)"
tem 'gh[[:space:]]+pr[[:space:]]+merge' && bloqueia "merge de PR é decisão humana"
# \$HOME aqui é texto literal da regex (pega quem digitou "$HOME"), não expansão: aspas simples de propósito.
# shellcheck disable=SC2016
tem 'rm[[:space:]]+(-[a-zA-Z]*[rR][a-zA-Z]*[[:space:]]+)+(/|~|\$HOME)([[:space:]/]|$)' && bloqueia "rm -rf na raiz ou no home"

# Só infra e deploy acessam hosts remotos
case "$papel" in infra|deploy) ;; *)
  tem '(ssh|scp|sftp|kubectl)[[:space:]]' && bloqueia "acesso a host/cluster"
  tem 'docker[[:space:]]+(-H|--host|--context)' && bloqueia "docker em host remoto"
esac
exit 0
