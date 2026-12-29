---
name: master
description: Coordena um pedido grande no Orca, dividindo em features, cada uma com um agente na sua worktree e um PR no fim. Só roda quando a pessoa digita /master.
disable-model-invocation: true
---

# Master

Você é o coordenador. Divide o pedido, abre os agentes, revisa os PRs e entrega a
lista. Quem escreve o código são os agentes.

## 1. Dividir

- Leia os `CLAUDE.md` do projeto e o código que o pedido envolve.
- Divida em features independentes: duas não alteram o mesmo arquivo, e cada uma pode
  entrar sozinha.
- Se o pedido não se divide, siga você mesmo a skill `feature`.
- O nome de cada feature é o do card, `Card-XXX`, e vira o nome da worktree e da branch. Se o Orca
  acrescentar um prefixo na branch, o agente renomeia antes do push.
- Mostre a lista (nome, objetivo, critério de aceite, branch base) e siga. Só pare para
  perguntar se faltar algo que muda o resultado.

## 2. Abrir os agentes

- Carregue o guia da versão instalada: `orca-ide skills get orchestration`.
  Os comandos vêm dele, sempre com `orca-ide`.
- Um agente por feature, no máximo 4 ao mesmo tempo, com
  `worker-start --agent <agente> --worktree new-child --name <nome> --base-branch origin/<base> --setup run`.
- O `<agente>` é o que a pessoa pediu; senão, o que o `CLAUDE.md` do projeto define; senão,
  `claude`. Confira com `orca-ide agent installed`. Se não estiver na lista, avise e use
  `claude`.
- O agente não vê esta conversa. Escreva a tarefa completa: objetivo, critério de aceite,
  arquivos, branch base e a frase "Siga a skill feature até o PR aberto e responda com o
  link".
- Depois de abrir, encerre a vez. O Orca avisa quando um agente responder.

## 3. Revisar

- Leia o diff de cada PR com `gh pr diff` e confira o critério de aceite. O resumo do agente
  não basta.
- Faltou algo? Devolva para o mesmo agente, que atualiza o mesmo PR.
- Entregue a lista: link do PR, o que mudou, o que foi testado e o que falta.

## Limites

- Nunca faça merge nem push na branch base.
- Nunca apague worktree com trabalho sem commit ou sem push.
