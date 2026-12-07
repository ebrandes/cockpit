#!/usr/bin/env bash
# super-claude: Claude Code em modo bypass, com o painel cockpit (modelo, contexto, advisor...) à direita.
# Advisor: fable high, com opus 5.5 high de reserva. Uso: super-claude [args do claude]
DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd)"
command -v claude >/dev/null || { echo "claude não encontrado no PATH" >&2; exit 1; }
export CLAUDE_CODE_NO_FLICKER="${CLAUDE_CODE_NO_FLICKER:-1}"   # tela cheia: o painel encaixa na direita
exec claude --plugin-dir "$DIR" --dangerously-skip-permissions "$@"
