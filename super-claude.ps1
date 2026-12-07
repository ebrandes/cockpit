# super-claude: Claude Code em modo bypass, com painel cockpit à direita e uma worktree própria por sessão.
# Advisor: fable high, com opus 5.5 high de reserva.
# Uso: super-claude [args do claude]     --here  = não criar worktree desta vez
$cockpit = $PSScriptRoot
if (-not (Get-Command claude -ErrorAction SilentlyContinue)) { Write-Error 'claude não encontrado no PATH'; return }
if (-not $env:CLAUDE_CODE_NO_FLICKER) { $env:CLAUDE_CODE_NO_FLICKER = '1' }   # tela cheia: o painel encaixa na direita

# contas: cada conta tem a sua pasta de login (CLAUDE_CONFIG_DIR). "a" = padrão (~/.claude), "b" = ~/.claude-b
$scHome = if ($env:SUPER_CLAUDE_HOME) { $env:SUPER_CLAUDE_HOME } else { Join-Path $HOME '.super-claude' }
New-Item -ItemType Directory -Force -Path $scHome | Out-Null
$acctFile = Join-Path $scHome 'account'
$acct = if (Test-Path $acctFile) { (Get-Content $acctFile -Raw).Trim() } else { 'a' }
if (-not $acct) { $acct = 'a' }
$useWt = $true; $rest = @(); $skip = $false
for ($i = 0; $i -lt $args.Count; $i++) {
  $a = $args[$i]
  if ($a -eq '--here') { $useWt = $false }
  elseif ($a -eq '--conta') { $i++; $acct = if ($i -lt $args.Count) { $args[$i] } else { 'a' } }
  elseif ($a -eq '--trocar') { $acct = if ($acct -eq 'a') { 'b' } else { 'a' } }
  elseif ($a -eq '--contas') { Write-Host "conta ativa: $acct  (a = ~/.claude · b = ~/.claude-b)"; return }
  elseif ($a -match '^(-w|--worktree(=.*)?|-r|--resume|-c|--continue)$') { $useWt = $false; $rest += $a }
  else { $rest += $a }
}
Set-Content -Path $acctFile -Value $acct
if ($acct -ne 'a') {
  $env:CLAUDE_CONFIG_DIR = Join-Path $HOME ".claude-$acct"
  if (-not (Test-Path $env:CLAUDE_CONFIG_DIR)) { Write-Host "super-claude: primeira vez na conta ${acct}: faça /login dentro do Claude." }
}
$env:SUPER_CLAUDE_ACCOUNT = $acct
$env:COCKPIT_DIR = $cockpit
Write-Host "super-claude: conta $acct"
if ($env:SUPER_CLAUDE_NO_WORKTREE) { $useWt = $false }
if ((git rev-parse --is-inside-work-tree 2>$null) -ne 'true') { $useWt = $false }

$wtArgs = @(); $name = ''; $root = ''
if ($useWt) {
  & (Join-Path $cockpit 'wt-clean.ps1') -Quiet
  $name = 'sc-' + (Get-Date -Format 'yyyyMMdd-HHmmss')
  $root = (git rev-parse --show-toplevel)
  $wtArgs = @('--worktree', $name)
  # registra que esta sessão está viva (pid) para a varredura de outras sessões não apagar a worktree
  $commonDir = (Resolve-Path (git rev-parse --git-common-dir)).Path
  $live = Join-Path $commonDir 'super-claude-live'
  New-Item -ItemType Directory -Force -Path $live | Out-Null
  Set-Content -Path (Join-Path $live "$name.pid") -Value $PID
  Write-Host "super-claude: worktree $name (apagada sozinha depois de mergeada)"
}

# try/finally: roda a limpeza também quando você sai com Ctrl+C
try {
  & claude --plugin-dir $cockpit --dangerously-skip-permissions @wtArgs @rest
} finally {
  if ($useWt) {
    Remove-Item (Join-Path $live "$name.pid") -Force -ErrorAction SilentlyContinue
    $path = Join-Path (Join-Path $root '.claude') (Join-Path 'worktrees' $name)
    if (Test-Path $path) { & (Join-Path $cockpit 'wt-clean.ps1') -Only $path }
    Write-Host ("Para limpar depois do merge: & '" + (Join-Path $cockpit 'wt-clean.ps1') + "'")
  }
}
