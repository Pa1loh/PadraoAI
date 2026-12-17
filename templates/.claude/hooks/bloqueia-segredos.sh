#!/usr/bin/env bash
# PreToolUse (Read|Edit|Write): bloqueia leitura e escrita em arquivos de segredo e chaves privadas.
# Saída 2 = bloqueia e avisa o agente.
f=$(jq -r '.tool_input.file_path // .tool_input.path // empty')
[ -z "$f" ] && exit 0
base=$(basename "$f")
case "$base" in
  *.example|*.sample|*.exemplo|*.template|*.modelo) exit 0 ;;
esac
case "$base" in
  .env|.env.*|*.env|*.env.*|*.pem|*.key|*.p12|*.pfx|*.session|id_rsa|id_rsa.*|id_ed25519|id_ed25519.*|id_ecdsa|id_ecdsa.*)
    echo "Bloqueado: $f é arquivo de segredo/chave privada. Nunca leia nem edite; use variável de ambiente/cofre." >&2
    exit 2
    ;;
esac
exit 0
