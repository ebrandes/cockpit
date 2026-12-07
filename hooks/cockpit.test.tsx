import { expect, test } from 'claude-code/testing'

const PANE = {
  plugin: 'cockpit', component: 'Pane', requestId: 'cockpit',
  props: { title: 'cockpit', isFocused: false, bodyColumns: 34, placement: 'dock', scroll: { offset: 0, bodyRows: 40 }, view: {} },
} as const

test('o painel mostra contexto, gasto e conselho de compactar', async ($, on) => {
  on('session.measure', () => ({ changed: [] }))
  await $.session.measure({
    context: { tokens: 140_000, window: 200_000, percent: 70 },
    rateLimits: [{ kind: 'five_hour', percentUsed: 62, resetsAt: '2099-01-01T00:00:00Z' }],
    cost: { usd: 1.234 },
    changed: ['context'],
  } as never)
  for (const surface of ['terminal', 'desktop'] as const) {
    const ui = await $.ui.mount({ ...PANE, surface })
    expect((await ui.find({ type: 'Text', text: /vale compactar agora/ }))?.text).toContain('vale compactar')
    expect((await ui.find({ type: 'Text', text: /restam 38%/ }))?.text).toBe('restam 38%')
    await ui.unmount()
  }
})

test('advisor cai para o opus 5.5 quando o fable falha', async ($, on) => {
  const used: string[] = []
  on('command.register', () => ({ value: { command: 'x' } }))
  on('tool.register', () => ({ value: { tool: 'mcp__cockpit__advisor' } }))
  on('ui.open', () => ({ value: { isPlaced: true } }))
  on('session.start', (_, e) => ({ cwd: e.cwd }))
  on('model.complete', (_, e) => {
    used.push(e.model)
    const out = e.model === 'claude-fable-5-2'
      ? { value: { isAnswered: false, reason: 'api-error', status: 429, error: 'rate_limit', usage: {} } }
      : { value: { isAnswered: true, text: 'faça X', usage: {} } }
    return out as never
  })
  await $.session.start({ cwd: '/', surface: 'terminal', isInteractive: true })
  const r = await $.command.run({ command: 'conselho', args: 'devo refatorar?' } as never)
  expect(used).toEqual(['claude-fable-5-2', 'claude-opus-5-5'])
  expect(JSON.stringify(r)).toContain('opus 5.5')
})

test('o painel lista worktrees e marca a mergeada', async ($, on) => {
  on('command.register', () => ({ value: { command: 'x' } }))
  on('tool.register', () => ({ value: { tool: 'mcp__cockpit__advisor' } }))
  on('ui.open', () => ({ value: { isPlaced: true } }))
  on('session.start', (_, e) => ({ cwd: e.cwd }))
  on('process.run', (_, e) => {
    const a = e.argv.join(' ')
    const ok = (stdout: string, exitCode = 0) => ({ value: { exitCode, stdout, stderr: '' } })
    if (a.includes('worktree list')) return ok('worktree /r\nbranch refs/heads/main\n\nworktree /r/.claude/worktrees/sc-1\nbranch refs/heads/sc-1\n') as never
    if (a.includes('symbolic-ref')) return ok('origin/main\n') as never
    if (a.includes('reflog')) return ok('a\nb\n') as never
    return ok('') as never // status limpo, merge-base 0 = mergeada
  })
  await $.session.start({ cwd: '/r', surface: 'terminal', isInteractive: true })
  await new Promise(r => (globalThis as unknown as { setTimeout: (f: () => void, ms: number) => void }).setTimeout(r as () => void, 50))
  const ui = await $.ui.mount({ ...PANE, surface: 'terminal' })
  const w = await ui.find({ type: 'Text', text: /mergeada|em andamento|nenhuma/ })
  expect(w?.text).toBe('mergeada')
  await ui.unmount()
})
