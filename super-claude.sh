#!/usr/bin/env bash
# super-claude: Claude Code em modo bypass, com painel cockpit à direita e uma worktree própria por sessão.
# Advisor: fable high, com opus 5.5 high de reserva.
# Uso: super-claude [args do claude]     --here  = não criar worktree desta vez
DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd)"
command -v claude >/dev/null || { echo "claude não encontrado no PATH" >&2; exit 1; }
export CLAUDE_CODE_NO_FLICKER="${CLAUDE_CODE_NO_FLICKER:-1}"   # tela cheia: o painel encaixa na direita
export COCKPIT_DIR="$DIR"

# ── contas: cada conta tem a sua pasta de login (CLAUDE_CONFIG_DIR). "a" = a padrão (~/.claude), "b" = ~/.claude-b
SC_HOME="${SUPER_CLAUDE_HOME:-$HOME/.super-claude}"; mkdir -p "$SC_HOME"
acct="$(cat "$SC_HOME/account" 2>/dev/null)"; [ -n "$acct" ] || acct=a
use_wt=1; args=()
while [ $# -gt 0 ]; do
  case "$1" in
    --here) use_wt=0 ;;
    --conta) shift; acct="${1:-a}" ;;
    --trocar) [ "$acct" = a ] && acct=b || acct=a ;;
    --contas) echo "conta ativa: $acct  (a = ~/.claude · b = ~/.claude-b)"; exit 0 ;;
    -w|--worktree|--worktree=*|-r|--resume|-c|--continue) use_wt=0; args+=("$1") ;;
    *) args+=("$1") ;;
  esac
  shift
done
echo "$acct" > "$SC_HOME/account"
if [ "$acct" != a ]; then
  export CLAUDE_CONFIG_DIR="$HOME/.claude-$acct"
  [ -d "$CLAUDE_CONFIG_DIR" ] || echo "super-claude: primeira vez na conta $acct: faça /login dentro do Claude."
fi
export SUPER_CLAUDE_ACCOUNT="$acct"
echo "super-claude: conta $acct"
[ -n "$SUPER_CLAUDE_NO_WORKTREE" ] && use_wt=0
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || use_wt=0

wt_args=(); name=""
if [ "$use_wt" = 1 ]; then
  bash "$DIR/wt-clean.sh" --quiet                       # varre sobras já mergeadas
  name="sc-$(date +%Y%m%d-%H%M%S)"
  # registra que esta sessão está viva (pid) para a varredura de outras sessões não apagar a worktree
  live="$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null)/super-claude-live"
  mkdir -p "$live" && echo $$ > "$live/$name.pid"
  wt_args=(--worktree "$name")
  echo "super-claude: worktree $name (apagada sozinha depois de mergeada)"
fi

# Ctrl+C vai para o launcher e para o claude juntos: o trap faz o launcher sobreviver e limpar depois
trap : INT TERM HUP
# ${arr[@]+...}: compatível com o bash 3.2 do macOS quando o array está vazio
claude --plugin-dir "$DIR" --dangerously-skip-permissions ${wt_args[@]+"${wt_args[@]}"} ${args[@]+"${args[@]}"}
rc=$?

trap - INT TERM HUP
if [ "$use_wt" = 1 ]; then
  [ -n "$live" ] && rm -f "$live/$name.pid"
  root="$(git rev-parse --show-toplevel 2>/dev/null)"
  [ -d "$root/.claude/worktrees/$name" ] && bash "$DIR/wt-clean.sh" --only "$root/.claude/worktrees/$name"
  echo "Para limpar depois do merge: bash \"$DIR/wt-clean.sh\""
fi
exit $rc
