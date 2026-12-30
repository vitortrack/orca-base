# orca-base

Base única para os devs de um time trabalharem com agentes de IA em qualquer projeto.

## Finalidade

Tocar vários cards ao mesmo tempo: você descreve o que precisa, e um agente implementa, testa
e abre o PR em uma pasta separada (worktree). **A revisão e o merge são de uma pessoa.**

O [Orca](https://github.com/stablyai/orca) cria as worktrees e abre os agentes. Esta base roda
o servidor dele em Docker, com os agentes, as regras e as permissões prontos:

```
Orca IDE (sua máquina)
   └─ servidor do Orca (Docker)
        ├─ worktree Card-1180 → agente → branch Card-1180 → PR
        └─ worktree Card-1181 → agente → branch Card-1181 → PR
```

O agente padrão é o Claude Code. Codex e OpenCode são opcionais.

### Vantagens

| Vantagem | O que muda no dia a dia |
|---|---|
| **O agente já começa com tudo instalado** | Com o [projeto configurado](#adicionar-um-projeto), cada worktree nova recebe o `.env` e as dependências antes de o agente entrar. Ele não gasta tempo nem tokens instalando |
| **Vários cards ao mesmo tempo** | Cada card tem a sua pasta, a sua branch e o seu agente. Um não mistura código com o outro |
| **Mesmo ambiente para todos os devs** | A versão certa da linguagem em cada projeto, sem mudar o que você já tem na máquina |
| **Regras e permissões prontas** | O agente segue o padrão do time e abre o PR. O comando de merge vem bloqueado: quem aceita é uma pessoa |
| **Contexto do projeto** | Ele já encontra as regras, os fluxos prontos (skills) e as ferramentas (MCPs) que você configurou |
| **Cada dev no seu nome** | Commits e PRs saem com a conta de quem pediu |

**O que ela não elimina:**

- **A instalação acontece uma vez em cada worktree nova**, porque cada uma é uma pasta separada. Linguagens e pacotes
  já baixados são reaproveitados.
- **Para ver a mudança no navegador, você ainda roda o projeto** na sua máquina. O agente altera o código e roda
  os testes sem isso. Veja [Rodar o projeto e testar](#rodar-o-projeto-e-testar).
- **A revisão é sua.** O agente erra: leia o PR e teste antes do merge.

### Índice

1. [Antes de começar](#antes-de-começar)
2. [Instalar](#instalar), uma vez por dev
3. [Usar](#usar), a cada card
4. [Arquivos configuráveis](#arquivos-configuráveis)
5. [Adicionar um projeto](#adicionar-um-projeto), a cada projeto novo
6. [Agentes](#agentes)
7. [MCPs](#mcps)
8. [O que muda na sua máquina](#o-que-muda-na-sua-máquina)
9. [Problemas comuns](#problemas-comuns)
10. [Cuidados](#cuidados)

**Por onde começar**

| Você é | Leia |
|---|---|
| Dev que vai usar pela primeira vez | [Antes de começar](#antes-de-começar), [Instalar](#instalar) e [Usar](#usar), nesta ordem |
| Alguém com a base já instalada, mesmo sem programar | Só [Usar](#usar) |
| Dev que vai incluir mais um projeto | [Adicionar um projeto](#adicionar-um-projeto) |

## Antes de começar

### Palavras usadas aqui

| Palavra | O que é |
|---|---|
| **Terminal** | A janela em que você digita comandos. No Ubuntu, abre com `Ctrl+Alt+T` |
| **Card** | Uma tarefa do time, com um número, como `Card-1180` |
| **Repositório** | O projeto guardado no GitHub, com todo o histórico |
| **Branch** | Uma versão paralela do projeto, para mexer sem afetar as outras pessoas |
| **Branch base** | A branch de onde saem as novas e que recebe as mudanças prontas, como a `develop` |
| **Commit** | Um conjunto de mudanças salvo no histórico |
| **Push** | Enviar os commits da sua máquina para o GitHub |
| **PR** (*pull request*) | O pedido para levar as suas mudanças à branch base. Alguém revisa antes |
| **Merge** | Aceitar o PR: as mudanças entram na branch base |
| **Worktree** | Uma cópia de trabalho do projeto, em outra pasta e com a própria branch. Cada card tem a sua |
| **Pasta principal** | A pasta em que você baixou o projeto, como `~/projetos/meu-projeto`. As worktrees saem dela |
| **Agente** | A IA que lê o projeto, altera os arquivos e roda comandos, como o Claude Code |
| **Orca IDE** | O aplicativo que você abre na sua máquina para criar worktrees e conversar com os agentes |
| **Container** | Um ambiente isolado, criado pelo Docker, em que os agentes rodam |
| **Imagem** | O modelo pronto de que o container é criado. *Rebuild* é refazer a imagem; *restart*, religar o container |
| **Dependências** | Os pacotes prontos que o projeto usa e que precisam ser baixados |
| **Arquivo de lock** | Guarda a versão exata de cada dependência, como o `package-lock.json` |
| **`.env`** | Arquivo com senhas e endereços, que não vai para o Git. O projeto tem o dele, e esta base, o dela |
| **Token** | Uma senha criada só para um programa usar o GitHub em seu nome |
| **Skill** | Um passo a passo que o agente segue quando você chama, como `/feature` |
| **MCP** | Um programa que dá uma ferramenta ao agente, como consultar o banco |
| **Base** | Esta pasta, a `orca-base`. Não é o banco de dados nem a branch base |

### Como seguir os comandos

- **Copie um bloco por vez**, cole no terminal com `Ctrl+Shift+V` e aperte `Enter`. Espere terminar
  antes do próximo.
- **Rode na pasta certa.** Quase tudo é na pasta da base. Se fechou o terminal, volte com
  `cd ~/projetos/orca-base`.
- **`~` é a sua pasta pessoal.** Dentro de arquivos, escreva o caminho completo, como
  `/home/voce/projetos`. Para ver o seu, rode `echo $HOME`.
- **Para editar um arquivo**, os exemplos usam `nano nome-do-arquivo`. Para salvar, aperte `Ctrl+O` e
  `Enter`; para sair, `Ctrl+X`. Pode usar outro editor, como o VS Code.
- **Deu erro?** Copie a mensagem e procure em [Problemas comuns](#problemas-comuns).

Troque estes valores dos exemplos pelos seus:

| Nos exemplos | Troque por |
|---|---|
| `/home/voce` | A sua pasta pessoal |
| `sua-organizacao` | O nome da empresa no GitHub |
| `meu-projeto` | A pasta do seu projeto |
| `outro` | A pasta do segundo projeto, em [Adicionar um projeto](#adicionar-um-projeto) |
| `Card-1180` | O número do seu card |
| `develop` | A branch base do seu projeto |

## Instalar

Você faz isto **uma vez**, em um computador com Linux de 64 bits (x86_64). Siga na ordem, porque cada passo usa o
resultado do anterior:

| Passo | O que você faz | O que passa a existir |
|---|---|---|
| [Antes](#antes-de-instalar) | Confere os programas | Git e Docker funcionando |
| [1](#1-criar-o-token-do-github) | Cria o token | A senha que o agente usa para abrir PR em seu nome |
| [2](#2-baixar) | Baixa o projeto e a base, e roda dois scripts | O aplicativo Orca IDE e o `.env` da base |
| [3](#3-preencher-o-env-da-base) | Cola o token no `.env` da base | A base sabe quem você é |
| [4](#4-subir-e-entrar-no-claude) | Liga o container e entra no Claude | O servidor do Orca no ar |
| [5](#5-cadastrar-o-projeto) | Cadastra o projeto | O servidor sabe em qual projeto trabalhar |
| [6](#6-conectar-o-orca-ide) | Conecta o aplicativo ao servidor | O projeto aparece na tela |
| [7](#7-conferir) | Cria uma worktree de teste | A certeza de que tudo funciona |

### Antes de instalar

Confira se você tem o necessário:

```bash
git --version
curl --version
jq --version
docker compose version
docker ps
```

- **`command not found` em `git`, `curl` ou `jq`:** no Ubuntu, rode `sudo apt install git curl jq`.
- **Erro no `docker`:** siga a [instalação oficial](https://docs.docker.com/engine/install/). A versão do
  Compose precisa ser 2.24 ou mais nova.
- **`permission denied` no `docker ps`:** siga
  [estes passos](https://docs.docker.com/engine/install/linux-postinstall/) para usar o Docker sem `sudo`.

Você também precisa de acesso de escrita ao projeto no GitHub.

**Nunca usou o Git nesta máquina?** Diga quem você é, uma vez só. Sem isso, o `git commit` dá erro:

```bash
git config --global user.name "Maria Silva"
git config --global user.email "maria@exemplo.com"
```

### 1. Criar o token do GitHub

O agente usa o token para enviar a branch e abrir o PR. Cada dev cria o seu, e os PRs saem no
nome dele. Escolha um dos tipos:

| | Limitado ao repositório (*fine-grained*) | Clássico |
|---|---|---|
| Acesso | Só os repositórios que você escolher | **Todos** os que a sua conta acessa, com escrita |
| Aprovação da organização | Pode ser exigida | Não passa por aprovação, mas a organização pode bloquear |
| Quando usar | No dia a dia. É o recomendado | Para começar a testar, com validade curta |

**Limitado ao repositório:**

1. Abra <https://github.com/settings/personal-access-tokens/new>.
2. **Resource owner:** `sua-organizacao`. Vem a sua conta pessoal, e não dá para trocar depois.
3. **Repository access:** *Only select repositories*, e escolha os projetos.
4. **Permissions → Repositories:** *Contents* e *Pull requests*, as duas em **Read and write**.
5. Gere e copie o valor, que começa com `github_pat_`. Se ficar *Pending*, um administrador da
   organização precisa aprovar.

**Clássico:**

1. Abra <https://github.com/settings/tokens/new>.
2. **Expiration:** 7 dias.
3. Marque só o escopo **`repo`**.
4. Gere e copie o valor, que começa com `ghp_`.

**Guarde o valor até o passo 3.** O GitHub só o mostra uma vez. Se perder, crie outro.

Como os agentes conseguem ler o token, troque o clássico pelo limitado assim que puder e apague
o antigo.

### 2. Baixar

São duas pastas: a do **projeto**, em que você já trabalha, e a da **base**, que faz o Orca funcionar.

**Baixe o projeto.** Se ele já está na sua máquina, não baixe de novo: entre na pasta dele, vá para a branch base,
rode `git pull` e siga para **Baixe a base**. Assim você recebe o que o time já preparou.

```bash
git clone https://github.com/sua-organizacao/meu-projeto.git ~/projetos/meu-projeto
```

Se o projeto é privado, o Git pergunta duas coisas:

- **Username:** o seu usuário do GitHub.
- **Password:** cole o **token** do passo 1, e não a senha da conta. Nada aparece enquanto você cola; é
  normal. Aperte `Enter`.

Para o Git lembrar por 8 horas e não perguntar toda vez, rode antes, se quiser:
`git config --global credential.helper 'cache --timeout=28800'`.

**Confira o `.env` do projeto.** É o arquivo com as senhas e os endereços que o sistema usa:

- **Já existe:** deixe como está. Nada nesta instalação o altera.
- **O projeto não usa `.env`:** siga em frente.
- **Usa, e você ainda não tem:** crie a partir do modelo e peça os valores a quem já trabalha no projeto:

  ```bash
  cp ~/projetos/meu-projeto/.env.example ~/projetos/meu-projeto/.env
  nano ~/projetos/meu-projeto/.env
  ```

**Baixe a base** e entre na pasta dela. Todos os próximos comandos são rodados aqui:

```bash
git clone https://github.com/vitortrack/orca-base.git ~/projetos/orca-base
cd ~/projetos/orca-base
```

**Instale o aplicativo Orca IDE:**

```bash
./install.sh
```

- **O que faz:** confere os programas necessários, baixa o aplicativo e cria o atalho no menu. Não usa `sudo` e não
  mexe em projeto nem em `.env`.
- **Demora:** são cerca de 360 MB, com uma barra de andamento. Se a internet cair, rode de novo: ele continua de
  onde parou.
- **Deu certo quando** aparece `Pronto. Abra "Orca IDE" no menu de aplicativos`. Ainda não precisa abrir.

**Ligue a base ao seu projeto.** Troque o caminho pela pasta do seu:

```bash
./apply.sh ~/projetos/meu-projeto
```

- **O que faz:** cria o `.env` da base, já com a pasta do projeto, e dois arquivos no projeto: o
  [`orca.yaml`](#orcayaml) e o [`.worktreeinclude`](#worktreeinclude).
- **Não apaga nada:** arquivo que já existe fica como está.
- **Deu certo quando** ele diz, para cada arquivo, uma destas palavras:

| Palavra | O que quer dizer |
|---|---|
| `mantido` | O arquivo já existia. No projeto, é sinal de que alguém do time já o preparou |
| `criado` | O arquivo é novo. Se foi no projeto, **não faça commit agora**: o passo [Conferir](#7-conferir) diz como continuar |

O aviso `Falta preencher o GH_TOKEN` é esperado: é o próximo passo.

### 3. Preencher o `.env` da base

Aqui você diz à base quem é você, para o agente fazer commits e abrir PRs em seu nome.

São **dois arquivos `.env` diferentes**, em pastas diferentes. Neste passo, você mexe só no da base:

| | `.env` do projeto | `.env` da base |
|---|---|---|
| Onde fica | `~/projetos/meu-projeto/.env` | `~/projetos/orca-base/.env` |
| O que guarda | Banco, chaves e endereços do sistema | Seu nome, seu token do GitHub e a pasta do projeto |
| Quem cria | Você ou o time. Se já existe, **não mude nada** | O `apply.sh`, no passo anterior |
| Quem usa | O seu projeto. O Orca o copia para cada worktree nova | O container do Orca |

Não copie o conteúdo de um para o outro. Abra o da base:

```bash
cd ~/projetos/orca-base
nano .env
```

Ele tem uma configuração por linha, no formato `NOME=valor`. Não use aspas nem espaço
em volta do `=`. Você só mexe nestas três linhas:

```bash
GIT_USER_NAME=Maria Silva
GIT_USER_EMAIL=maria@exemplo.com
GH_TOKEN=github_pat_cole_o_seu_aqui
```

Use os **seus** dados: é com eles que saem os commits e os PRs. O nome e o e-mail já podem estar preenchidos, se você
os configurou no Git: só confira. As outras linhas o `apply.sh` já preencheu. Salve com `Ctrl+O` e `Enter`, e saia com `Ctrl+X`. A lista completa está em
[Variáveis do `.env`](#variáveis-do-env).

### 4. Subir e entrar no Claude

**Ligue o container.** Ele lê o `.env` que você acabou de preencher e liga o servidor do Orca, onde os agentes rodam.
A primeira vez demora alguns minutos:

```bash
docker compose up -d --build --wait
```

**Deu certo quando** o comando termina com a palavra `Healthy`.

**Confira o token.** O comando pergunta ao GitHub pelos PRs do projeto:

```bash
docker compose exec orca gh pr list
```

**Deu certo quando** ele lista os PRs, ou não mostra nada porque não há nenhum. Se der erro, o token está errado ou sem
acesso ao projeto: corrija o `.env`, rode `docker compose up -d --wait` e tente de novo.

**Entre na sua conta do Claude.** É ela que o agente usa. Faça o login pelo link e saia com `/exit`:

```bash
docker compose exec orca claude
```

O login fica salvo: você não repete isso ao desligar ou atualizar.

### 5. Cadastrar o projeto

O container já enxerga a pasta do projeto. Agora você diz ao Orca que ela existe e de qual branch saem as worktrees.

**Fique na pasta da base**, e não na do projeto. O projeto é informado pelo caminho, dentro do comando.

1. Diga qual é a branch que recebe os PRs do projeto, sem `origin/`. A segunda linha pega sozinha a pasta que está no
   `.env`:

   ```bash
   BRANCH_BASE=develop
   PROJETO=$(grep '^PROJECT_DIR=' .env | cut -d= -f2-)
   echo "$PROJETO | $BRANCH_BASE"
   ```

   Aparece algo como `/home/voce/projetos/meu-projeto | develop`.

2. Cadastre, defina a branch base e veja a lista. É só colar:

   ```bash
   docker compose exec orca orca-ide repo add --path "$PROJETO"
   docker compose exec orca orca-ide repo set-base-ref --repo "path:$PROJETO" --ref "origin/$BRANCH_BASE"
   docker compose exec orca orca-ide repo list
   ```

**Deu certo quando** o projeto aparece na lista.

**Prefere escrever o caminho?** Também funciona. Exemplo de um projeto em `/home/maria/projetos/loja`, com a branch base
`main`:

```bash
docker compose exec orca orca-ide repo add --path /home/maria/projetos/loja
docker compose exec orca orca-ide repo set-base-ref --repo path:/home/maria/projetos/loja --ref origin/main
```

| Parte | Certo | Errado |
|---|---|---|
| Caminho: a pasta que tem o `.git`, completa | `/home/maria/projetos/loja` | `loja`, `~/projetos/loja` ou `/home/maria/projetos/loja/src` |
| Branch base: com `origin/` na frente | `origin/main` | `main` |

| Se aparecer | O que fazer |
|---|---|
| `no configuration file provided` | Você não está na pasta da base. Rode `cd ~/projetos/orca-base` |
| `Not a valid git repository` | O caminho está errado, não é a raiz do projeto ou o container não enxerga essa pasta |
| `No project matches` | O caminho do segundo comando está diferente do primeiro |

### 6. Conectar o Orca IDE

O servidor está no container, e o aplicativo, na sua máquina. Este passo liga um ao outro. O comando mostra o endereço
do servidor:

```bash
docker compose logs orca | grep 'Pairing URL' | tail -1
```

1. Copie o endereço inteiro, a partir de `orca://`. Ele se parece com `orca://pair?code=...` e dá acesso ao
   servidor: não compartilhe.
2. Abra o **Orca IDE** pelo menu de aplicativos, vá em **Configurações → Hosts remotos → Adicionar servidor**
   e cole.
3. Marque **Acesso este endereço por um túnel SSH**. Não precisa criar túnel: o servidor está na
   sua máquina.
4. Dê o nome `orca-base` e adicione.
5. Em **Configurações → Git e revisão**, troque **Linux local** por **orca-base** no topo e
   deixe o prefixo de branch como **nenhum**.

**Deu certo quando** o `orca-base` aparece com um ponto verde, e o projeto, na barra lateral.

### 7. Conferir

Um teste rápido do caminho inteiro: aplicativo, servidor, projeto e agente.

[Crie uma worktree](#criar-a-worktree) chamada `teste-orca` e envie no chat:

```
Sem alterar nada: em qual pasta e branch você está, e você tem a skill feature disponível?
```

**Deu certo quando** a pasta fica em `home/orca/workspaces/`, a branch é `teste-orca` e a skill está
disponível. O aviso amarelo sobre *Full access* é a trava de permissões funcionando. Se o projeto ainda não tem o
`orca.yaml`, esta worktree nasce sem dependências, e isso é esperado. Pode apagá-la.

**E agora?** A base está instalada. O próximo passo depende do que o `apply.sh` disse para o `orca.yaml`,
no passo 2:

- **`mantido`:** o projeto já estava preparado. Comece um card em [Usar](#usar).
- **`criado`:** falta levar os dois arquivos ao projeto, por PR.
  [Preencha os valores do projeto](#preencha-uma-vez-e-copie-o-resto) e faça os passos 2 e 7 a 10 daquele roteiro.

## Usar

### Criar a worktree

No Orca IDE, clique no **+** ao lado do projeto. Use uma worktree por card:

| Campo | Valor |
|---|---|
| **Executar em** | `orca-base`, nunca o computador local |
| **Criar a partir de** | A branch base, como `origin/develop` |
| Nome | `Card-1180`. Se abrir uma lista, escolha **Usar "Card-1180" como nome** |
| **Agente** | Claude |
| **Avançado → Branch** | `Card-1180` |
| **Avançado → Executar comando de configuração** | Ligado: instala as dependências |
| **Avançado → Esperar a configuração terminar** | Ligado: o agente só começa com tudo instalado |

### O script de configuração

Ao criar uma worktree, o Orca mostra o script do `orca.yaml` do projeto e pergunta se pode
executá-lo:

| Botão | O que acontece |
|---|---|
| **Sempre confiar** | Roda nesta e nas próximas worktrees do projeto, sem perguntar. É o recomendado para os projetos do time |
| **Executar uma vez** | Roda só nesta. Na próxima, pergunta outra vez |
| **Não executar** | A worktree nasce sem dependências, e os testes não rodam nela |

**Por que roda em toda worktree nova?** Cada worktree é uma pasta separada, que começa só com os
arquivos do Git. As dependências, como o `node_modules`, não vão para o Git: sem o script, a pasta
nova não as teria. Ele roda **uma vez por worktree**, na criação. Não roda de novo ao abrir a
worktree, conversar com o agente ou reiniciar o container.

- **As dependências mudaram no meio do card?** Rode `install-deps` no terminal da worktree ou peça ao
  agente.
- **Com *Sempre confiar*, mudanças no `orca.yaml` também rodam sem perguntar.** Confira esse arquivo
  quando ele aparecer em um PR.

### Pedir

| Você quer | Envie |
|---|---|
| Do pedido ao PR, sem parar | `/feature <descrição e critérios de aceite>` |
| Decidir a hora do PR | Converse normalmente e, no fim: `Abre o PR para a develop`, com título e detalhes |
| Vários cards de uma vez | `/master <lista>`: um agente e um PR por card |

Escreva como explicaria a um colega: o que está errado ou falta, o que deve acontecer e o que não
pode mudar. Exemplos:

```
/feature Na tela de clientes, adicionar o filtro "Inativos".
Critérios de aceite:
- "Inativos" mostra só clientes desativados.
- Os outros filtros continuam iguais.
```

```
Sem alterar nada: por que o total do relatório de vendas não bate com o da tela? Explique em
linguagem simples.
```

```
Abre o PR para a develop com o título "#Card-1180 - Filtro de clientes inativos". Na descrição, diga
o que mudou e como testar.
```

```
/master
- Card-1180: filtro de clientes inativos
- Card-1181: corrigir a data no relatório de vendas
```

**Antes de aceitar**, veja os arquivos alterados no painel da direita e [teste](#rodar-o-projeto-e-testar).
Para ajustar, peça no mesmo chat, mesmo com o PR já aberto: ele é atualizado.

As worktrees ficam em `home/orca/workspaces/<projeto>/<nome>` e podem ser abertas no seu
editor.

### Rodar o projeto e testar

Rode o projeto **no terminal da sua máquina**, na pasta da worktree. O terminal do Orca fica dentro do
container, e o navegador normalmente não enxerga o que sobe lá.

```bash
cd ~/projetos/orca-base/home/orca/workspaces/meu-projeto/Card-1180
npm run dev
```

Use o comando do seu projeto e abra o endereço que ele mostrar, como `http://localhost:5173`. Para parar,
aperte `Ctrl+C`.

- A sua máquina precisa ter o que o projeto usa, como o Node, na mesma versão.
- As dependências já estão na worktree. Não precisa instalar de novo.
- **A porta já está em uso?** O projeto está rodando em outra pasta. Pare-o antes.
- **O projeto sobe com Docker Compose?** Veja antes como
  [usar o mesmo banco em todas as worktrees](#usar-o-mesmo-banco-em-todas-as-worktrees).

Testes automáticos você pode pedir ao agente: eles rodam no container.

**Quer receber o comando pronto?** O agente não tem acesso ao Docker da sua máquina, por segurança. Mas ele pode
terminar cada pedido com o comando para você colar no terminal. É opcional e só seu. Na pasta da base, cole:

```bash
mkdir -p home/.claude/rules
cat > home/.claude/rules/rodar-local.md <<'FIM'
# Rodar o projeto

- Você não tem Docker, e isso é de propósito. Não tente instalar nem contornar.
- Quando a mudança precisa de restart ou rebuild para ser vista, termine com o comando pronto para eu colar no
  terminal da minha máquina: `cd <caminho completo da sua pasta> && docker compose up -d --build <serviços>`.
- Nunca sugira comando que apague volume, como `docker compose down -v`.
FIM
```

Vale nas conversas novas. Para desligar, apague o arquivo `home/.claude/rules/rodar-local.md`.

#### Usar o mesmo banco em todas as worktrees

O Docker guarda os dados do banco em um *volume*, e o nome dele vem do nome da **pasta**. Por isso, ao subir o
projeto pela worktree, o Docker criaria outro banco, vazio. Para todas as pastas usarem o mesmo, fixe esse nome.

1. Na pasta principal do projeto, com ele no ar, veja o nome atual. É a primeira coluna:

   ```bash
   docker compose ls
   ```

2. Na mesma pasta, acrescente esse nome ao `.env`. Troque `meu-projeto` pelo nome que apareceu:

   ```bash
   printf '\nCOMPOSE_PROJECT_NAME=meu-projeto\n' >> .env
   ```

   Se o projeto usa outro arquivo no desenvolvimento, como `docker-compose.dev.yml`, acrescente também:

   ```bash
   printf '\nCOMPOSE_FILE=docker-compose.dev.yml\n' >> .env
   ```

   Não leve essas linhas para um servidor.

3. As worktrees novas já recebem o `.env` assim. Nas que já existem, acrescente as mesmas linhas.
4. Na pasta da worktree, suba o projeto: `docker compose up -d --build`.

- **Uma versão por vez:** a da worktree entra no lugar da que está no ar, com o mesmo banco. Para voltar, rode o
  mesmo comando na pasta principal. Faça isso também antes de apagar a worktree.
- **Mudanças no banco ficam:** se a branch altera tabelas (*migration*), a alteração continua lá quando você volta
  para outra.
- **Nunca rode `docker compose down -v`:** ele apaga o banco, que agora é de todas as pastas.

### Os PRs de cada dev

Cada dev tem a própria base, com o próprio `.env`. Nada disso vai para o Git:

| O que define | Onde |
|---|---|
| Quem abre o PR | A conta dona do `GH_TOKEN`, no `.env` |
| Quem assina os commits | `GIT_USER_NAME` e `GIT_USER_EMAIL`, no `.env`. Use um e-mail da sua conta do GitHub |
| Suas preferências, como rascunho e revisor | `home/.claude/rules/pr.md` |
| Branch base, título e descrição | `CLAUDE.md` do projeto, igual para todos |

Confira em nome de quem o PR sai:

```bash
docker compose exec orca gh api user --jq .login
```

Para definir as suas preferências, troque o conteúdo deste exemplo e cole na pasta da base. O Claude lê nas
conversas novas:

```bash
mkdir -p home/.claude/rules
cat > home/.claude/rules/pr.md <<'FIM'
# Meus PRs

- Abra como rascunho (`--draft`).
- Peça revisão a `usuario-do-colega`.
FIM
```

**Nunca compartilhe uma base entre devs:** todos os PRs sairiam em nome do dono do token. Em um
servidor do time, cada dev tem a sua pasta, com `.env`, `COMPOSE_PROJECT_NAME` e `ORCA_PORT` próprios,
como em [Conta ou token separados](#conta-ou-token-separados).

### Ligar, desligar e atualizar

| Para | Rode na pasta da base |
|---|---|
| Ligar | `docker compose up -d --wait` |
| Desligar | `docker compose stop` |
| Ver se está ligado | `docker compose ps` |
| Atualizar a base | `git pull` e depois `docker compose up -d --build --force-recreate --wait` |

Desligar ou atualizar interrompe os agentes que estiverem trabalhando. Logins e worktrees ficam
salvos.

## Arquivos configuráveis

As duas tabelas são um resumo. Cada arquivo está explicado logo depois, com exemplo: o que é, quem lê, como
age e quando mudar.

### Desta base

| Arquivo | Objetivo | Quando mexer | Vai para o Git? |
|---|---|---|---|
| `.env` | Suas variáveis: token, projeto, agentes e porta | Na instalação | Não |
| `docker-compose.override.yml` | Seus acréscimos ao container: outros projetos e acesso à rede da máquina | Ao usar mais de um projeto, ou MCP que acessa um serviço local | Não |
| `mcp/` | MCPs que você criar | Ao criar um MCP | Não |
| `home/.claude/settings.json` | O que o Claude faz sem perguntar | Para liberar ou bloquear um comando só para você | Não |
| `home/.claude/rules/` | Suas preferências: como abrir o PR e como receber o comando para testar | Para o agente trabalhar do seu jeito | Não |
| `agents/claude-settings.json` | Modelo do `settings.json`, copiado na primeira instalação | Para mudar o padrão do time | Sim |
| `agents/<nome>.sh` | Instalar um agente | Ao acrescentar um agente | Sim |
| `agents/codex/`, `agents/opencode/` | Permissões do Codex e do OpenCode | Para liberar ou bloquear um comando | Sim |
| `CLAUDE.md` | Regras gerais, para todos os projetos e agentes | Para mudar uma regra do time | Sim |
| `skills/` | Os fluxos `/feature` e `/master` | Para mudar um fluxo | Sim |
| `Dockerfile` | Programas do container | Se um projeto precisa de um pacote do sistema | Sim |

Os que não estão na tabela você [não precisa editar](#os-que-você-não-precisa-editar).

### De cada projeto

| Arquivo | Objetivo |
|---|---|
| `orca.yaml` | O que roda ao criar uma worktree. O padrão instala as dependências |
| `.worktreeinclude` | O que copiar para a worktree, entre os arquivos que o Git ignora, como o `.env` |
| `CLAUDE.md` | Regras do projeto: branch base, testes, padrão de PR. Prevalece sobre o desta base |
| `.nvmrc`, `.tool-versions`, `.ruby-version` | Versão da linguagem |
| `.claude/skills/` | Skills só do projeto |
| `.mcp.json` | MCPs só do projeto |

### O que acontece ao criar uma worktree

Esta ordem ajuda a entender para que serve cada arquivo do projeto:

1. O Orca cria a pasta da worktree e a branch, a partir da branch base. Vêm só os arquivos que estão no Git.
2. Lê o `.worktreeinclude` e copia da sua pasta principal o que o Git não guarda, como o `.env`.
3. Lê o `orca.yaml` e roda o script dele, que chama o `install-deps`.
4. O `install-deps` lê a versão da linguagem (`.nvmrc`, `.tool-versions` ou `.ruby-version`) e instala as
   dependências.
5. O agente começa e lê o `CLAUDE.md`, as skills e o `.mcp.json`.

### Arquivos do projeto, um a um

Ficam na raiz do projeto, e não nesta base.

#### `orca.yaml`

**O que é:** a receita que o Orca segue em cada worktree nova do projeto. O Orca só lê e executa: ele não
sabe se o projeto usa Node ou Python, nem confere se a instalação ficou certa. Quem descobre isso é o
[`install-deps`](#o-que-o-install-deps-instala-e-verifica), chamado pela receita.

**Quem cria:** o `./apply.sh`, se o projeto ainda não tem um. O conteúdo é este:

```yaml
scripts:
  setup: |
    command -v install-deps >/dev/null || { echo "Fora do orca-base: instale as dependências do seu jeito."; exit 0; }
    install-deps
setupAgentStartupPolicy: wait-for-setup
```

| Linha | O que faz |
|---|---|
| `scripts:` | Abre a lista de scripts |
| `setup: \|` | O que rodar ao criar a worktree. Tudo que está alinhado abaixo é comando de terminal |
| `command -v install-deps ...` | Confere se o `install-deps` existe. Fora do container ele não existe: avisa e termina, sem erro |
| `install-deps` | Instala as dependências |
| `setupAgentStartupPolicy: wait-for-setup` | O agente só começa quando o script termina bem. O outro valor, `start-immediately`, começa sem esperar |

**Como o Orca usa:**

- **Quando roda:** uma vez por worktree, na criação, depois de copiar o `.env`. Antes, ele pede a
  [sua confirmação](#o-script-de-configuração).
- **Onde roda:** dentro da pasta da worktree, em um terminal que você pode acompanhar.
- **Qual versão vale:** a que está **na branch de origem, no GitHub**. Mudou o arquivo na sua pasta e não
  levou por PR? A worktree nova ainda usa o antigo.
- **Se o script falhar:** a worktree é criada, mas o **agente não começa**. Leia o erro no terminal dela,
  corrija, rode `install-deps` e abra o agente.
- **Se você tem um script local** nas configurações do Orca, ele roda **no lugar** do `orca.yaml`, só para você.

**Quando mudar:** se o projeto precisa de mais um passo. Coloque uma linha abaixo de `install-deps`, com o
mesmo alinhamento:

```yaml
    install-deps
    npm run codegen
```

**Cuidado:** ele roda comandos na worktree de todos os devs. Confira-o quando aparecer em um PR, e
nunca escreva senha ou token nele.

O Orca aceita outros campos, que esta base não usa. Veja a [documentação dele](https://orca.dev/docs).

#### `.worktreeinclude`

**O que é:** a lista de arquivos que o Orca copia da sua pasta principal do projeto para a worktree nova.
Sem ela, a worktree nasce sem `.env`, porque esse arquivo não vai para o Git.

**Quem cria:** o `./apply.sh`, com os `.env`, os `CLAUDE.md`, as configurações do Claude e o `.mcp.json`.

```
# um caminho por linha; esta linha é um comentário
.env
**/.env
config/local.json
certificados/
```

| Escreva | Copia |
|---|---|
| `.env` | Só o da raiz |
| `**/.env` | Os de qualquer pasta |
| `certificados/` | A pasta inteira |

**Como o Orca usa:**

- **Só copia o que o Git ignora**, isto é, o que está no `.gitignore`. O que já está no Git vem junto com a
  branch. Um arquivo novo, que não está em nenhum dos dois, não é copiado.
- **Arquivo que não existe** na sua pasta é pulado, sem erro.
- **É uma cópia, feita uma vez.** Mudar o `.env` da worktree não muda o seu, e mudar o seu não atualiza as
  worktrees que já existem.
- **Qual versão vale:** a que está na **sua pasta principal**, mesmo sem commit. É o contrário do
  `orca.yaml`.
- **Limite:** 2 GB ou 50 mil arquivos. O que passar disso não é copiado, e o Orca avisa.

**Quando mudar:** se o projeto guarda configuração em outro arquivo ignorado pelo Git. Não inclua
`node_modules` nem `.venv`: quem os cria é o `install-deps`.

#### `.nvmrc`, `.tool-versions` e `.ruby-version`

**O que são:** dizem a versão da linguagem. Basta um.

**Quem lê:** o `mise`, um programa do container que baixa e troca versões. O `install-deps` o chama. A versão
baixada fica em `home/` e serve para as próximas worktrees. O `node` ou `python` digitado na pasta do projeto já
é o da versão certa.

| Arquivo | Para | Exemplo |
|---|---|---|
| `.nvmrc` | Só Node | `20.20.2` |
| `.ruby-version` | Só Ruby | `3.1.3` |
| `.tool-versions` | Qualquer linguagem, uma por linha | `nodejs 20.20.2` e, na outra linha, `python 3.12` |

**Sem nenhum:** o projeto usa o Node do `NODE_VERSION`, no `.env` da base, e o Python do sistema. O
`.python-version` e o campo `engines` do `package.json` **não são lidos**. Mais casos em
[Ajuste por linguagem](#ajuste-por-linguagem).

#### `CLAUDE.md`

**O que é:** as regras do projeto, em texto comum: comandos de teste, branch base, padrão de PR e cuidados.

**Quem lê:** o agente, no início de cada conversa. Ele lê também o `CLAUDE.md` desta base. Se os dois
discordam, vale o do projeto. O Codex lê o mesmo arquivo.

**O que ele não faz:** não instala nada e não bloqueia comando. É orientação. Para bloquear de verdade, use as
[permissões](#homeclaudesettingsjson-e-agentsclaude-settingsjson).

**Quando mudar:** quando o agente erra a mesma coisa duas vezes. Veja o modelo em
[escrever as regras do projeto](#passo-8-escrever-as-regras-do-projeto).

#### `.claude/skills/`

**O que é:** passo a passo de uma tarefa que só existe nesse projeto. Cada pasta com um `SKILL.md` é uma skill.

**Como age:** o agente vê só o nome e a descrição. Lê o resto quando você a chama com `/nome` ou quando o pedido
combina com a descrição. O formato está em [Suas skills](#suas-skills).

#### `.mcp.json`

**O que é:** os [MCPs](#mcps) que todos os devs do projeto usam.

```json
{
  "mcpServers": {
    "nome-do-mcp": {
      "command": "npx",
      "args": ["-y", "pacote-do-mcp"]
    }
  }
}
```

**Como age:** ao abrir a conversa, o Claude inicia o programa de `command` com os `args` e passa a ter as
ferramentas dele. Na primeira vez, pede a sua aprovação. O programa roda **no container**: precisa existir
lá. Não escreva senha nesse arquivo, porque ele vai para o Git.

### O que o `install-deps` instala e verifica

É um comando do container. Roda sozinho em cada worktree nova, e você pode rodá-lo de novo quando quiser,
no terminal dela. Ele procura estes arquivos, nesta ordem, em todas as pastas do projeto:

| Ordem | Se encontrar | Faz | Se falhar |
|---|---|---|---|
| 1 | `.gitmodules`, na raiz | Baixa os submódulos | Para, com erro |
| 2 | Arquivo de versão, na raiz | Baixa a linguagem na versão pedida | Para, com erro |
| 3 | `Gemfile` | `bundle install` | Avisa e segue |
| 4 | `requirements.txt` | Cria um `.venv` na mesma pasta e instala nele | Avisa e segue |
| 5 | `package.json` com `yarn.lock` | `yarn install`, nas versões do lock | Avisa e tenta sem exigir o lock exato |
| 5 | `package.json` com `package-lock.json` | `npm ci`, nas versões do lock | Avisa e tenta sem exigir o lock exato |
| 5 | `package.json` com `bun.lock` | `bun install`, nas versões do lock | Para, com erro |
| 5 | `package.json` e nenhum lock no projeto | `npm install`, só na primeira pasta | Para, com erro |

- **Mais de uma pasta**, como `api/` e `web/`: instala em cada uma que tem lock. Se só algumas têm, as outras
  são puladas, com o aviso `sem lock, ignorado`.
- **Só vê arquivos que estão no Git.** Um `package.json` novo, sem `git add`, não conta.
- **"Para, com erro"** quer dizer que o agente não começa. Vale também quando a segunda tentativa do yarn ou
  do npm falha.
- **O que ele não faz:** não cria o `.env`, não sobe banco, não roda build nem testes, não altera o lock e não
  instala pacote do sistema.

### Arquivos desta base, um a um

#### `.env`

**O que é:** as suas variáveis: token, nome, pasta do projeto, agentes e porta. **Não confunda** com o `.env`
do projeto, que tem as chaves do sistema.

**Quem lê:** o Docker, ao subir o container. Mudou? Só vale depois de
[aplicar](#como-aplicar-a-mudança). O `./apply.sh` o cria a partir do `.env.example`, que é só o modelo.

**Cuidado:** tem o seu token. Não mande para ninguém. O Git o ignora. Cada linha está explicada em
[Variáveis do `.env`](#variáveis-do-env).

#### `docker-compose.yml`

**O que é:** a descrição do container do Orca, igual para todos os devs. Diz qual imagem usar, em qual porta o
servidor atende, quais pastas o container enxerga e qual comando liga o servidor.

**Quem lê:** o Docker, a cada `docker compose up`. Os valores pessoais, como o token, vêm do `.env`.

**Quando mudar:** nunca, no uso normal. O que é só seu vai no `docker-compose.override.yml`.

#### `docker-compose.override.yml`

**O que é:** os **seus acréscimos** ao `docker-compose.yml`. *Override* quer dizer "por cima": ao ligar o container, o
Docker lê o primeiro arquivo e soma o que está neste. Assim você configura a sua máquina sem mexer no arquivo do time.

**Quem cria:** você, na pasta da base, só quando precisar. Ele não vem pronto, e o Git o ignora. Sem ele, a base
funciona com o projeto que você usou na instalação.

**Para que serve:**

| Você quer | Acrescente | Passo a passo |
|---|---|---|
| Usar mais um projeto | Uma linha em `volumes` | [Mostrar a pasta ao container](#passo-3-mostrar-a-pasta-ao-container) |
| Que um MCP acesse o banco ou outro serviço da sua máquina | `network_mode`, `ports` e `command` | [Liberar a rede](#mcp-que-acessa-um-serviço-da-sua-máquina) |

Exemplo com as duas coisas:

```yaml
services:
  orca:
    network_mode: host
    ports: !reset []
    command: orca-ide serve --port ${ORCA_PORT:-6768} --bind 127.0.0.1 --pairing-address 127.0.0.1
    volumes:
      - /home/voce/projetos/outro:/home/voce/projetos/outro
```

| Linha | O que faz |
|---|---|
| `services:` e `orca:` | Dizem que os acréscimos são para o container do Orca. Sempre iguais |
| `network_mode: host` | O container passa a usar a rede da sua máquina e alcança o que atende em `127.0.0.1` |
| `ports: !reset []` | Apaga a lista de portas do arquivo do time, que não vale nesse modo de rede |
| `command:` | Liga o servidor do Orca aceitando conexão só da sua máquina. Copie sem mudar |
| `volumes:` | As pastas que o container enxerga, uma por linha |
| `- /pasta:/pasta` | À esquerda do `:`, a pasta na sua máquina; à direita, o mesmo caminho dentro do container. **As duas são iguais** |

**Cuidados:**

- O alinhamento importa: use espaços, nunca tab.
- As linhas de rede andam juntas: ou as três, ou nenhuma.
- Depois de salvar, confira e aplique. O primeiro comando não mostra nada se o arquivo está certo:

```bash
docker compose config --quiet
docker compose up -d --wait
```

#### `Dockerfile`

**O que é:** a lista do que já vem instalado no container, igual para todos: Node, Git, `gh`, `jq`,
`ripgrep`, `cmake`, o suporte a `.venv` do Python, o `mise`, o servidor do Orca e os agentes do `AGENTS`.

**Quando mudar:** se um projeto precisa de um pacote do sistema. Acrescente o nome à linha do
`apt-get install`. Aqui entrou o `ffmpeg`:

```dockerfile
  && apt-get install -y --no-install-recommends cmake ffmpeg gh jq python3-venv ripgrep \
```

**Não use para** dependência de projeto, como um pacote do npm: ela vai no `package.json`.

#### `CLAUDE.md` desta base

**O que é:** as regras que valem em todos os projetos: idioma, tamanho da mudança, nome da branch, quando
fazer commit e o que nunca fazer. O agente o lê no início de cada conversa, junto com o do projeto.

**Quando mudar:** para uma regra de **todo o time**. Regra de um projeto vai no `CLAUDE.md` dele, e
preferência só sua, em [`home/.claude/rules/`](#homeclauderules).

#### `skills/`

**O que é:** os dois fluxos que vêm com a base:

| Skill | O que faz |
|---|---|
| `/feature` | Um pedido, do início ao PR: prepara a branch, implementa, testa, envia e abre o PR |
| `/master` | Divide um pedido grande, abre um agente por parte, cada um na sua worktree, e confere os PRs |

As duas continuam ligadas quando você usa a [sua pasta de skills](#suas-skills).

#### `home/.claude/settings.json` e `agents/claude-settings.json`

**O que são:** o que o Claude pode fazer sem perguntar e o que é bloqueado. O segundo é o modelo do time. O
`./apply.sh` o copia para o primeiro **só na instalação**: mudar o modelo depois não altera o seu.

| Campo | O que faz |
|---|---|
| `defaultMode: auto` | O Claude decide sozinho o que é seguro e pergunta quando há risco |
| `disableBypassPermissionsMode` | Impede ligar o modo sem nenhuma permissão |
| `allow` | Libera sem perguntar. Já vem com enviar a própria branch e abrir PR |
| `deny` | Bloqueia sempre. Já vem com o merge e o push forçado |

Acrescente linhas às listas que já existem, sem apagar as outras. O `*` vale por qualquer texto:

```json
{
  "permissions": {
    "allow": ["Bash(npm test *)"],
    "deny": ["Bash(npm publish *)"]
  }
}
```

#### `home/.claude/rules/`

**O que é:** as suas preferências, em arquivos de texto. Só o Claude da sua base lê, no início de cada conversa.

| Exemplo | Para |
|---|---|
| `pr.md` | [Abrir PR como rascunho e escolher o revisor](#os-prs-de-cada-dev) |
| `rodar-local.md` | [Receber o comando pronto para testar](#rodar-o-projeto-e-testar) |

**Quando mudar:** quando a preferência é só sua. Se vale para todos, coloque no `CLAUDE.md`.

#### `agents/`

**O que é:** como instalar cada agente e as permissões dele.

| Arquivo | O que faz |
|---|---|
| `claude.sh`, `codex.sh`, `opencode.sh` | Instalam o agente, se o nome dele está no `AGENTS` |
| `codex/config.toml` | Como o Codex pede permissão e quais regras lê |
| `codex/requirements.toml` | O que ele nunca pode fazer: merge e push forçado |
| `opencode/opencode.json` | O mesmo, para o OpenCode |

#### `mcp/`

**O que é:** a pasta dos MCPs que você cria, uma pasta para cada. O container a enxerga em `/opt/mcp`, só para
leitura. Colocar o programa ali não basta: [cadastre-o](#criar-um-mcp).

#### `home/`

**O que é:** a pasta pessoal do container. Guarda o login do Claude, as worktrees, as conversas e as
linguagens baixadas. Por isso nada se perde ao recriar o container.

**Cuidado:** apagá-la apaga também as worktrees e o trabalho que ainda não foi enviado ao GitHub.

#### Os que você não precisa editar

| Arquivo | O que faz | Quando roda |
|---|---|---|
| `install.sh` | Confere os programas necessários e instala o Orca IDE | Você, uma vez |
| `apply.sh` | Cria o `orca.yaml` e o `.worktreeinclude` no projeto, e o `.env` desta base. Nunca altera o que já existe | Você, uma vez por projeto |
| `template/` | Os modelos que o `apply.sh` copia | Não roda |
| `start.sh` | Liga as skills e leva as regras aos outros agentes | Sozinho, sempre que o container liga |
| `install-deps.sh` | O [`install-deps`](#o-que-o-install-deps-instala-e-verifica) | Sozinho, em cada worktree nova |
| `tests/` | Testes desta base | Só para quem altera a base |
| `.env.example` | O modelo do `.env`, sem senha. O `apply.sh` copia dele | Não roda |
| `.gitignore` | Impede que o `.env`, a pasta `home/` e o `docker-compose.override.yml` vão para o Git | Não roda |
| `.dockerignore` | Diz ao Docker quais arquivos entram na imagem, para o seu token ficar de fora | Não roda |

### Variáveis do `.env`

Exemplo preenchido:

```bash
PROJECT_DIR=/home/voce/projetos/meu-projeto
ORCA_HOME=/home/voce/projetos/orca-base/home
SKILLS_DIR=/home/voce/projetos/skills
MCP_DIR=
AGENTS=claude
NODE_VERSION=24
ORCA_PORT=6768
HOST_UID=1000
HOST_GID=1000
GIT_USER_NAME=Maria Silva
GIT_USER_EMAIL=maria@exemplo.com
GH_TOKEN=github_pat_cole_o_seu_aqui
```

| Variável | Objetivo |
|---|---|
| `GH_TOKEN` | Seu token do GitHub |
| `GIT_USER_NAME`, `GIT_USER_EMAIL` | Autor dos commits |
| `PROJECT_DIR` | Primeiro projeto |
| `AGENTS` | Agentes instalados, separados por espaço |
| `SKILLS_DIR` | Pasta com skills suas ou do time. Opcional |
| `MCP_DIR` | Pasta com os seus MCPs. Vazio usa `mcp/`, desta base |
| `ORCA_PORT` | Porta do servidor, só nesta máquina |
| `NODE_VERSION` | Node de quem não declara versão |
| `ORCA_HOME` | Onde ficam logins, worktrees e linguagens baixadas |
| `HOST_UID`, `HOST_GID` | Seu usuário, para os arquivos ficarem no seu nome |

### Como aplicar a mudança

| Mudou | Rode |
|---|---|
| `AGENTS`, `NODE_VERSION`, `Dockerfile` ou `agents/` | `docker compose up -d --build --wait` |
| O resto do `.env`, como o `GH_TOKEN`, ou o `docker-compose.override.yml` | `docker compose up -d --wait` |
| `CLAUDE.md` ou `skills/` desta base | `docker compose up -d --force-recreate --wait` |
| `home/.claude/settings.json`, `home/.claude/rules/` ou cadastro de MCP | Nada: vale para as conversas novas |

Os três primeiros recriam o container e interrompem os agentes que estiverem trabalhando.

### Suas skills

Uma skill é um passo a passo que o agente segue. Para usar uma coleção pronta, baixe-a:

```bash
git clone https://github.com/vitortrack/skills.git ~/projetos/skills
```

Depois, na pasta da base, aponte o `.env` para ela e aplique:

```bash
sed -i "s#^SKILLS_DIR=.*#SKILLS_DIR=$HOME/projetos/skills#" .env
docker compose up -d --wait
```

Cada pasta com um `SKILL.md` vira uma skill. Para aparecer uma nova, rode `docker compose restart`.

Para criar a sua, faça na pasta do `SKILLS_DIR` uma pasta com o nome dela e, dentro, o `SKILL.md`.
Exemplo em `~/projetos/skills/resumir-card/SKILL.md`, que você chama com `/resumir-card`:

```markdown
---
name: resumir-card
description: Resume um card em linguagem simples. Use em "resume o card" ou "o que esse card pede?".
---

1. Leia o texto do card.
2. Responda em até cinco linhas: o problema, o que muda e como conferir.
3. Não altere nenhum arquivo.
```

## Adicionar um projeto

Siga este roteiro a cada projeto novo. Você faz tudo na sua máquina, sem alterar o repositório desta base e sem
cloná-la de novo: um container só atende todos os projetos.

**Você precisa de:**

- a base [instalada](#instalar) e o container ligado;
- acesso de escrita ao repositório do projeto no GitHub;
- os valores do `.env` do projeto, que você pede a quem já trabalha nele.

**Quais passos fazer:**

| Sua situação | Passos |
|---|---|
| O projeto ainda não tem `orca.yaml` na branch base | Todos |
| Alguém do time já configurou o projeto | 1 a 6 e 10 |
| É o projeto que você usou na [instalação](#instalar), e o `apply.sh` disse `criado` | 2 e 7 a 10 |

Os passos 7 a 9 são feitos **uma vez por projeto**, por qualquer dev, e chegam ao time por PR. Os outros, cada dev
faz na sua máquina.

### Preencha uma vez e copie o resto

Troque os três valores pelos do seu projeto e cole no terminal. A última linha leva você à pasta da base:

```bash
PROJETO=~/projetos/outro
REPOSITORIO=sua-organizacao/outro
BRANCH_BASE=main
cd ~/projetos/orca-base
```

| Nome | O que é |
|---|---|
| `PROJETO` | A pasta do projeto na sua máquina, sem aspas |
| `REPOSITORIO` | O nome no GitHub, com a organização |
| `BRANCH_BASE` | A branch que recebe os PRs do projeto, como `main`, `develop` ou `staging`. Sem `origin/` |

Os comandos dos próximos passos usam esses valores: **é só copiar e colar, sem editar**. Confira antes:

```bash
echo "$PROJETO | $REPOSITORIO | $BRANCH_BASE"
```

**Fechou o terminal?** Cole esse primeiro bloco de novo, porque os valores se perdem.

### Passo 1: baixar o projeto

Se ele já está na sua máquina, pule este comando, vá para a branch base na pasta dele e rode `git pull`:

```bash
git clone "https://github.com/$REPOSITORIO.git" "$PROJETO"
```

Se pedir usuário e senha, a senha é o token, como em [Baixar](#2-baixar). Se você já usa chave SSH, clone como está
acostumado.

Depois, crie o `.env` do projeto, se ele usa um. Quase sempre há um modelo. Se o `.env` já
existe, o primeiro comando não muda nada:

```bash
[ -e "$PROJETO/.env" ] || cp "$PROJETO/.env.example" "$PROJETO/.env"
nano "$PROJETO/.env"
```

O conteúdo é parecido com este. Peça os valores a quem já trabalha no projeto:

```bash
DATABASE_URL=postgresql://usuario:senha@localhost:5432/banco
API_URL=http://localhost:3000
```

Se o projeto tem mais de um, como `api/.env` e `web/.env`, crie todos. Use valores de
desenvolvimento: os agentes conseguem ler esses arquivos.

### Passo 2: conhecer o projeto

Anote as respostas. Você vai usá-las nos passos 7 e 8:

| Pergunta | Onde olhar |
|---|---|
| Qual branch recebe os PRs? | Os últimos PRs mesclados no GitHub |
| Qual linguagem e versão? | `.nvmrc`, `.tool-versions`, `.ruby-version` ou o `Dockerfile` do projeto |
| Há um comando depois de instalar, como gerar código? | O README do projeto e os `scripts` do `package.json` |
| Precisa de um pacote do sistema? | As linhas `apt-get` ou `apk` do `Dockerfile` do projeto |
| Como rodar os testes? | O README do projeto ou os arquivos em `.github/workflows` |

**Precisa de um pacote do sistema?** Ele entra no [`Dockerfile`](#dockerfile) desta base. É o único caso em que você
mexe nela: teste na sua cópia e leve por PR.

### Passo 3: mostrar a pasta ao container

O container só enxerga as pastas que você listar no `docker-compose.override.yml`. Ele é só seu e não vai para o
Git. Veja [o que cada linha dele faz](#docker-composeoverrideyml). Confira se você já tem um:

```bash
ls docker-compose.override.yml
```

**Se não existe**, este comando o cria pronto. Se já existe, ele não muda nada:

```bash
[ -e docker-compose.override.yml ] || cat > docker-compose.override.yml <<FIM
services:
  orca:
    volumes:
      - $PROJETO:$PROJETO
FIM
```

**Se já existe**, gere só a linha que falta:

```bash
echo "      - $PROJETO:$PROJETO"
```

Copie o resultado, com os espaços, e cole no fim da lista `volumes`, com `nano docker-compose.override.yml`. Com dois
projetos, fica assim:

```yaml
services:
  orca:
    volumes:
      - /home/voce/projetos/outro:/home/voce/projetos/outro
      - /home/voce/projetos/mais-um:/home/voce/projetos/mais-um
```

Não inclua o projeto que você usou na instalação: ele já está no `.env` desta base.

### Passo 4: aplicar

**Espere os agentes terminarem:** este passo recria o container e interrompe quem estiver
trabalhando. Login, worktrees e projetos já cadastrados continuam salvos.

```bash
docker compose up -d --wait
docker compose exec orca ls "$PROJETO"
```

**Deu certo quando** aparecem os arquivos do projeto.

- **Deu erro:** falta a linha do passo 3, ou os espaços dela estão errados.
- **Veio vazio:** o caminho está errado, e o Docker criou uma pasta vazia com aquele nome. Corrija o
  arquivo, repita este passo e apague a pasta vazia com `sudo rmdir <caminho errado>`.

### Passo 5: cadastrar no Orca

O primeiro comando inclui o projeto, o segundo define a branch base e o terceiro mostra a lista:

```bash
docker compose exec orca orca-ide repo add --path "$PROJETO"
docker compose exec orca orca-ide repo set-base-ref --repo "path:$PROJETO" --ref "origin/$BRANCH_BASE"
docker compose exec orca orca-ide repo list
```

**Deu certo quando** a lista mostra todos os projetos, e o novo aparece na barra lateral do Orca IDE. Se der erro, veja
[Cadastrar o projeto](#5-cadastrar-o-projeto).

### Passo 6: conferir o token

O agente precisa que o seu token do GitHub acesse este repositório:

```bash
docker compose exec orca gh pr list -R "$REPOSITORIO"
```

**Deu certo quando** lista os PRs, ou não mostra nada porque não há nenhum. Se der `Could not resolve to a Repository`:

| Seu token começa com | O que fazer |
|---|---|
| `ghp_` (clássico) | Confira o nome em `REPOSITORIO` e se a sua conta tem acesso a ele |
| `github_pat_` (limitado) | Abra-o em <https://github.com/settings/personal-access-tokens>, inclua o repositório em **Repository access** e salve. O valor não muda, mas a organização pode pedir nova aprovação |

### Passo 7: criar os arquivos do Orca no projeto

**Já está pronto?** Este comando mostra se alguém do time já fez isso:

```bash
git -C "$PROJETO" fetch origin
git -C "$PROJETO" ls-tree --name-only "origin/$BRANCH_BASE" orca.yaml .worktreeinclude
```

- **Mostrou os dois nomes:** está pronto. Atualize a sua pasta com `git -C "$PROJETO" pull` e vá ao
  [passo 10](#passo-10-testar).
- **Não mostrou nada:** continue.

São dois arquivos, e eles entram no projeto **por PR, como qualquer mudança**. Nada é enviado direto para a branch
base:

| Arquivo | Para que serve |
|---|---|
| [`orca.yaml`](#orcayaml) | Diz o que instalar em cada worktree nova |
| [`.worktreeinclude`](#worktreeinclude) | Diz o que copiar da sua pasta principal, como o `.env` |

**1. Crie uma branch só para isso**, a partir da branch base:

```bash
git -C "$PROJETO" switch -c prepara-orca --no-track "origin/$BRANCH_BASE"
```

**2. Crie os dois arquivos.** Deve aparecer `criado` ou `mantido` para cada um. O aviso
`Outro projeto já está no .env` é esperado:

```bash
./apply.sh "$PROJETO"
```

**3. Ajuste, só se precisar.** Na maioria dos projetos, não precisa:

| Se o projeto | Faça |
|---|---|
| Usa outra versão do Node, ou outra linguagem | Declare a versão, como em [Ajuste por linguagem](#ajuste-por-linguagem) |
| Precisa de mais um comando depois de instalar | Acrescente-o no fim do script do `orca.yaml`. Veja o [exemplo](#orcayaml) |
| Tem outro arquivo de configuração que o Git ignora | Acrescente o caminho no `.worktreeinclude` |

### Passo 8: escrever as regras do projeto

O agente lê o `CLAUDE.md` da raiz do projeto antes de trabalhar, e ele vale mais que o desta base. Quanto mais
claro, menos você corrige depois.

```bash
nano "$PROJETO/CLAUDE.md"
```

Se o projeto já tem um, confira se ele responde a estes pontos. Se não tem, use este modelo e troque o conteúdo:

```markdown
# Nome do projeto

O que o sistema faz, em duas ou três linhas.

## Comandos

- Testes: `npm test`
- Tipos: `npx tsc --noEmit`

## Regras

- Onde fica cada coisa e o que não pode ser alterado.
- O que depende de banco ou serviço externo e não roda na worktree.

## Pull requests

- Base: `main`
- Título: `#Card-XXX - Descrição curta`
- Descrição: o que mudou, como testar e o que ficou de fora
```

### Passo 9: enviar por PR

**1. Confira a branch.** Precisa aparecer `prepara-orca`. Se aparecer outra, volte ao passo 7:

```bash
git -C "$PROJETO" branch --show-current
```

**2. Escolha o que vai no PR:**

```bash
git -C "$PROJETO" add orca.yaml .worktreeinclude
```

Criou ou mudou o `CLAUDE.md` ou um arquivo de versão? Inclua cada um, por exemplo:

```bash
git -C "$PROJETO" add CLAUDE.md
```

**3. Salve e envie a branch.** O nome dela está no comando, então nada vai para a branch base:

```bash
git -C "$PROJETO" commit -m "Prepara o projeto para o Orca"
git -C "$PROJETO" push -u origin prepara-orca
```

**4. Abra o PR.** O comando mostra o link dele:

```bash
docker compose exec orca gh pr create -R "$REPOSITORIO" --base "$BRANCH_BASE" --head prepara-orca \
  --title "Prepara o projeto para o Orca" \
  --body "Instala as dependências e copia o .env em cada worktree nova. Não altera o sistema."
```

Se o time tem um padrão de título, troque o texto. Alguém revisa e faz o merge no GitHub.

**5. Depois do merge, atualize a sua pasta principal.** Cada dev do time roda isto uma vez. Sem isso, as worktrees
nascem sem o `.env`:

```bash
git -C "$PROJETO" switch "$BRANCH_BASE"
git -C "$PROJETO" pull
```

### Passo 10: testar

1. No Orca IDE, clique no **+** do projeto e crie uma worktree chamada `teste-orca`, em
   `orca-base` e a partir da branch base.
2. Se o Orca perguntar sobre [o script de configuração](#o-script-de-configuração), escolha **Sempre
   confiar**.
3. Espere a instalação e envie no chat:

   ```
   Sem alterar nada: diga em qual pasta e branch você está, quais regras do projeto você leu e qual
   versão da linguagem está em uso. Depois rode os testes e resuma o que falhou e por quê.
   ```

**Deu certo quando** a pasta fica em `home/orca/workspaces/`, a branch é `teste-orca`, as regras e a versão são as
do projeto, e os testes rodam.

| Se algo falhar | O que fazer |
|---|---|
| Faltam dependências | O PR do passo 9 ainda não teve merge, ou a configuração estava desligada ao criar a worktree |
| Versão errada da linguagem | Declare-a em um arquivo de versão e leve por PR. Veja [Ajuste por linguagem](#ajuste-por-linguagem) |
| Falta uma variável | O `.env` não existe na sua pasta principal, ou faltou o `git pull` do passo 9 |
| Falta um arquivo gerado | Inclua o comando que o gera no `orca.yaml` e leve por PR |
| O teste tenta acessar o banco | O container não o enxerga. Veja [como liberar](#mcp-que-acessa-um-serviço-da-sua-máquina), ou rode esse teste na sua máquina |
| O mesmo teste já falha na branch base | É do projeto, não da base |

Pode apagar a worktree e começar a [usar](#usar).

### Testar sem mexer no repositório

Quer experimentar antes, ou o time ainda não usa o Orca? Pule os passos 7 a 9 e configure só para você:

1. No Orca IDE, abra **Configurações**, escolha o projeto e procure **Script de Configuração**.
2. Clique em **Adicionar script local**, cole e troque o caminho pelo da sua pasta:

   ```bash
   cp /home/voce/projetos/outro/.env .env
   install-deps
   ```

   Se o projeto não usa `.env`, deixe só `install-deps`.
3. Faça o [passo 10](#passo-10-testar).

### Ajuste por linguagem

Os arquivos de versão ficam na raiz do projeto. Se ele já tem um, não precisa criar. O nome começa com
ponto, e o conteúdo é só o que está na tabela. Troque a versão e rode **só o comando do seu caso**.

Projeto Node:

```bash
echo "18.20.8" > "$PROJETO/.nvmrc"
```

Outra linguagem, como Python:

```bash
echo "python 3.12" > "$PROJETO/.tool-versions"
```

O `$PROJETO` é a pasta do projeto, [definida no início](#preencha-uma-vez-e-copie-o-resto).

| Projeto | Declare a versão em | O `install-deps` instala |
|---|---|---|
| Node 24 | Não precisa | Os pacotes |
| Node de outra versão | `.nvmrc`: `18.20.8` | A versão e os pacotes |
| Python | `.tool-versions`: `python 3.12` | A versão e o `requirements.txt`, em um `.venv` na mesma pasta |
| Ruby | `.ruby-version`: `3.1.3` | A versão e o `Gemfile`. A primeira vez pode demorar |
| Go | `.tool-versions`: `go 1.26.2` | A versão. Os pacotes vêm no primeiro `go build` |
| Java | `.tool-versions`: `java temurin-21` e, na outra linha, `maven 3.9` | A versão. Os pacotes vêm no primeiro `mvn` |
| Android | Não atendido: falta o SDK na imagem | |

Se o projeto precisa de mais um comando, como gerar código, veja o exemplo em [`orca.yaml`](#orcayaml).

**Detalhes, se precisar**

- **Node:** o `install-deps` escolhe pelo arquivo de lock, que fixa a versão de cada pacote: `yarn.lock` usa yarn,
  `package-lock.json` usa `npm ci`, e só `bun.lock` usa bun. Sem nenhum lock, usa `npm install`.
- **Lock que não bate com o `package.json`:** o `install-deps` avisa e instala mesmo assim, sem
  alterar o lock. O certo é atualizar o lock por PR.
- **Submódulos** são baixados sozinhos. O seu token precisa acessar os repositórios deles.
- **Go, Java e Python sem mexer no projeto:** defina uma versão padrão para o seu container. Fica
  salva em `home/`, e o `.tool-versions` do projeto, se existir, vence:

  ```bash
  docker compose exec orca mise use -g go@1.26 java@temurin-21 maven@3.9 python@3.12
  ```

- **Angular antigo, com `node-sass`:** declare uma versão antiga no `.nvmrc`, como `12.22.12`.
- **Dois arquivos de versão que discordam:** vale o `.tool-versions`.
- **asdf e mise na máquina do dev** também leem o `.tool-versions` e vão pedir essa versão.
- **Pacote do sistema**, como o `ffmpeg`: inclua no `apt-get install` do `Dockerfile`.

### No dia a dia

- Confira o projeto e a branch de origem ao criar cada worktree: a branch base muda de um projeto
  para outro.
- Worktrees de projetos diferentes trabalham ao mesmo tempo.
- Se um card envolve dois projetos, crie uma worktree e um PR em cada.

### Remover um projeto

1. Apague as worktrees dele no Orca IDE, depois de enviar o que quiser guardar.
2. Diga qual é a pasta e esconda o projeto da barra lateral:

   ```bash
   PROJETO=~/projetos/outro
   docker compose exec orca orca-ide repo hide --repo "path:$PROJETO"
   ```

3. Apague a linha dele no `docker-compose.override.yml` e rode `docker compose up -d --wait`.

A pasta do projeto na sua máquina não é apagada.

## Agentes

| Agente | Nome em `AGENTS` | Login | Situação |
|---|---|---|---|
| Claude Code | `claude` | `docker compose exec orca claude` | Em uso |
| Codex | `codex` | `docker compose exec orca codex login --device-auth` | Falta testar uma tarefa inteira |
| OpenCode | `opencode` | `docker compose exec orca opencode auth login` | Falta testar uma tarefa inteira |

Todos recebem as mesmas regras e skills. Os [MCPs](#mcps) são cadastrados em cada agente.

### Ligar outro agente

1. No `.env`, separe os nomes por espaço, sem aspas: `AGENTS=claude codex`.
2. Rode `docker compose up -d --build --wait`.
3. Faça o login pelo comando da tabela.
4. Confira com `docker compose exec orca orca-ide agent installed`.
5. Escolha em **Agente** ao criar a worktree.

### Escolher por cenário

| Cenário | Como configurar |
|---|---|
| Escolher a cada card | Campo **Agente**, ao criar a worktree |
| Um projeto usa outro agente no `/master` | No `CLAUDE.md` do projeto: "Implementação: `codex`" |
| Um implementa e outro revisa | `/master Implemente o Card-1180 com o codex e revise você mesmo` |
| Um projeto com outra conta ou outro token | Uma segunda base, como abaixo |

### Conta ou token separados

Use uma segunda base, com login, token e worktrees próprios:

```bash
git clone https://github.com/vitortrack/orca-base.git ~/projetos/orca-cliente
cd ~/projetos/orca-cliente
./apply.sh ~/projetos/projeto-do-cliente
printf '\nCOMPOSE_PROJECT_NAME=orca-cliente\n' >> .env
sed -i 's/^ORCA_PORT=.*/ORCA_PORT=6769/' .env
```

As duas últimas linhas dão a ela outro nome e outra porta, para não conflitar com a primeira. Depois siga
[Instalar](#instalar), nesta pasta: o passo 1, para o token da outra conta, e do 3 em diante. No Orca IDE,
dê ao servidor o nome `orca-cliente`.

### Permissões

O Orca abre os agentes pedindo acesso total, e a base recusa. O push da própria branch e a
abertura de PR são liberados; `gh pr merge` e push forçado, bloqueados. Isso vale só no
container: uma worktree em **Linux local** segue as permissões da sua máquina.

O isolamento próprio do Codex (*sandbox*) não funciona no Docker. Cada comando passa por revisão automática, e ele
tende a ser mais lento.

### Acrescentar um agente que não está na tabela

Crie `agents/<nome>.sh` com o comando de instalação e a configuração que recusa o modo sem
permissão, como em `agents/codex.sh`, e inclua o nome em `AGENTS`. O Orca precisa conhecê-lo:
veja em **Configurações → Agentes**.

## MCPs

MCP é um programa que dá ferramentas ao agente, como consultar um banco. **Não é necessário para usar
a base:** se não precisa, pule esta seção.

Os MCPs que você já usa na sua máquina não aparecem no container: cadastre lá os que quiser. O cadastro é feito
uma vez, fica salvo e vale para todos os projetos.

| MCP | Como ligar |
|---|---|
| Criado por você | Coloque na pasta de MCPs e cadastre, como abaixo |
| De um projeto só | No `.mcp.json`, na raiz do projeto |
| Conectores da sua conta Claude | Já aparecem. Para desligar, use `/mcp` no Claude do container |

### Criar um MCP

Cada MCP é uma pasta dentro de `mcp/`, nesta base. Se você já tem uma pasta com os seus, aponte
`MCP_DIR` para ela no `.env` e rode `docker compose up -d --wait`. No container, ela sempre aparece como
`/opt/mcp`, só para leitura.

O exemplo cria o `meu-mcp`, com uma ferramenta que soma. Se o seu MCP já existe, vá ao item 3.

1. Crie a pasta e instale as dependências. Não precisa ter Node na máquina:

   ```bash
   mkdir mcp/meu-mcp
   docker run --rm --entrypoint sh -v "$PWD/mcp/meu-mcp":/w -w /w orca-base-orca \
     -c 'npm init -y && npm install @modelcontextprotocol/sdk zod'
   ```

2. Crie o arquivo `mcp/meu-mcp/server.mjs`:

   ```js
   import { McpServer } from "@modelcontextprotocol/sdk/server/mcp.js";
   import { StdioServerTransport } from "@modelcontextprotocol/sdk/server/stdio.js";
   import { z } from "zod";

   const server = new McpServer({ name: "meu-mcp", version: "1.0.0" });

   server.registerTool(
     "somar",
     { description: "Soma dois números", inputSchema: { a: z.number(), b: z.number() } },
     async ({ a, b }) => ({ content: [{ type: "text", text: String(a + b) }] }),
   );

   await server.connect(new StdioServerTransport());
   ```

3. Cadastre e confira:

   ```bash
   docker compose exec orca claude mcp add -s user meu-mcp -- node /opt/mcp/meu-mcp/server.mjs
   docker compose exec orca claude mcp list
   ```

   **Deu certo quando** a lista mostra `meu-mcp` com `Connected`. Se mostrar `Not checked`, rode
   `docker compose exec orca claude`, confirme que confia na pasta, saia com `/exit` e repita.

4. Abra um chat **novo** no Orca IDE e peça: `Use o meu-mcp para somar 2 e 3`.

| Para | Rode com `docker compose exec orca` na frente |
|---|---|
| Passar uma variável, sempre depois do nome | `claude mcp add -s user meu-mcp -e NOME=valor -- node /opt/mcp/meu-mcp/server.mjs` |
| Remover | `claude mcp remove -s user meu-mcp` |
| Cadastrar no Codex | `codex mcp add meu-mcp -- node /opt/mcp/meu-mcp/server.mjs` |

### MCP que acessa um serviço da sua máquina

O container não enxerga o que atende em `127.0.0.1` na sua máquina, como um banco local. Se o seu MCP
precisa disso, acrescente ao `docker-compose.override.yml` as três linhas abaixo de `orca:`:

```yaml
services:
  orca:
    network_mode: host
    ports: !reset []
    command: orca-ide serve --port ${ORCA_PORT:-6768} --bind 127.0.0.1 --pairing-address 127.0.0.1
```

Se o arquivo já tem `volumes`, deixe-o como está, no mesmo alinhamento das três linhas. Depois rode
`docker compose up -d --wait`.

Antes de liberar, saiba que:

- os agentes passam a alcançar **tudo** o que atende na sua máquina, não só esse serviço;
- eles conseguem ler a pasta de MCPs, inclusive um `.env` que esteja nela. Use só credencial **local**, nunca a
  de um servidor.

**Consultar ou também alterar?** Quem decide é a credencial que você dá ao MCP:

| Você quer que o agente | Dê ao MCP |
|---|---|
| Só consulte | Um usuário do banco que só lê. É o mais seguro |
| Consulte, crie e altere dados | Um usuário com escrita, só no banco da sua máquina |

Com escrita, o agente grava de verdade, no mesmo banco que o seu projeto usa. Faça uma cópia antes, se os
dados forem difíceis de refazer.

## O que muda na sua máquina

Node, Claude, Codex, `gh`, skills, MCPs e containers que você já tem continuam iguais. O container
usa os dele, com login e configuração próprios em `home/`. Só isto muda:

- **Aplicativo:** `~/.local/opt/orca-ide` e um atalho no menu. Se você já tem o Orca IDE, pule o
  `install.sh`.
- **Projeto:** os dois arquivos do `apply.sh`. Quem não usa o Orca pode ignorá-los.
- **Git:** as branches dos agentes aparecem no seu projeto. A que está aberta em uma worktree
  não abre também na sua pasta.
- **Claude:** o Orca IDE pode acrescentar comandos automáticos (*hooks*) ao `~/.claude/settings.json`. O `install.sh`
  guarda antes uma cópia em `settings.json.before-orca`.

Para desinstalar, apague `~/.local/opt/orca-ide` e
`~/.local/share/applications/orca-ide.desktop`.

## Problemas comuns

| O que aparece | O que fazer |
|---|---|
| `no configuration file provided` | Você está fora da pasta da base. Rode `cd ~/projetos/orca-base` |
| `Could not read Orca runtime metadata` ou `Orca isn't running` | O servidor ainda está ligando. Rode `docker compose up -d --wait` e repita |
| `could not read Username` ou `Authentication failed` no `git clone` | O Git precisa do seu usuário e do token no lugar da senha. Veja [Baixar](#2-baixar) |
| `Author identity unknown` no `git commit` | Diga quem você é, como em [Instalar](#instalar) |
| `service "orca" is not running` | O container está desligado. Rode `docker compose up -d --wait` |
| `rode ./apply.sh /caminho/do/projeto` | Falta o `.env`. Volte ao passo [Baixar](#2-baixar) |
| `Could not resolve to a Repository` | O token não enxerga o repositório. No limitado, confira o dono, o repositório escolhido e a aprovação. No clássico, confira o nome e se a sua conta tem acesso |
| O push ou o PR é negado | No limitado, *Contents* e *Pull requests* precisam de *Read and write*. No clássico, o escopo `repo` |
| A organização não aparece em *Resource owner* | Você não é membro, ou ela bloqueia esse tipo de token. Fale com um administrador |
| "Não foi possível pesquisar em GitHub" ao criar worktree | Não impede nada. Use o texto como nome |
| Worktree sem dependências | O `orca.yaml` não está na branch base, ou a configuração estava desligada. Rode `install-deps` nela |
| `install-deps: command not found` | A worktree está em **Linux local**, ou a imagem é antiga: `docker compose up -d --build --wait` |
| A worktree foi criada, mas o agente não começou | O script do [`orca.yaml`](#orcayaml) falhou. Leia o erro no terminal dela, corrija, rode `install-deps` e abra o agente |
| O `.env` não veio para a worktree | A sua pasta principal está desatualizada: rode `git pull` nela, na branch base. Se continuar, o `.env` não existe lá, não está no `.gitignore` ou falta no [`.worktreeinclude`](#worktreeinclude) |
| Aviso de que a instalação pelo lock falhou | As dependências foram instaladas. Rode `npm install` e leve o lock por PR |
| O build falha com `ECONNREFUSED 127.0.0.1` | Rode `NODE_OPTIONS=--dns-result-order=ipv4first npm run build` |
| O build reclama de variável ausente | Falta o `.env` do projeto na sua pasta principal. Crie-o e abra uma worktree nova |
| `port is already allocated` | Troque `ORCA_PORT` no `.env`, suba e conecte com o endereço novo |
| O `.env` não faz efeito | Rode `docker compose up -d --wait` depois de salvar. Se continuar, há uma variável de mesmo nome no seu terminal, que vence: rode `unset NOME_DA_VARIAVEL` |
| O Orca IDE não abre e fala em FUSE | `APPIMAGE_EXTRACT_AND_RUN=1 ~/.local/opt/orca-ide/orca-linux.AppImage` |
| O MCP não aparece no chat | Abra um chat novo e confira com `docker compose exec orca claude mcp list` |
| O MCP dá erro de conexão com `127.0.0.1` | [Libere a rede da máquina](#mcp-que-acessa-um-serviço-da-sua-máquina) |
| O servidor aparece desconectado | `docker compose up -d --wait` e veja `docker compose logs orca` |

## Cuidados

- **Use sempre uma worktree.** O item da branch base, na barra lateral, é a sua pasta principal.
- **Proteja a branch base no GitHub**, exigindo PR. Os bloqueios daqui evitam engano, mas não são
  garantia.
- **Os agentes leem os `.env`**, desta base e do projeto, e têm acesso à internet. Não deixe
  credencial de produção neles e nunca os mande para o Git.
- **Banco local:** os agentes não o acessam, a menos que você
  [libere a rede da máquina](#mcp-que-acessa-um-serviço-da-sua-máquina). O Docker da máquina nunca é
  acessível. Testes que dependem de algo que o agente não alcança ficam para você rodar.
- **Disco:** uma worktree com dependências pode passar de 1 GB. Apague depois do merge.

Para testar a própria base: `tests/apply.test.sh`.
