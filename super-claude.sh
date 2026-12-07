#!/usr/bin/env bash
# super-claude: Claude Code em modo bypass, com painel cockpit à direita e uma worktree própria por sessão.
# Advisor: fable high, com opus 5.5 high de reserva.
# Uso: super-claude [args do claude]     --here  = não criar worktree desta vez
DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd)"
command -v claude >/dev/null || { echo "claude não encontrado no PATH" >&2; exit 1; }
export CLAUDE_CODE_NO_FLICKER="${CLAUDE_CODE_NO_FLICKER:-1}"   # tela cheia: o painel encaixa na direita

use_wt=1; args=()
for a in "$@"; do
  case "$a" in
    --here) use_wt=0 ;;
    -w|--worktree|--worktree=*|-r|--resume|-c|--continue) use_wt=0; args+=("$a") ;;
    *) args+=("$a") ;;
  esac
done
[ -n "$SUPER_CLAUDE_NO_WORKTREE" ] && use_wt=0
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || use_wt=0

wt_args=(); name=""
if [ "$use_wt" = 1 ]; then
  bash "$DIR/wt-clean.sh" --quiet                       # varre sobras já mergeadas
  name="sc-$(date +%Y%m%d-%H%M%S)"
  wt_args=(--worktree "$name")
  echo "super-claude: worktree $name (apagada sozinha depois de mergeada)"
fi

# ${arr[@]+...}: compatível com o bash 3.2 do macOS quando o array está vazio
claude --plugin-dir "$DIR" --dangerously-skip-permissions ${wt_args[@]+"${wt_args[@]}"} ${args[@]+"${args[@]}"}
rc=$?

if [ "$use_wt" = 1 ]; then
  root="$(git rev-parse --show-toplevel 2>/dev/null)"
  [ -d "$root/.claude/worktrees/$name" ] && bash "$DIR/wt-clean.sh" --only "$root/.claude/worktrees/$name"
  echo "Para limpar depois do merge: bash \"$DIR/wt-clean.sh\""
fi
exit $rc
