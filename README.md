# orca-base

Base única para os devs de um time trabalharem com agentes de IA em qualquer projeto.

## Finalidade

O orca-base existe para que uma pessoa consiga tocar vários cards ao mesmo tempo: ela
descreve o que precisa, e um agente implementa, testa e abre o PR. **A análise e o merge
continuam com uma pessoa.**

| Sem a base | Com a base |
|---|---|
| Cada dev configura o agente do seu jeito | Todos partem da mesma configuração, com as mesmas regras |
| Um card por vez, trocando de branch na mesma pasta | Um card por worktree, vários ao mesmo tempo, sem misturar arquivos |
| Commit, push e PR feitos à mão | O agente faz quando você pede, no nome de quem pediu |
| O agente enxerga a máquina inteira | O agente roda em um container e vê só os projetos e skills que você montar |
| Cada projeto exige um preparo diferente | O mesmo `orca.yaml` prepara todos |

Ele **não** faz merge nem deploy, não substitui a revisão e não guarda código dos projetos:
aqui ficam só o ambiente, as regras gerais e as skills de fluxo.

### Como funciona

O [Orca](https://github.com/stablyai/orca) é o aplicativo que cria as worktrees e abre os
agentes. Esta base roda o servidor dele em Docker, já com os agentes, as regras e as
permissões:

```
Orca IDE (sua máquina)
   └─ servidor do Orca (Docker)
        ├─ worktree Card-1180 → agente → branch Card-1180 → PR
        └─ worktree Card-1181 → agente → branch Card-1181 → PR
```

O agente padrão é o Claude Code. Codex e OpenCode já vêm prontos para ligar.

- [Finalidade](#finalidade)
- [Configuração básica](#configuração-básica): o que todo projeto usa
- [Instalar](#instalar), uma vez por dev
- [Convivência com a sua máquina](#convivência-com-a-sua-máquina): o que muda e o que não muda
- [Preparar um projeto](#preparar-um-projeto), uma vez por projeto
- [Usar no dia a dia](#usar-no-dia-a-dia)
- [Mais de um projeto](#mais-de-um-projeto)
- [Abrir PRs](#abrir-prs)
- [Agentes](#agentes): usar mais de um e escolher por cenário
- [Configurar](#configurar)
- [Problemas comuns](#problemas-comuns)
- [Cuidados](#cuidados)

## Configuração básica

Todo projeto funciona com as mesmas três partes:

| Parte | Onde fica | Quem faz |
|---|---|---|
| **Base** | Esta pasta: container, agentes, regras gerais e token | Cada dev, uma vez |
| **Dois arquivos no projeto** | `orca.yaml` e `.worktreeinclude`, na branch base | Uma pessoa, uma vez por projeto |
| **Worktree** | Criada no Orca, uma por card | Cada dev, a cada card |

### O que você customiza

Só três coisas mudam de um ambiente para outro. O resto é igual para todos, e não precisa
mexer:

| O que | Onde | Exemplo |
|---|---|---|
| **Projetos e worktrees** | `orca.yaml` do projeto e `docker-compose.override.yml` | [Preparar um projeto](#preparar-um-projeto), [Mais de um projeto](#mais-de-um-projeto) |
| **Variáveis de ambiente** | `.env` desta pasta | Token, porta, pasta de skills. Veja [`.env`](#env) |
| **Agentes** | `AGENTS` no `.env` e arquivos em `agents/` | [Agentes](#agentes) |

O `.env` e o `docker-compose.override.yml` são de cada dev e não vão para o Git. Por isso um
`git pull` na base não apaga a configuração de ninguém.

### O que acontece ao criar uma worktree

1. O Orca cria uma pasta e uma branch novas, a partir da branch base.
2. Copia para ela os arquivos do `.worktreeinclude`, como o `.env`, que o Git ignora.
3. Roda o `orca.yaml`, que chama o `install-deps`.
4. O `install-deps` instala a versão da linguagem que o projeto declara e as dependências.
5. O agente começa, já com as regras desta base e as do projeto.

### O `orca.yaml` é igual em todos

```yaml
scripts:
  setup: |
    command -v install-deps >/dev/null || { echo "Fora do orca-base: instale as dependências do seu jeito."; exit 0; }
    install-deps
setupAgentStartupPolicy: wait-for-setup
```

A primeira linha é para quem usa o Orca sem esta base: a worktree é criada normalmente, só sem
instalar nada.

Você não informa se o projeto usa npm, yarn ou bun. O `install-deps` olha cada pasta que tem
`package.json` e escolhe pelo arquivo de lock:

| Lock na pasta | O que roda |
|---|---|
| `yarn.lock`, mesmo com outro junto | `yarn install --frozen-lockfile --ignore-engines` |
| `package-lock.json`, mesmo com `bun.lock` junto | `npm ci` |
| Só `bun.lock` | `bun install --frozen-lockfile` |
| Nenhum lock no projeto inteiro | `npm install`, sem criar lock |

Pasta sem lock é ignorada quando outra pasta do projeto tem. Projeto com `api/` e `web/`, por
exemplo, tem as duas instaladas.

### Como cada projeto se encaixa

| Cenário | O que ajustar |
|---|---|
| Node com npm, sozinho ou com bun | Nada além dos dois arquivos |
| Node com yarn, sozinho ou com npm | Nada: usa yarn. Confira a versão do Node |
| Node só com bun | Nada |
| React Native (Expo) | Nada para as dependências. Emulador e build nativo ficam na sua máquina |
| Go | Declarar a versão do Go |
| Java | Declarar Java e Maven |
| Python | Declarar o Python e instalar o `requirements.txt` |
| Ruby | Declarar o Ruby e instalar as gems |
| Android (Kotlin) | A imagem não traz o Android SDK. Não atendido |

A instalação das dependências foi testada em projetos reais com npm, yarn, bun, Go, Python e
Ruby. Nos outros, confira com o [teste do passo 6](#6-testar).

Veja o passo a passo de cada ajuste em [Preparar um projeto](#preparar-um-projeto).

## Instalar

Uma vez por dev. Precisa de Linux x86_64, Docker com Compose 2.24 ou mais novo, Git, `curl` e
`jq`. Não precisa ter Node, Claude nem outra linguagem na máquina: isso vem no container. Se já
tiver, veja [Convivência com a sua máquina](#convivência-com-a-sua-máquina).

### 1. Baixar a base e o aplicativo

```bash
git clone https://github.com/vitortrack/orca-base.git ~/projetos/orca-base
cd ~/projetos/orca-base
./install.sh
./apply.sh ~/projetos/meu-projeto
```

O `install.sh` instala o Orca IDE no seu usuário, sem `sudo`. O `apply.sh` recebe a pasta do
seu primeiro projeto, prepara o projeto e cria o `.env` desta base.

Daqui em diante, rode todos os comandos `docker compose` nesta pasta.

### 2. Criar o token do GitHub

O token é individual: cada dev usa o seu, e os PRs saem no nome do dono.

1. Abra <https://github.com/settings/personal-access-tokens/new>.
2. **Resource owner:** `sua-organizacao`. Vem marcada a sua conta pessoal, e isso não pode ser
   trocado depois.
3. **Expiration:** 30 dias.
4. **Repository access:** *Only select repositories*, só os que vai usar.
5. **Permissions → Repositories:** *Contents* e *Pull requests*, as duas em **Read and
   write**. Vêm em *Read-only*, e assim o agente não consegue abrir PR.
6. Clique em **Generate token and request access** e copie o valor.

Se o token ficar como *Pending*, um administrador precisa aprovar em
<https://github.com/organizations/sua-organizacao/settings/personal-access-token-requests>.

### 3. Preencher o `.env`

```bash
nano .env
```

| Preencha | Com |
|---|---|
| `GH_TOKEN` | O token do passo 2, sem aspas |
| `GIT_USER_NAME`, `GIT_USER_EMAIL` | Confira: são o autor dos commits |
| `SKILLS_DIR` | Opcional: pasta com as suas skills. Veja [Skills](#skills) |
| `AGENTS` | Opcional: `claude` já vem. Veja [Agentes](#agentes) |

Confira o token, se tiver o `gh` instalado:

```bash
GH_TOKEN=$(grep '^GH_TOKEN=' .env | cut -d= -f2-) gh pr list -R sua-organizacao/meu-projeto
```

Deve listar os PRs, ou dizer que não há nenhum aberto.

### 4. Subir e entrar no Claude

```bash
docker compose up -d --build
docker compose exec orca claude
```

Faça o login pelo link e saia com `/exit`. Ele fica salvo.

### 5. Cadastrar o projeto

Troque `origin/develop` pela branch base do seu projeto:

```bash
docker compose exec orca sh -c 'orca-ide repo add --path "$PWD"'
docker compose exec orca sh -c 'orca-ide repo set-base-ref --repo path:"$PWD" --ref origin/develop'
```

A branch base é aquela de onde saem as branches e para onde vão os PRs. Nem sempre é a branch
padrão do GitHub.

### 6. Conectar o Orca IDE

```bash
docker compose logs orca | grep 'Pairing URL'
```

1. Copie o endereço a partir de `orca://`. Ele dá acesso ao servidor: não compartilhe nem
   mande em print.
2. Abra o **Orca IDE** no menu de aplicativos.
3. Vá em **Configurações → Hosts remotos → Adicionar servidor** e cole.
4. O Orca avisa que o link aponta para este dispositivo. É esperado, porque o servidor está
   no Docker da sua máquina. Marque **Acesso este endereço por um túnel SSH**, sem criar
   túnel nenhum.
5. Dê o nome `orca-base` e adicione. O ponto verde mostra que conectou.

### 7. Conferir

Crie uma worktree chamada `teste-orca`, como em [Usar no dia a dia](#usar-no-dia-a-dia), e envie:

```
Sem alterar nada: em qual pasta e branch você está, e você tem a skill feature disponível?
```

A pasta deve ficar dentro de `orca-base/home/orca/workspaces/`, a branch não pode ser a base
e a skill deve estar disponível. O aviso amarelo sobre *Full access* é a trava funcionando.

## Convivência com a sua máquina

A base foi feita para conviver com o que você já tem. O que roda no container não usa nem
altera os programas da máquina:

| Você já tem | O que acontece |
|---|---|
| Node, nvm, asdf, Java, Go, Python ou Ruby | Continuam iguais. O container usa os dele |
| Claude Code, Codex ou OpenCode, com login e configuração | Continuam iguais. O container tem login, regras e permissões próprios, em `home/` |
| Skills suas em `~/.claude/skills` | O container não as vê. Para usar lá, aponte `SKILLS_DIR` |
| `gh` com login | Continua igual. O container usa só o `GH_TOKEN` do `.env` |
| Orca IDE já instalado | Pule o `install.sh`. Se rodar, ele mantém o aplicativo e o atalho que estiverem no mesmo lugar |
| Containers e bancos do projeto | Continuam iguais. Os agentes não têm acesso ao Docker |
| O projeto aberto no editor | Continua igual. Os agentes trabalham nas worktrees, em outra pasta |

O que de fato muda na máquina:

- **Arquivos novos:** o aplicativo em `~/.local/opt/orca-ide` e o atalho no menu.
- **No projeto:** `orca.yaml` e `.worktreeinclude`. Quem não usa o Orca pode ignorar os dois:
  nenhum outro programa os lê.
- **No Git do projeto:** as worktrees e branches dos agentes aparecem em `git worktree list` e
  `git branch`. Uma branch aberta em uma worktree não pode ser aberta também na sua pasta.
- **No seu Claude:** o aplicativo do Orca pode acrescentar hooks ao `~/.claude/settings.json`.
  O `install.sh` guarda antes uma cópia em `settings.json.before-orca`.

Dois casos pedem ajuste:

- **Porta 6768 ocupada:** troque `ORCA_PORT` no `.env`.
- **Rodar uma worktree direto na sua máquina:** as dependências dela foram instaladas pelo
  container, talvez com outra versão do Node. Use a versão que o projeto declara ou reinstale.

Fora do Linux x86_64, a base não foi testada. O `install.sh` recusa outros sistemas.

## Preparar um projeto

Uma pessoa faz, uma vez por projeto. Se o `orca.yaml` e o `.worktreeinclude` já vieram no
clone, falta só o passo 1.

### 1. Rodar o `apply.sh`

```bash
./apply.sh ~/projetos/outro
```

| Arquivo criado no projeto | Para quê | Vai para o Git? |
|---|---|---|
| `orca.yaml` | Prepara cada worktree nova | Sim |
| `.worktreeinclude` | Lista o que copiar para a worktree, entre os arquivos que o Git ignora | Sim |

Arquivo que já existe é mantido. Se já houver outro projeto no `.env`, ele avisa: siga também [Mais de um projeto](#mais-de-um-projeto).

### 2. Criar o `.env` do projeto

A worktree recebe uma cópia do `.env` que está na sua pasta principal. Se ele ainda não
existe, crie antes da primeira worktree, normalmente a partir do `.env.example`:

```bash
cp ~/projetos/outro/.env.example ~/projetos/outro/.env
```

### 3. Ajustar para a linguagem

#### Versão da linguagem

O container traz o Node 24. Se o projeto precisa de outra versão ou de outra linguagem,
declare em um arquivo na raiz dele:

| Projeto | Arquivo | Conteúdo |
|---|---|---|
| Node 18 | `.nvmrc` | `18.20.8` |
| Go | `.tool-versions` | `go 1.26.2` |
| Java com Maven | `.tool-versions` | `java temurin-21` e, na linha de baixo, `maven 3.9` |
| Python | `.tool-versions` | `python 3.12` |
| Ruby | `.ruby-version` | `3.1.3` |

O `.tool-versions` também é lido pelo asdf e pelo mise. Quem usa um deles na própria máquina
passa a precisar dessa versão instalada (`asdf install` ou `mise install`). Avise no PR.

O `install-deps` baixa a versão na primeira vez e a guarda para as próximas worktrees. Dentro
da pasta, `node`, `go`, `java` e os outros passam a ser os dessa versão. Cada projeto usa a
sua, mesmo ao mesmo tempo.

Projeto que já tem `.nvmrc`, `.ruby-version` ou `.tool-versions` não precisa de nada. **Se os
dois existirem e disserem versões diferentes, vale o `.tool-versions`.**

#### Dependências fora do Node

O `install-deps` só instala dependências de Node. Nas outras linguagens, acrescente o comando
depois dele, no `setup` do `orca.yaml`:

| Linguagem | Linha a acrescentar |
|---|---|
| Go | Nenhuma: o `go build` e o `go test` baixam o que falta |
| Java | Nenhuma: o Maven baixa no primeiro uso |
| Python | `python -m venv .venv && .venv/bin/pip install -r requirements.txt` |
| Ruby | `bundle install` |

Exemplo para Python:

```yaml
scripts:
  setup: |
    command -v install-deps >/dev/null || { echo "Fora do orca-base: instale as dependências do seu jeito."; exit 0; }
    install-deps
    python -m venv .venv && .venv/bin/pip install -r requirements.txt
setupAgentStartupPolicy: wait-for-setup
```

O mesmo vale para qualquer preparo a mais, como `npx prisma generate`. Se o comando precisa
de um pacote do sistema, inclua no `apt-get install` do `Dockerfile` desta base e reconstrua. Um
exemplo é o `cmake`, exigido por algumas gems. O Ruby é compilado na primeira
vez, o que leva alguns minutos.

### 4. Conferir as regras do projeto

Os agentes leem o `CLAUDE.md` do projeto. Se não houver, a regra geral manda ler o
`AGENTS.md`. Sem nenhum dos dois, eles seguem só o `CLAUDE.md` desta base. Vale criar um
`CLAUDE.md` curto, com:

- a branch base dos PRs;
- como rodar os testes e as checagens;
- o que o agente nunca pode fazer.

### 5. Levar por PR

Abra um PR com o `orca.yaml`, o `.worktreeinclude` e, se criou, o arquivo de versão e o
`CLAUDE.md`. O Orca lê o `orca.yaml` de dentro da worktree nova: enquanto ele não estiver na
branch base, as worktrees nascem sem dependências.

### 6. Testar

Depois do merge, crie uma worktree e envie:

```
Sem alterar nada: rode os testes do projeto e diga qual versão da linguagem está em uso.
```

## Usar no dia a dia

### Uma feature

Clique no **+** do projeto e preencha:

| Campo | Valor |
|---|---|
| **Executar em** | `orca-base`, nunca o computador local |
| **Criar a partir de** | a branch base, como `origin/develop` |
| **Nome** | `Card-XXX`, como `Card-1180` |
| **Avançado → Branch** | `Card-1180`, ou vazio se você já [tirou o prefixo](#nome-da-branch) |
| **Agente** | Claude |
| **Avançado → Esperar a configuração terminar** | ligado |

No chat que abrir, envie o pedido:

```
/feature <descrição do card e critérios de aceite>
```

Ele termina com o link do PR. Se os testes não passarem, o PR sai como rascunho, dizendo o
que falha. Ele só para se faltar uma informação que muda o resultado.

Para ajustar algo depois da revisão, peça no mesmo chat. O PR é atualizado.

### Passo a passo, com o PR só quando você pedir

Crie a worktree do mesmo jeito, com a sua branch, e converse sem usar o `/feature`. O Claude
altera os arquivos e espera. Quando estiver bom, peça com os detalhes que quiser:

```
Abre o PR para a develop. Título: "#Card-1180 - Corrige o filtro de linhas".
Na descrição, explique a causa, o que mudou e como testar.
```

### Várias ao mesmo tempo

Crie uma worktree por card e mande um `/feature` em cada. Ou abra uma worktree e envie
`/master` com a lista: ele divide, abre uma worktree e um agente para cada feature, revisa e
devolve os links dos PRs.

Cada worktree tem a própria branch e os próprios arquivos. Se duas mexerem no mesmo arquivo,
o conflito aparece no segundo merge.

### Abrir no editor

As worktrees ficam em `home/orca/workspaces/<projeto>/<nome>`, com o mesmo caminho dentro e
fora do container.

### Ligar, desligar e atualizar

```bash
docker compose up -d
docker compose stop
git pull && docker compose up -d --build
```

## Mais de um projeto

Um container só atende todos os projetos, com o mesmo login, token e skills:

| Vale para todos | Próprio de cada projeto |
|---|---|
| `.env` desta base, com token e agentes | `.env` do projeto e branch base |
| `CLAUDE.md` desta base | `CLAUDE.md` do projeto, que prevalece |
| Skills da base e do `SKILLS_DIR` | Skills em `.claude/skills/` |
| Agentes instalados e permissões | `orca.yaml` e versão da linguagem |

O primeiro projeto fica em `PROJECT_DIR`, no `.env`. Os outros ficam em um
`docker-compose.override.yml`. O exemplo abaixo acrescenta `~/projetos/outro`, com a branch
base `origin/main`; troque pelos seus. Antes, siga [Preparar um projeto](#preparar-um-projeto).

### Passo 1: montar a pasta no container

O container só enxerga as pastas que você montar. Na pasta `orca-base`, crie o arquivo:

```bash
nano docker-compose.override.yml
```

Com este conteúdo:

```yaml
services:
  orca:
    volumes:
      - /home/voce/projetos/outro:/home/voce/projetos/outro
```

- Use o caminho completo, sem `~`, e igual dos dois lados do `:`.
- Não repita o projeto do `PROJECT_DIR`: ele já está montado.
- Para um terceiro projeto, acrescente mais uma linha em `volumes`.
- O arquivo é só da sua máquina e não vai para o Git.

### Passo 2: aplicar

Isso recria o container e **interrompe os agentes que estiverem trabalhando**. Espere
terminarem. Login, projetos e worktrees continuam salvos.

```bash
docker compose up -d
docker compose exec orca ls /home/voce/projetos/outro
```

O segundo comando deve listar os arquivos do projeto. Se a lista vier vazia, o caminho do
passo 1 está errado.

### Passo 3: cadastrar no Orca

```bash
docker compose exec orca orca-ide repo add --path /home/voce/projetos/outro
docker compose exec orca orca-ide repo set-base-ref --repo path:/home/voce/projetos/outro --ref origin/main
docker compose exec orca orca-ide repo list
```

O segundo comando define a branch de onde saem as worktrees **deste** projeto. A lista deve
mostrar os dois:

```
<id>  meu-projeto  /home/voce/projetos/meu-projeto
<id>  outro       /home/voce/projetos/outro
```

### Passo 4: liberar o repositório no token

1. Abra <https://github.com/settings/personal-access-tokens> e clique no seu token.
2. Edite e, em **Repository access**, inclua o repositório novo.
3. Salve. Se a organização pedir aprovação de novo, espere um administrador aprovar.

O valor do token não muda. Confira:

```bash
GH_TOKEN=$(grep '^GH_TOKEN=' .env | cut -d= -f2-) gh pr list -R sua-organizacao/outro
```

Sem isso, o agente implementa, mas não consegue enviar nem abrir o PR.

### Passo 5: criar uma worktree de teste

No Orca IDE, crie uma worktree escolhendo **outro** em **Projeto**, `orca-base` em **Executar
em** e `origin/main` como origem. No chat, envie:

```
Sem alterar nada: em qual pasta e branch você está, e quais regras do CLAUDE.md você leu?
```

A pasta deve ser `orca-base/home/orca/workspaces/outro/<nome>`, e as regras, as deste projeto.
Deu certo, pode apagar a worktree.

### No dia a dia com vários projetos

- Escolha o projeto ao criar cada worktree e confira a branch de origem: ela muda de um para
  outro.
- Worktrees de projetos diferentes podem trabalhar ao mesmo tempo.
- Uma worktree pertence a um projeto só. Se a mudança envolve dois, crie uma em cada, com um
  PR em cada.

### Tirar um projeto

1. Apague no Orca as worktrees dele, depois de enviar o que quiser guardar.
2. Esconda da barra lateral:

   ```bash
   docker compose exec orca orca-ide repo hide --repo path:/home/voce/projetos/outro
   ```

3. Apague a linha dele no `docker-compose.override.yml` e rode `docker compose up -d`.

A pasta do projeto na sua máquina não é apagada.

## Abrir PRs

O agente abre o PR com o `gh`, que já vem no container e usa o `GH_TOKEN` do seu `.env`. O PR
sai no seu nome. **A revisão e o merge são de uma pessoa.**

| Quando | O que enviar |
|---|---|
| Card definido, do início ao PR | `/feature <descrição e critérios de aceite>` |
| Você quer decidir a hora | Converse normalmente e, no fim: `Abre o PR para a <branch>`, com os detalhes que quiser |

O título, a branch base e a descrição são de cada projeto. Escreva o padrão no `CLAUDE.md`
dele:

```markdown
## Pull requests

- Base: `develop`
- Título: `#Card-XXX - Descrição curta`
- Descrição: o que mudou, como testar e o que ficou de fora
```

O que você disser no pedido vale mais que o `CLAUDE.md`.

## Agentes

### Quais existem

| Agente | Nome em `AGENTS` | Login | Situação |
|---|---|---|---|
| Claude Code | `claude` | `docker compose exec orca claude` | Padrão, em uso |
| Codex | `codex` | `docker compose exec orca codex login --device-auth` | Instalação, regras, skills e trava testadas. Falta testar uma tarefa inteira, com conta |
| OpenCode | `opencode` | `docker compose exec orca opencode auth login` | Instalação, regras, skills e trava testadas. Falta testar uma tarefa inteira, com conta |

Todos recebem o mesmo: o `CLAUDE.md` desta base, o `CLAUDE.md` do projeto e as skills.

### Ligar um agente a mais

1. No `.env`, liste os agentes separados por espaço, sem aspas:

   ```
   AGENTS=claude codex
   ```

2. Reconstrua. Isso recria o container e interrompe os agentes que estiverem trabalhando:

   ```bash
   docker compose up -d --build
   ```

3. Faça o login com o comando da tabela acima. Ele fica salvo.
4. Confira se o Orca o encontrou:

   ```bash
   docker compose exec orca orca-ide agent installed
   ```

5. Ao criar a worktree, escolha em **Agente**.

Para tirar um agente, apague o nome de `AGENTS` e reconstrua.

### Escolher por cenário

| Cenário | Como configurar |
|---|---|
| Só Claude em tudo | Nada: é o padrão |
| Escolher na hora, card a card | Ligue os agentes em `AGENTS` e escolha em **Agente** ao criar a worktree |
| Um projeto usa sempre outro agente | Escreva no `CLAUDE.md` do projeto, como abaixo. O `/master` respeita |
| Um agente implementa e outro revisa | Peça no `/master`, como abaixo |
| Dois agentes no mesmo card | Crie duas worktrees com nomes diferentes, uma por agente, e fique com o melhor PR |
| Projeto com conta, token ou agentes separados | Use [outra instância da base](#outra-instância-da-base) |

**Agente padrão do projeto.** Acrescente ao `CLAUDE.md` do projeto:

```markdown
## Agentes

- Implementação: `codex`
- Revisão: `claude`
```

O `/master` usa o que você pedir; senão, o que o `CLAUDE.md` do projeto define; senão, o
`claude`. Na tela de criar worktree, a escolha continua sendo sua.

**Um implementa e outro revisa.** Em uma worktree com Claude:

```
/master Implemente o Card-1180 com o codex. Quando o PR abrir, revise você mesmo e devolva
para ele o que precisar de ajuste. <descrição e critérios de aceite>
```

### Outra instância da base

Para um projeto com conta, token ou agentes que não podem se misturar com os outros, clone a
base em outra pasta:

```bash
git clone https://github.com/vitortrack/orca-base.git ~/projetos/orca-cliente
cd ~/projetos/orca-cliente
./apply.sh ~/projetos/projeto-do-cliente
```

No `.env` dela, acrescente a primeira linha e troque a porta:

```
COMPOSE_PROJECT_NAME=orca-cliente
ORCA_PORT=6769
```

Siga [Instalar](#instalar) a partir do passo 2. No Orca, ela aparece como outro host: dê o nome
`orca-cliente` e escolha-a em **Executar em**.

### Permissões de cada agente

O Orca abre os agentes pedindo acesso total. A base recusa isso em cada um, só dentro do
container. Uma worktree criada em **Linux local** segue as permissões da sua máquina:

| Agente | Arquivo | O que faz |
|---|---|---|
| Claude | `agents/claude-settings.json` | Modo `auto`: aprova o que é rotina. Push da própria branch e criação de PR liberados |
| Codex | `agents/codex/` | Pede aprovação para sair do sandbox, com revisão automática. Acesso total é recusado |
| OpenCode | `agents/opencode/opencode.json` | Comandos liberados, menos os bloqueados abaixo |

Nos três, `gh pr merge` e `git push --force` são bloqueados. É uma barreira contra engano, não
uma garantia: a proteção da branch no GitHub é que garante.

- **Claude:** o arquivo é copiado para `home/.claude/settings.json` na primeira vez. Depois,
  edite a cópia.
- **Codex e OpenCode:** edite o arquivo e rode `docker compose up -d --build`. O projeto não
  consegue sobrepor.
- **Limite do Codex:** o sandbox próprio dele não funciona dentro do Docker. Cada comando
  passa pela revisão automática, então ele tende a ser mais lento.

### Acrescentar um agente que não está na lista

1. Veja se o Orca o conhece: ele precisa aparecer em **Configurações → Agentes**.
2. Crie `agents/<nome>.sh` com o comando de instalação, como em `agents/claude.sh`.
3. Descubra na documentação dele como recusar o modo sem permissão e inclua isso no script. O
   `agents/codex.sh` é um exemplo. Se não houver como, escolha **Manual** nas permissões de
   agentes do Orca.
4. Confira onde ele lê regras e skills. A base já oferece `~/.claude/CLAUDE.md`,
   `~/.claude/skills` e `~/.agents/skills`.
5. Inclua o nome em `AGENTS` e reconstrua.

## Configurar

### `.env`

| Variável | Para quê |
|---|---|
| `PROJECT_DIR` | Primeiro projeto. Os outros entram como em [Mais de um projeto](#mais-de-um-projeto) |
| `ORCA_HOME` | Onde ficam os logins, as worktrees, as linguagens baixadas e os dados do Orca |
| `SKILLS_DIR` | Pasta com skills a mais. Vazio usa só as da base |
| `AGENTS` | Agentes instalados, separados por espaço |
| `NODE_VERSION` | Node de quem não declara versão |
| `ORCA_PORT` | Porta do servidor, só nesta máquina |
| `HOST_UID`, `HOST_GID` | Seu usuário, para os arquivos não saírem de outro dono |
| `GIT_USER_NAME`, `GIT_USER_EMAIL` | Autor dos commits |
| `GH_TOKEN` | Seu token do GitHub |

Os agentes recebem todas as variáveis do `.env`. Mudou alguma? Rode
`docker compose up -d --build`.

### Skills

| De onde vem | Skills |
|---|---|
| Desta base | `/feature` e `/master` |
| Do `SKILLS_DIR` | Toda pasta com um `SKILL.md` |
| Do projeto | As que estão em `.claude/skills/` |

Para usar um repositório de skills:

```bash
git clone https://github.com/vitortrack/skills.git ~/projetos/skills
npm ci --prefix ~/projetos/skills/ub-mode/tools
```

Depois coloque `SKILLS_DIR=/home/voce/projetos/skills` no `.env` e rode
`docker compose up -d`. A pasta é montada só para leitura. Um `git pull` nela atualiza as
skills; para aparecer uma nova, rode `docker compose restart`.

O `/feature` segue o `CLAUDE.md` do projeto. Se ele manda usar as skills em uma ordem, o
agente usa. Você também pode chamar uma avulsa, como `/code-review`.

Plugin do Claude é instalado uma vez e fica salvo. Exemplo com o `ponytail`:

```bash
docker compose exec orca claude plugin marketplace add DietrichGebert/ponytail
docker compose exec orca claude plugin install ponytail@ponytail
```

### Regras

O `CLAUDE.md` desta pasta vale para todos os projetos e agentes. O `CLAUDE.md` do projeto se
soma a ele e prevalece. Depois de mudar o desta pasta, rode
`docker compose up -d --force-recreate`.

### Nome da branch

O padrão é `Card-XXX`. O Orca acrescenta o seu usuário (`seu-usuario/Card-1180`) até você
tirar o prefixo:

1. Abra **Configurações → Git e revisão**.
2. No topo à direita, troque **Linux local** por **orca-base**.
3. No prefixo de branch, escolha **nenhum**.

Se a branch sair com outro nome, o Claude renomeia antes do push, pela regra do `CLAUDE.md`.

## Problemas comuns

| O que aparece | O que fazer |
|---|---|
| `Could not resolve to a Repository` | O token não enxerga o repositório. Confira se o dono é a organização, se o repositório foi escolhido e se falta aprovação |
| O agente faz o commit, mas o push é negado | Confira se *Contents* e *Pull requests* estão em *Read and write* |
| A organização não aparece em *Resource owner* | Você não é membro da organização, ou ela bloqueia esse tipo de token. Fale com um administrador |
| "Este link aponta de volta para este dispositivo" | Marque a opção de túnel SSH e adicione |
| "Não foi possível pesquisar em GitHub" ao criar worktree | Não impede nada. Use o texto como nome |
| Worktree sem `node_modules` | O `orca.yaml` ainda não está na branch base, ou **Executar comando de configuração** estava desligado. Rode `install-deps` nela |
| `install-deps: command not found` | A worktree foi criada em **Linux local**, ou a imagem é antiga. Use `orca-base` e rode `docker compose up -d --build` |
| `npm ci` reclama que o lock não bate com o `package.json` | O lock da branch base está desatualizado. Corrija com `npm install` e leve o lock por PR |
| O projeto usa a versão errada do Node | Declare a versão. Veja [Versão da linguagem](#versão-da-linguagem) |
| `port is already allocated` ao subir | Outro programa usa a porta. Troque `ORCA_PORT` no `.env`, suba de novo e conecte com o endereço novo |
| Uma opção do `.env` não faz efeito | Uma variável de mesmo nome no seu terminal vence o `.env`. Confira com `env \| grep -E 'NODE_VERSION\|AGENTS\|ORCA_\|PROJECT_DIR'` e use `unset` |
| O Orca IDE não abre e fala em FUSE | Rode `APPIMAGE_EXTRACT_AND_RUN=1 ~/.local/opt/orca-ide/orca-linux.AppImage` ou instale o FUSE da sua distribuição |
| O servidor aparece desconectado | Rode `docker compose up -d` e veja `docker compose logs orca` |
| O `orca` no terminal começa a falar | É o leitor de tela do GNOME. O comando deste é `orca-ide` |

## Cuidados

- **Não peça nada no item da branch base** na barra lateral do Orca. Ele é a sua pasta
  principal do projeto, e o agente mexeria direto nela. Use sempre uma worktree.
- **Proteja a branch base no GitHub:** exija PR. É isso que garante que nenhum agente entre
  direto nela; as regras das skills são só instrução.
- **Token:** os agentes conseguem ler o `GH_TOKEN`. Limite os repositórios e a validade, e
  nunca mande o `.env` para o Git.
- **Segredos do projeto:** os `.env` dele são copiados para cada worktree, e o container tem
  acesso à internet. Um agente consegue usar a credencial de um banco remoto que esteja
  neles. Não deixe credencial de produção nem de staging com escrita.
- **Banco local e containers:** os agentes não acessam o Docker nem o que só atende em
  `127.0.0.1`, como um Postgres local. Teste que depende disso fica para você rodar na
  sua máquina.
- **Disco:** cada worktree com dependências ocupa espaço, que pode passar de 1 GB.
  Apague pelo Orca depois do merge.
- **Desinstalar:** apague `~/.local/opt/orca-ide` e
  `~/.local/share/applications/orca-ide.desktop`. O `install.sh` guarda o seu `settings.json`
  do Claude em `~/.claude/settings.json.before-orca`, porque o Orca acrescenta hooks nele.

## Testes

```bash
tests/apply.test.sh
```
