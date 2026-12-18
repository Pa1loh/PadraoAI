---
name: fluxo-desenvolvimento
description: Siga o fluxo rápido em master/main com branch feature/, worktree isolada, limpeza pós-merge e acesso por infra-ssh. Use ao iniciar, retomar ou encerrar trabalho em branch, worktree ou PR.
---

# Fluxo de desenvolvimento

## Branch única e branches curtas `feature/`

- Cada repo tem **uma** branch fixa: `master`, ou `main` onde o repo usa `main`. Não existe `develop`, `release` nem ambiente QA. Confirme no GitHub antes de assumir: `gh api repos/<dono>/<repo> --jq .default_branch`.
- Toda mudança (feature, bug ou chore) nasce em `feature/<N>-<slug>` (quando houver issue) ou `feature/<slug>` (sem issue), criada a partir da branch padrão remota, com PR para ela.
- Nunca faça push direto na branch padrão, nunca use `--no-verify` e nunca `git push --force` (nem `-f` ou `+ref`). Depois de rebase da própria `feature/`, atualize o PR com `git push --force-with-lease origin feature/<N>-<slug>`: é o único force liberado. Merge de PR é sempre humano.

## Sempre em `git worktree` própria

Agente trabalha em uma `git worktree` dedicada, nunca no clone principal:

```sh
git fetch origin
git worktree add ../<repo>-<N>-<slug> -b feature/<N>-<slug> origin/<padrao>   # sem issue: feature/<slug>
```

- Worktree isola arquivos, **não** banco local, containers ou portas; tampouco copia `.env` ignorado (use `.worktreeinclude` ou script de bootstrap).
- Terminou o PR? A branch e a worktree ficam abertas até o merge.
- Com duas máquinas de dev (ex.: Asus e Lenovo), cheque `git worktree list`, `git branch -vv` e `git fetch --prune origin` antes de começar e antes de limpar. Se não alcançar os clones da outra máquina, peça a saída ao dono.

## Depois do merge: apague a branch e a worktree

1. Confirme o merge (precisa retornar data, não `null`): `gh api repos/<dono>/<repo>/pulls/<N> --jq .merged_at`
2. Confirme que a worktree está limpa: `git -C <worktree> status --short` vazio.
3. Remova:

```sh
git worktree remove <worktree>
git worktree prune
git branch -D feature/<N>-<slug>
git push origin --delete feature/<N>-<slug>   # só se o GitHub não apagou
```

`-D` é necessário para merge por squash; só use após o passo 1. Se o PR fechou sem merge, há mudança solta ou falta PR, pare e pergunte. Recomende ligar **Automatically delete head branches** nas configurações do repo (sem alterar sem permissão).

## Máquinas e infraestrutura por SSH

Para checar ou operar hosts (Orange Pi, homelab, Lenovo), use a skill `infra-ssh` com o alias dedicado do OpenSSH, começando em modo somente leitura. Peça confirmação explícita antes de alterar estado e nunca leia ou exiba chaves privadas. Código de feature se resolve na worktree, sem SSH.
