# cockpit

Painel lateral clean para o Claude Code: modelo, esforço, contexto (%), conselho de compactar
(com botão), gasto da conversa e do último turno, limites da assinatura (janela de 5h e semana,
com contagem até o reset), subagentes ativos e finalizados, e um router que escolhe modelo e
esforço por mensagem, avisando com um toast quando a troca de modelo perderia o cache.

Comandos:
- `/cockpit` abre o painel
- `/cockpit temas` lista os temas · `/cockpit tema nord` troca (fica salvo)
- `/cockpit router on|off`
- `/cockpit anotar` link do anotador de prints

Temas ficam no objeto `THEMES` em `hooks/register.tsx`; regras do router em `classify()`.
