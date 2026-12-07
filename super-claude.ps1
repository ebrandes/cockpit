# super-claude: Claude Code em modo bypass, com o painel cockpit (modelo, contexto, advisor...) à direita.
# Advisor: fable high, com opus 5.5 high de reserva. Uso: super-claude [args do claude]
$cockpit = $PSScriptRoot
if (-not (Get-Command claude -ErrorAction SilentlyContinue)) { Write-Error 'claude não encontrado no PATH'; return }
if (-not $env:CLAUDE_CODE_NO_FLICKER) { $env:CLAUDE_CODE_NO_FLICKER = '1' }   # tela cheia: o painel encaixa na direita
& claude --plugin-dir $cockpit --dangerously-skip-permissions @args
