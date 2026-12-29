---
name: feature
description: Leva um pedido do início ao PR aberto, sem parar para confirmar - implementa, testa, faz commit, push e abre o PR. Use quando a pessoa digitar /feature ou quando a tarefa recebida mandar seguir esta skill.
---

# Feature

Chamar esta skill já é o pedido de commit, push e PR. Regra do projeto do tipo "commit só
quando pedirem" está atendida. As outras regras do projeto continuam valendo.

## 1. Preparar

- Confirme que está em uma worktree e em uma branch própria, nunca na branch base. Se
  estiver na base, crie uma branch para o pedido.
- Descubra a branch base: a que recebeu com a tarefa; senão, a que o `CLAUDE.md` do
  projeto define; senão, `gh repo view --json defaultBranchRef`.
- Rode `git fetch origin`. Se a branch ainda não tem commit seu, alinhe com
  `git merge --ff-only origin/<base>`.

## 2. Implementar

- Leia os `CLAUDE.md` e o código envolvido, e faça a menor mudança que atende o pedido.
- Dúvida que não muda o resultado: escolha o mais simples e registre no PR.
- Dúvida que muda o resultado: pare e pergunte, sem abrir PR.

## 3. Verificar

- Rode os testes e as verificações que o projeto define, e leia o diff inteiro.
- Falhou por causa da sua mudança? Corrija. Não conseguiu? Abra o PR com `--draft` e diga o
  que falha.
- Confira que nenhum segredo ou arquivo alheio ao pedido entrou no diff.

## 4. Entregar

- Commit no padrão das mensagens do projeto, incluindo só os arquivos do pedido.
- Confira que a branch atual não é a base e rode exatamente `git push -u origin HEAD`.
- `gh pr create --base <base>`, com o corpo em um arquivo e `--body-file`: o que mudou, como
  foi testado com o resultado, decisões tomadas e o que falta.
- Rode o `gh pr create` uma vez só, já com o título e o corpo finais. Nunca abra PR de teste:
  para conferir o `gh`, use `gh auth status`.
- Se já existe PR da branch, o push basta.
- Termine com o link do PR.

## Limites

- Nunca faça merge, push na branch base nem push forçado. Quem faz o merge é uma pessoa.
- Nunca altere banco de dados real nem mostre segredos.
- Push ou PR negado: pare e mostre o erro. Não tente outro caminho.
