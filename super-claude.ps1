# super-claude: Claude Code em modo bypass, com painel cockpit à direita e uma worktree própria por sessão.
# Advisor: fable high, com opus 5.5 high de reserva.
# Uso: super-claude [args do claude]     --here  = não criar worktree desta vez
$cockpit = $PSScriptRoot
if (-not (Get-Command claude -ErrorAction SilentlyContinue)) { Write-Error 'claude não encontrado no PATH'; return }
if (-not $env:CLAUDE_CODE_NO_FLICKER) { $env:CLAUDE_CODE_NO_FLICKER = '1' }   # tela cheia: o painel encaixa na direita

$useWt = $true; $rest = @()
foreach ($a in $args) {
  switch -Regex ($a) {
    '^--here$' { $useWt = $false }
    '^(-w|--worktree(=.*)?|-r|--resume|-c|--continue)$' { $useWt = $false; $rest += $a }
    default { $rest += $a }
  }
}
if ($env:SUPER_CLAUDE_NO_WORKTREE) { $useWt = $false }
if ((git rev-parse --is-inside-work-tree 2>$null) -ne 'true') { $useWt = $false }

$wtArgs = @(); $name = ''; $root = ''
if ($useWt) {
  & (Join-Path $cockpit 'wt-clean.ps1') -Quiet
  $name = 'sc-' + (Get-Date -Format 'yyyyMMdd-HHmmss')
  $root = (git rev-parse --show-toplevel)
  $wtArgs = @('--worktree', $name)
  Write-Host "super-claude: worktree $name (apagada sozinha depois de mergeada)"
}

& claude --plugin-dir $cockpit --dangerously-skip-permissions @wtArgs @rest

if ($useWt) {
  $path = Join-Path (Join-Path $root '.claude') (Join-Path 'worktrees' $name)
  if (Test-Path $path) { & (Join-Path $cockpit 'wt-clean.ps1') -Only $path }
  Write-Host ("Para limpar depois do merge: & '" + (Join-Path $cockpit 'wt-clean.ps1') + "'")
}
