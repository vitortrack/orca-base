# Padrão dos projetos

Vale para todos os projetos. O `CLAUDE.md` do projeto e o da subpasta prevalecem
sobre este.

## Comunicação

- Responda em português do Brasil.
- Diga o que foi feito, o que foi verificado e o que falta. Se um teste falhou, mostre.
- Não sugira melhorias fora do pedido.

## Código

- Leia os `CLAUDE.md` do projeto e o código envolvido antes de escrever. Sem `CLAUDE.md`,
  leia o `AGENTS.md`.
- Faça a menor mudança que atende o pedido e reaproveite o que já existe.
- Corrija a causa, não o sintoma.
- Nomes novos em inglês; textos de tela em pt-BR.
- Teste o que alterou, com o procedimento do projeto.

## Git

- Trabalhe só na sua worktree e na sua branch.
- Branch de card se chama `Card-XXX`, com o número do card. Se a atual não segue o padrão e
  ainda não foi enviada, renomeie com `git branch -m Card-XXX` antes do push. Sem número de
  card, pergunte antes de abrir o PR.
- Commit, push e PR só quando a pessoa pedir. Chamar a skill `feature` já é esse pedido.
- Pediu o PR? Faça o commit do que falta, rode `git push -u origin HEAD` e
  `gh pr create --base <branch base>` com o título e os detalhes que ela passou. Não peça
  confirmação de novo.
- Nunca faça merge, push na branch base nem push forçado.

## Segurança

- Nunca mostre segredos: `.env`, tokens, chaves.
- Nunca apague nem altere dados reais.
- Se um comando for negado, não contorne. Explique o que precisava e espere.
