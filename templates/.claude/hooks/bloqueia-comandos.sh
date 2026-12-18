#!/usr/bin/env bash
# PreToolUse (Bash): limites duros por papel. Saída 2 = bloqueia e avisa o agente.
# Casa o programa só em posição de comando (início, após ; & | ( $( ou `bash -c '`), então pega
# `bash -c 'ssh x'` e `git -C . push -f`, mas não a palavra "ssh" dentro de uma mensagem de commit.
# Papéis infra/deploy (claude --agent infra|deploy) podem acesso remoto; regras de segurança valem para todos.
set -f
in=$(cat)
cmd=$(jq -r '.tool_input.command // empty' <<<"$in")
papel=$(jq -r '.agent_type // empty' <<<"$in")
cwd=$(jq -r '.cwd // empty' <<<"$in")
bloqueia() { echo "Bloqueado ($1). Peça ao usuário ou siga o fluxo em feature/ + PR." >&2; exit 2; }

Q=$'\''
P="(^|[;&|(\`]|\\\$\\(|(ba|z|da)?sh[[:space:]]+-c[[:space:]]+[${Q}\"])[[:space:]]*(sudo[[:space:]]+)?"
GIT='git([[:space:]]+-[^[:space:]]+([[:space:]]+[^-[:space:]][^[:space:]]*)?)*[[:space:]]+'

# Texto de commit não é comando: tira o corpo de `$(cat <<EOF ... EOF)` e depois -m "..." / -m '...'
# (mesmo com várias linhas, sem tocar em -nm). `bash <<EOF` e `cat <<EOF | bash` continuam analisados.
sem_heredoc=$(awk '
  fim != "" { if ($0 ~ "^[[:space:]]*" fim "[[:space:]]*$") fim = ""; next }
  { print }
  match($0, /\$\([[:space:]]*cat[[:space:]]+<<-?[[:space:]]*["'"$Q"']?[A-Za-z_][A-Za-z0-9_]*/) {
    d = substr($0, RSTART, RLENGTH); sub(/^.*<<-?[[:space:]]*["'"$Q"']?/, "", d); fim = d
  }' <<<"$cmd")
cmd_sem_msg=$(sed -zE "s/[[:space:]]+(-[a-mo-zA-Z]*m|--message)(=|[[:space:]]+)(\"[^\"]*\"|'[^']*')//g" <<<"$sem_heredoc" | tr -d '\0')
tem() { grep -Eq "$P$1" <<<"$cmd_sem_msg"; }

branch_atual() { [ -n "$1" ] && git -C "$1" symbolic-ref --short -q HEAD 2>/dev/null; }

# Analisa um `git ... push ...`: branch padrão nunca (push, --delete, :ref, +ref, refs/heads/, HEAD nela),
# --force/-f/+ref nunca, --force-with-lease só se todo destino for feature/. Sem refspec, vale a branch do cwd.
confere_push() {
  local trecho=$1 dir=$cwd forca=0 lease=0 pula=0 w r destino re='-C[[:space:]]+([^[:space:]]+)[[:space:]].*push'
  local -a pos=() destinos=()
  [[ ${trecho%%push*}push =~ $re ]] && dir=$(cd "${cwd:-.}" 2>/dev/null && cd "${BASH_REMATCH[1]//[\"\']/}" 2>/dev/null && pwd)
  # shellcheck disable=SC2086 # separar em palavras é o objetivo (set -f evita glob)
  for w in ${trecho#*push}; do
    w=${w//[\"\'\`]/}
    [ "$pula" = 1 ] && { pula=0; continue; }
    case "$w" in
      --force-with-lease*|--force-if-includes) lease=1 ;;
      --force|-f) forca=1 ;;
      --mirror) bloqueia "git push --mirror" ;;
      -o|--push-option|--repo|--receive-pack|--exec) pula=1 ;;
      --*|'') ;;
      -*f*) forca=1 ;;
      -*) ;;
      *) pos+=("$w") ;;
    esac
  done
  for r in "${pos[@]:1}"; do
    [[ $r == +* ]] && forca=1 && r=${r#+}
    destino=${r##*:}
    [ "$destino" = HEAD ] && destino=$(branch_atual "$dir")
    destinos+=("${destino#refs/heads/}")
  done
  [ ${#pos[@]} -le 1 ] && destinos+=("$(branch_atual "$dir")")
  for destino in "${destinos[@]}"; do
    case "$destino" in master|main) bloqueia "push direto na branch padrão (use feature/ + PR)" ;; esac
  done
  [ "$forca" = 1 ] && bloqueia "git push --force (só --force-with-lease, e só em feature/)"
  if [ "$lease" = 1 ]; then
    for destino in "${destinos[@]}"; do
      [[ $destino == feature/?* ]] || bloqueia "--force-with-lease fora de feature/"
    done
  fi
  return 0
}

# Sempre bloqueado, para qualquer papel
while IFS= read -r trecho; do
  [ -n "$trecho" ] && confere_push "$trecho"
done < <(grep -oE "$P${GIT}push([[:space:]]+[^;&|)]*)?" <<<"$cmd_sem_msg")
tem "${GIT}(commit|push|merge|rebase)([[:space:]]+.*)?[[:space:]]--no-verify([[:space:]]|$)" && bloqueia "--no-verify"
tem "${GIT}commit([[:space:]]+-[^[:space:]m]+)*[[:space:]]+-[a-zA-Z]*n[a-zA-Z]*([[:space:]]|$)" && bloqueia "git commit -n (--no-verify)"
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
