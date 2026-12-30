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

1. [Instalar](#instalar), uma vez por dev
2. [Usar](#usar), a cada card
3. [Arquivos configuráveis](#arquivos-configuráveis)
4. [Preparar um projeto](#preparar-um-projeto), uma vez por projeto
5. [Mais de um projeto](#mais-de-um-projeto)
6. [Agentes](#agentes)
7. [MCPs](#mcps)
8. [O que muda na sua máquina](#o-que-muda-na-sua-máquina)
9. [Problemas comuns](#problemas-comuns)
10. [Cuidados](#cuidados)

Nos exemplos, troque `sua-organizacao`, `meu-projeto`, `develop` e `/home/voce` pelos seus.

**Palavras usadas aqui**

- **Base:** esta pasta, a `orca-base`.
- **Worktree:** uma cópia de trabalho do projeto, em outra pasta e com a própria branch. Cada card
  tem a sua, e uma não interfere na outra.
- **Branch base:** a branch de onde saem as novas e que recebe os PRs, como a `develop`.

## Instalar

Uma vez por dev. Você precisa de:

- Linux x86_64;
- Docker com Compose 2.24 ou mais novo, funcionando sem `sudo` (teste com `docker ps`);
- Git, `curl` e `jq`;
- o projeto já clonado na sua máquina.

### 1. Baixar

```bash
git clone https://github.com/vitortrack/orca-base.git ~/projetos/orca-base
cd ~/projetos/orca-base
./install.sh
./apply.sh ~/projetos/meu-projeto
```

O `install.sh` instala o aplicativo Orca IDE, sem `sudo`. O `apply.sh` cria o `.env` desta base e
prepara o projeto.

**Resultado:** o `apply.sh` diz `criado` ou `mantido` para o `orca.yaml` e o `.worktreeinclude`. Se
**criou**, o projeto ainda não estava preparado: termine a instalação e siga
[Preparar um projeto](#preparar-um-projeto). Se **manteve**, alguém do time já fez isso.

Rode os próximos comandos sempre na pasta `orca-base`.

### 2. Criar o token do GitHub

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

Como os agentes conseguem ler o token, troque o clássico pelo limitado assim que puder e apague
o antigo.

### 3. Preencher o `.env`

```bash
nano .env
```

Preencha `GH_TOKEN`, sem aspas, e confira `GIT_USER_NAME` e `GIT_USER_EMAIL`. Use os **seus** dados: é
com eles que saem os commits e os PRs. O resto já vem pronto.

### 4. Subir e entrar no Claude

Suba o container. A primeira vez demora alguns minutos:

```bash
docker compose up -d --build
```

Confira o token. Deve listar os PRs do projeto, ou não mostrar nada se não houver:

```bash
docker compose exec orca gh pr list
```

Entre no Claude, faça o login pelo link e saia com `/exit`. O login fica salvo:

```bash
docker compose exec orca claude
```

### 5. Cadastrar o projeto

```bash
docker compose exec orca sh -c 'orca-ide repo add --path "$PWD"'
docker compose exec orca sh -c 'orca-ide repo set-base-ref --repo path:"$PWD" --ref origin/develop'
```

Troque `origin/develop` pela branch base do projeto. O `$PWD` não muda: é a pasta do projeto dentro
do container.

### 6. Conectar o Orca IDE

```bash
docker compose logs orca | grep 'Pairing URL'
```

1. Copie o endereço a partir de `orca://`. Ele dá acesso ao servidor: não compartilhe.
2. No **Orca IDE**, vá em **Configurações → Hosts remotos → Adicionar servidor** e cole.
3. Marque **Acesso este endereço por um túnel SSH**. Não precisa criar túnel: o servidor está na
   sua máquina.
4. Dê o nome `orca-base` e adicione.
5. Em **Configurações → Git e revisão**, troque **Linux local** por **orca-base** no topo e
   deixe o prefixo de branch como **nenhum**.

**Resultado:** o `orca-base` aparece com um ponto verde, e o projeto, na barra lateral.

### 7. Conferir

[Crie uma worktree](#criar-a-worktree) chamada `teste-orca` e envie no chat:

```
Sem alterar nada: em qual pasta e branch você está, e você tem a skill feature disponível?
```

**Resultado:** a pasta fica em `home/orca/workspaces/`, a branch é `teste-orca` e a skill está
disponível. O aviso amarelo sobre *Full access* é a trava de permissões funcionando. Pode apagar a
worktree.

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

Para ajustar depois da revisão, peça no mesmo chat: o PR é atualizado.

As worktrees ficam em `home/orca/workspaces/<projeto>/<nome>` e podem ser abertas no seu
editor.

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

Exemplo de `home/.claude/rules/pr.md`, lido pelo Claude nas conversas novas:

```markdown
# Meus PRs

- Abra como rascunho (`--draft`).
- Peça revisão a `usuario-do-colega`.
```

**Nunca compartilhe uma base entre devs:** todos os PRs sairiam em nome do dono do token. Em um
servidor do time, cada dev tem a sua pasta, com `.env`, `COMPOSE_PROJECT_NAME` e `ORCA_PORT` próprios,
como em [Conta ou token separados](#conta-ou-token-separados).

### Ligar, desligar e atualizar

```bash
docker compose up -d
docker compose stop
git pull && docker compose up -d --build --force-recreate
```

Recriar o container interrompe os agentes que estiverem trabalhando. Logins e worktrees ficam
salvos.

## Arquivos configuráveis

### Desta base

| Arquivo | Objetivo | Quando mexer | Vai para o Git? |
|---|---|---|---|
| `.env` | Suas variáveis: token, projeto, agentes e porta | Na instalação | Não |
| `docker-compose.override.yml` | Montar outros projetos e liberar a rede da máquina | Ao usar mais de um projeto, ou MCP que acessa um serviço local | Não |
| `mcp/` | MCPs que você criar | Ao criar um MCP | Não |
| `home/.claude/settings.json` | O que o Claude faz sem perguntar | Para liberar ou bloquear um comando só para você | Não |
| `agents/claude-settings.json` | Modelo do arquivo acima, copiado na primeira instalação | Para mudar o padrão do time | Sim |
| `agents/<nome>.sh` | Instalar um agente | Ao acrescentar um agente | Sim |
| `agents/codex/`, `agents/opencode/` | Permissões do Codex e do OpenCode | Para liberar ou bloquear um comando | Sim |
| `CLAUDE.md` | Regras gerais, para todos os projetos e agentes | Para mudar uma regra do time | Sim |
| `skills/` | Os fluxos `/feature` e `/master` | Para mudar um fluxo | Sim |
| `Dockerfile` | Programas do container | Se um projeto precisa de um pacote do sistema | Sim |

Não precisa mexer em `install.sh`, `apply.sh`, `start.sh`, `install-deps.sh`,
`docker-compose.yml`, `template/` nem `tests/`.

### De cada projeto

| Arquivo | Objetivo |
|---|---|
| `orca.yaml` | O que roda ao criar uma worktree. O padrão instala as dependências |
| `.worktreeinclude` | O que copiar para a worktree, entre os arquivos que o Git ignora, como o `.env` |
| `CLAUDE.md` | Regras do projeto: branch base, testes, padrão de PR. Prevalece sobre o desta base |
| `.nvmrc`, `.tool-versions`, `.ruby-version` | Versão da linguagem |
| `.claude/skills/` | Skills só do projeto |
| `.mcp.json` | MCPs só do projeto |

### Variáveis do `.env`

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
| `AGENTS`, `NODE_VERSION`, `Dockerfile` ou `agents/` | `docker compose up -d --build` |
| O resto do `.env`, como o `GH_TOKEN`, ou o `docker-compose.override.yml` | `docker compose up -d` |
| `CLAUDE.md` ou `skills/` desta base | `docker compose up -d --force-recreate` |
| `home/.claude/settings.json` ou cadastro de MCP | Nada: vale para as conversas novas |

Os três primeiros recriam o container e interrompem os agentes que estiverem trabalhando.

### Skills suas

```bash
git clone https://github.com/vitortrack/skills.git ~/projetos/skills
```

Coloque `SKILLS_DIR=/home/voce/projetos/skills` no `.env` e rode `docker compose up -d`. Cada
pasta com um `SKILL.md` vira uma skill. Para aparecer uma nova, rode `docker compose restart`.

## Preparar um projeto

Uma pessoa faz, uma vez por projeto. Depois do merge, vale para todos os devs.

1. **Crie os arquivos:** `./apply.sh ~/projetos/outro`. Ele cria o `orca.yaml` e o
   `.worktreeinclude`, e mantém os que já existirem.
2. **Confira o `.env` do projeto.** A worktree recebe uma cópia do que está na sua pasta
   principal.
3. **Ajuste a linguagem**, se precisar, pela tabela abaixo.
4. **Escreva o padrão de PR** no `CLAUDE.md` do projeto:

   ```markdown
   ## Pull requests

   - Base: `develop`
   - Título: `#Card-XXX - Descrição curta`
   - Descrição: o que mudou, como testar e o que ficou de fora
   ```

5. **Leve tudo por PR para a branch base.** Antes do merge, as worktrees nascem sem dependências.
6. **Confira.** Depois do merge, crie uma worktree e envie:

   ```
   Sem alterar nada: rode os testes do projeto e diga qual versão da linguagem está em uso.
   ```

### Sem PR, só para você

Para usar um projeto antes de o time adotar o `orca.yaml`, deixe o script só no seu Orca. O
repositório não muda:

1. [Cadastre o projeto](#mais-de-um-projeto), sem rodar o `apply.sh`.
2. No Orca IDE, abra **Configurações**, escolha o projeto e procure **Script de Configuração**.
3. Clique em **Adicionar script local** e escreva `install-deps`.

Os arquivos que o Git ignora, como o `.env`, não são copiados: faltaria o `.worktreeinclude`. Copie
para a worktree os que ela precisar.

### Ajuste por linguagem

Os arquivos de versão ficam na raiz do projeto. Se ele já tem um, não precisa criar.

| Projeto | Declare a versão em | O `install-deps` instala |
|---|---|---|
| Node 24 | Não precisa | Os pacotes |
| Node de outra versão | `.nvmrc`: `18.20.8` | A versão e os pacotes |
| Python | `.tool-versions`: `python 3.12` | A versão e o `requirements.txt`, em um `.venv` na mesma pasta |
| Ruby | `.ruby-version`: `3.1.3` | A versão e o `Gemfile`. A primeira vez pode demorar |
| Go | `.tool-versions`: `go 1.26.2` | A versão. Os pacotes vêm no primeiro `go build` |
| Java | `.tool-versions`: `java temurin-21` e, na outra linha, `maven 3.9` | A versão. Os pacotes vêm no primeiro `mvn` |
| Android | Não atendido: falta o SDK na imagem | |

Se o projeto precisa de mais um passo, como gerar código, coloque-o no `orca.yaml`, na linha abaixo de
`install-deps` e com o mesmo alinhamento:

```yaml
scripts:
  setup: |
    command -v install-deps >/dev/null || { echo "Fora do orca-base: instale as dependências do seu jeito."; exit 0; }
    install-deps
    npm run codegen
setupAgentStartupPolicy: wait-for-setup
```

- **Node:** o `install-deps` escolhe pelo lock de cada pasta: `yarn.lock` usa yarn,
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

## Mais de um projeto

Um container só atende todos os projetos, com o mesmo login, token, agentes e skills. Você não
precisa clonar a base de novo, a não ser que um projeto exija
[conta ou token separados](#conta-ou-token-separados).

O primeiro projeto você já configurou na instalação: é o `PROJECT_DIR` do `.env`, e ele não
muda. Cada projeto a mais passa por estes passos. O exemplo acrescenta este:

| | Valor no exemplo | Troque por |
|---|---|---|
| Pasta | `/home/voce/projetos/outro` | O caminho completo do projeto. Veja com `pwd` dentro dele |
| Repositório | `sua-organizacao/outro` | O nome no GitHub |
| Branch base | `origin/main` | A branch que recebe os PRs desse projeto |

Rode todos os comandos na pasta `orca-base`.

### Passo 1: baixar e preparar o projeto

```bash
git clone git@github.com:sua-organizacao/outro.git ~/projetos/outro
./apply.sh ~/projetos/outro
```

Se o projeto já está na sua máquina, pule o `git clone`.

**Resultado:** o `apply.sh` diz `criado` ou `mantido` para o `orca.yaml` e o `.worktreeinclude`.
O aviso `Outro projeto já está no .env` é esperado.

Se ele **criou** os arquivos, o projeto ainda não estava preparado: siga também
[Preparar um projeto](#preparar-um-projeto). Se **manteve**, alguém do time já fez isso.

### Passo 2: mostrar a pasta ao container

O container só enxerga as pastas que você listar. Primeiro, confira se o caminho está certo. Este
comando deve listar os arquivos do projeto:

```bash
ls /home/voce/projetos/outro
```

Depois, abra o arquivo onde ficam as pastas. Ele é só seu e não vai para o Git:

```bash
nano docker-compose.override.yml
```

**Se abrir vazio,** cole isto. **Se já tiver conteúdo,** não apague nada: acrescente só a última
linha, dentro de `volumes`:

```yaml
services:
  orca:
    volumes:
      - /home/voce/projetos/outro:/home/voce/projetos/outro
```

- O caminho é completo, sem `~`, e **igual dos dois lados** do `:`.
- Use espaços, não tab, e mantenha o alinhamento.
- Não inclua o projeto do `PROJECT_DIR`.

Com três projetos ou mais, é uma linha para cada:

```yaml
services:
  orca:
    volumes:
      - /home/voce/projetos/outro:/home/voce/projetos/outro
      - /home/voce/projetos/mais-um:/home/voce/projetos/mais-um
```

### Passo 3: aplicar

**Espere os agentes terminarem:** este passo recria o container e interrompe quem estiver
trabalhando. Login, worktrees e projetos já cadastrados continuam salvos.

```bash
docker compose up -d
docker compose exec orca ls /home/voce/projetos/outro
```

**Resultado:** o segundo comando lista os arquivos do projeto.

- **Deu erro:** falta a linha no arquivo do passo 2.
- **Veio vazio:** o caminho está errado, e o Docker criou uma pasta vazia com aquele nome. Corrija o
  arquivo, repita este passo e apague a pasta vazia com `sudo rmdir <caminho errado>`.

### Passo 4: cadastrar no Orca

O primeiro comando inclui o projeto, e o segundo define a branch base dele:

```bash
docker compose exec orca orca-ide repo add --path /home/voce/projetos/outro
docker compose exec orca orca-ide repo set-base-ref --repo path:/home/voce/projetos/outro --ref origin/main
docker compose exec orca orca-ide repo list
```

**Resultado:** a lista mostra todos os projetos, e o novo aparece na barra lateral do Orca IDE:

```
<id>  meu-projeto  /home/voce/projetos/meu-projeto
<id>  outro        /home/voce/projetos/outro
```

### Passo 5: conferir o token

```bash
docker compose exec orca gh pr list -R sua-organizacao/outro
```

**Resultado:** lista os PRs, ou não mostra nada se não houver. Se der
`Could not resolve to a Repository`, depende do seu token:

| Seu token | O que fazer |
|---|---|
| Clássico (`ghp_`) | Ele já acessa todos os seus repositórios. Confira o nome e se a sua conta tem acesso |
| Limitado (`github_pat_`) | Abra-o em <https://github.com/settings/personal-access-tokens>, inclua o repositório em **Repository access** e salve. O valor não muda, mas a organização pode pedir nova aprovação |

### Passo 6: testar

No Orca IDE, clique no **+** do projeto **outro** e crie uma worktree de teste, em `orca-base` e a
partir de `origin/main`. No chat, envie:

```
Sem alterar nada: em qual pasta e branch você está, e quais regras do projeto você leu?
```

**Resultado:** a pasta fica em `home/orca/workspaces/outro/`, e as regras são as desse projeto.
Pode apagar a worktree e começar a [usar](#usar).

### No dia a dia

- Confira o projeto e a branch de origem ao criar cada worktree: a branch base muda de um projeto
  para outro.
- Worktrees de projetos diferentes trabalham ao mesmo tempo.
- Se um card envolve dois projetos, crie uma worktree e um PR em cada.

### Tirar um projeto

1. Apague as worktrees dele no Orca IDE, depois de enviar o que quiser guardar.
2. Esconda da barra lateral:

   ```bash
   docker compose exec orca orca-ide repo hide --repo path:/home/voce/projetos/outro
   ```

3. Apague a linha dele no `docker-compose.override.yml` e rode `docker compose up -d`.

A pasta do projeto na sua máquina não é apagada.

## Agentes

| Agente | Nome em `AGENTS` | Login | Situação |
|---|---|---|---|
| Claude Code | `claude` | `docker compose exec orca claude` | Em uso |
| Codex | `codex` | `docker compose exec orca codex login --device-auth` | Falta testar uma tarefa inteira |
| OpenCode | `opencode` | `docker compose exec orca opencode auth login` | Falta testar uma tarefa inteira |

Todos recebem as mesmas regras e skills. Os [MCPs](#mcps) são cadastrados em cada agente.

### Ligar mais um

1. No `.env`, separe os nomes por espaço, sem aspas: `AGENTS=claude codex`.
2. Rode `docker compose up -d --build`.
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
nano .env
```

No `.env` dela, acrescente a linha `COMPOSE_PROJECT_NAME=orca-cliente` e troque a porta para
`ORCA_PORT=6769`. Depois siga [Instalar](#instalar) a partir do passo 2, nesta pasta, e dê o nome
`orca-cliente` ao servidor no Orca IDE.

### Permissões

O Orca abre os agentes pedindo acesso total, e a base recusa. O push da própria branch e a
abertura de PR são liberados; `gh pr merge` e push forçado, bloqueados. Isso vale só no
container: uma worktree em **Linux local** segue as permissões da sua máquina.

O sandbox do Codex não funciona no Docker. Cada comando passa por revisão automática, e ele
tende a ser mais lento.

### Acrescentar outro

Crie `agents/<nome>.sh` com o comando de instalação e a configuração que recusa o modo sem
permissão, como em `agents/codex.sh`, e inclua o nome em `AGENTS`. O Orca precisa conhecê-lo:
veja em **Configurações → Agentes**.

## MCPs

MCP é um programa que dá ferramentas ao agente, como consultar um banco. Os que você já usa na sua
máquina não aparecem no container: cadastre lá os que quiser. O cadastro é feito uma vez, fica salvo
e vale para todos os projetos.

| MCP | Como ligar |
|---|---|
| Criado por você | Coloque na pasta de MCPs e cadastre, como abaixo |
| De um projeto só | No `.mcp.json`, na raiz do projeto |
| Conectores da sua conta Claude | Já aparecem. Para desligar, use `/mcp` no Claude do container |

### Criar um MCP

Cada MCP é uma pasta dentro de `mcp/`, nesta base. Se você já tem uma pasta com os seus, aponte
`MCP_DIR` para ela no `.env` e rode `docker compose up -d`. No container, ela sempre aparece como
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

   **Resultado:** a lista mostra `meu-mcp` com `Connected`.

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
`docker compose up -d`.

Antes de liberar, saiba que:

- os agentes passam a alcançar **tudo** o que atende na sua máquina, não só esse serviço;
- eles conseguem ler a pasta de MCPs, inclusive um `.env` que esteja nela. Use credencial local e só
  de leitura.

## O que muda na sua máquina

Node, Claude, Codex, `gh`, skills, MCPs e containers que você já tem continuam iguais. O container
usa os dele, com login e configuração próprios em `home/`. Só isto muda:

- **Aplicativo:** `~/.local/opt/orca-ide` e um atalho no menu. Se você já tem o Orca IDE, pule o
  `install.sh`.
- **Projeto:** os dois arquivos do `apply.sh`. Quem não usa o Orca pode ignorá-los.
- **Git:** as branches dos agentes aparecem no seu projeto. A que está aberta em uma worktree
  não abre também na sua pasta.
- **Claude:** o Orca IDE pode acrescentar hooks ao `~/.claude/settings.json`. O `install.sh`
  guarda antes uma cópia em `settings.json.before-orca`.

Para desinstalar, apague `~/.local/opt/orca-ide` e
`~/.local/share/applications/orca-ide.desktop`.

## Problemas comuns

| O que aparece | O que fazer |
|---|---|
| `Could not resolve to a Repository` | O token não enxerga o repositório. No limitado, confira o dono, o repositório escolhido e a aprovação. No clássico, confira o nome e se a sua conta tem acesso |
| O push ou o PR é negado | No limitado, *Contents* e *Pull requests* precisam de *Read and write*. No clássico, o escopo `repo` |
| A organização não aparece em *Resource owner* | Você não é membro, ou ela bloqueia esse tipo de token. Fale com um administrador |
| "Não foi possível pesquisar em GitHub" ao criar worktree | Não impede nada. Use o texto como nome |
| Worktree sem dependências | O `orca.yaml` não está na branch base, ou a configuração estava desligada. Rode `install-deps` nela |
| `install-deps: command not found` | A worktree está em **Linux local**, ou a imagem é antiga: `docker compose up -d --build` |
| Aviso de que a instalação pelo lock falhou | As dependências foram instaladas. Rode `npm install` e leve o lock por PR |
| O build falha com `ECONNREFUSED 127.0.0.1` | Rode `NODE_OPTIONS=--dns-result-order=ipv4first npm run build` |
| O build reclama de variável ausente | Falta o `.env` do projeto na sua pasta principal. Crie-o e abra uma worktree nova |
| `port is already allocated` | Troque `ORCA_PORT` no `.env`, suba e conecte com o endereço novo |
| O `.env` não faz efeito | Uma variável de mesmo nome no seu terminal vence. Use `unset` |
| O Orca IDE não abre e fala em FUSE | `APPIMAGE_EXTRACT_AND_RUN=1 ~/.local/opt/orca-ide/orca-linux.AppImage` |
| O MCP não aparece no chat | Abra um chat novo e confira com `docker compose exec orca claude mcp list` |
| O MCP dá erro de conexão com `127.0.0.1` | [Libere a rede da máquina](#mcp-que-acessa-um-serviço-da-sua-máquina) |
| O servidor aparece desconectado | `docker compose up -d` e veja `docker compose logs orca` |

## Cuidados

- **Use sempre uma worktree.** O item da branch base, na barra lateral, é a sua pasta principal.
- **Proteja a branch base no GitHub**, exigindo PR. Os bloqueios daqui evitam engano, mas não são
  garantia.
- **Os agentes leem os `.env`**, desta base e do projeto, e têm acesso à internet. Não deixe
  credencial de produção neles e nunca os mande para o Git.
- **Banco local:** os agentes não o acessam, a menos que você
  [libere a rede da máquina](#mcp-que-acessa-um-serviço-da-sua-máquina). O Docker da máquina nunca é
  acessível. Testes que dependem deles ficam para você rodar.
- **Disco:** uma worktree com dependências pode passar de 1 GB. Apague depois do merge.

Para testar a própria base: `tests/apply.test.sh`.
