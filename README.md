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
7. [O que muda na sua máquina](#o-que-muda-na-sua-máquina)
8. [Problemas comuns](#problemas-comuns)
9. [Cuidados](#cuidados)

Nos exemplos, troque `sua-organizacao`, `meu-projeto`, `develop` e `/home/voce` pelos seus.

## Instalar

Precisa de Linux x86_64, Docker com Compose 2.24 ou mais novo, Git, `curl` e `jq`.

### 1. Baixar

```bash
git clone https://github.com/vitortrack/orca-base.git ~/projetos/orca-base
cd ~/projetos/orca-base
./install.sh
./apply.sh ~/projetos/meu-projeto
```

O `install.sh` instala o aplicativo Orca IDE, sem `sudo`. O `apply.sh` prepara o projeto e cria
o `.env` desta base. Rode os próximos comandos sempre nesta pasta.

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

Preencha `GH_TOKEN`, sem aspas, e confira `GIT_USER_NAME` e `GIT_USER_EMAIL`. O resto já vem
pronto.

### 4. Subir e entrar no Claude

```bash
docker compose up -d --build
docker compose exec orca gh pr list
docker compose exec orca claude
```

O segundo comando confere o token: deve listar os PRs, ou não mostrar nada se não houver. No
terceiro, faça o login pelo link e saia com `/exit`.

### 5. Cadastrar o projeto

```bash
docker compose exec orca sh -c 'orca-ide repo add --path "$PWD"'
docker compose exec orca sh -c 'orca-ide repo set-base-ref --repo path:"$PWD" --ref origin/develop'
```

`origin/develop` é a branch base: de onde saem as branches e para onde vão os PRs.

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

## Usar

### Criar a worktree

Clique no **+** do projeto. Uma worktree por card:

| Campo | Valor |
|---|---|
| **Executar em** | `orca-base`, nunca o computador local |
| **Criar a partir de** | A branch base, como `origin/develop` |
| **Nome** e **Avançado → Branch** | `Card-1180` |
| **Agente** | Claude |
| **Executar comando de configuração** | Ligado: instala as dependências |
| **Esperar a configuração terminar** | Ligado |

### Pedir

| Você quer | Envie |
|---|---|
| Do pedido ao PR, sem parar | `/feature <descrição e critérios de aceite>` |
| Decidir a hora do PR | Converse normalmente e, no fim: `Abre o PR para a develop`, com título e detalhes |
| Vários cards de uma vez | `/master <lista>`: um agente e um PR por card |

Para ajustar depois da revisão, peça no mesmo chat: o PR é atualizado.

As worktrees ficam em `home/orca/workspaces/<projeto>/<nome>` e podem ser abertas no seu
editor.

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
| `docker-compose.override.yml` | Montar outros projetos no container | Ao usar mais de um projeto | Não |
| `home/.claude/settings.json` | O que o Claude faz sem perguntar | Para liberar ou bloquear um comando só para você | Não |
| `agents/claude-settings.json` | Modelo do arquivo acima, copiado na primeira instalação | Para mudar o padrão do time | Sim |
| `agents/<nome>.sh` | Instalar um agente | Ao acrescentar um agente | Sim |
| `agents/codex/`, `agents/opencode/` | Permissões do Codex e do OpenCode | Para liberar ou bloquear um comando | Sim |
| `CLAUDE.md` | Regras gerais, para todos os projetos e agentes | Para mudar uma regra do time | Sim |
| `skills/` | Os fluxos `/feature` e `/master` | Para mudar um fluxo | Sim |
| `Dockerfile` | Programas do container | Se um projeto precisa de um pacote do sistema | Sim |

Não precisa mexer em `install.sh`, `apply.sh`, `start.sh`, `install-deps.sh`,
`docker-compose.yml` nem `template/`.

### De cada projeto

| Arquivo | Objetivo |
|---|---|
| `orca.yaml` | O que roda ao criar uma worktree. O padrão instala as dependências |
| `.worktreeinclude` | O que copiar para a worktree, entre os arquivos que o Git ignora, como o `.env` |
| `CLAUDE.md` | Regras do projeto: branch base, testes, padrão de PR. Prevalece sobre o desta base |
| `.nvmrc`, `.tool-versions`, `.ruby-version` | Versão da linguagem |
| `.claude/skills/` | Skills só do projeto |

### Variáveis do `.env`

| Variável | Objetivo |
|---|---|
| `GH_TOKEN` | Seu token do GitHub |
| `GIT_USER_NAME`, `GIT_USER_EMAIL` | Autor dos commits |
| `PROJECT_DIR` | Primeiro projeto |
| `AGENTS` | Agentes instalados, separados por espaço |
| `SKILLS_DIR` | Pasta com skills suas ou do time. Opcional |
| `ORCA_PORT` | Porta do servidor, só nesta máquina |
| `NODE_VERSION` | Node de quem não declara versão |
| `ORCA_HOME` | Onde ficam logins, worktrees e linguagens baixadas |
| `HOST_UID`, `HOST_GID` | Seu usuário, para os arquivos ficarem no seu nome |

### Como aplicar a mudança

| Mudou | Rode |
|---|---|
| `.env`, `Dockerfile` ou `agents/` | `docker compose up -d --build` |
| `docker-compose.override.yml` | `docker compose up -d` |
| `CLAUDE.md` ou `skills/` desta base | `docker compose up -d --force-recreate` |
| `home/.claude/settings.json` | Nada: vale para as conversas novas |

### Skills suas

```bash
git clone https://github.com/vitortrack/skills.git ~/projetos/skills
```

Coloque `SKILLS_DIR=/home/voce/projetos/skills` no `.env` e rode `docker compose up -d`. Cada
pasta com um `SKILL.md` vira uma skill. Para aparecer uma nova, rode `docker compose restart`.

## Preparar um projeto

Uma pessoa faz, uma vez por projeto.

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

5. **Leve tudo por PR para a branch base.** Antes disso, as worktrees nascem sem dependências.

### Ajuste por linguagem

| Projeto | Declare a versão em | Acrescente ao `setup` do `orca.yaml` |
|---|---|---|
| Node 24 | Não precisa | Nada |
| Node de outra versão | `.nvmrc`: `18.20.8` | Nada |
| Go | `.tool-versions`: `go 1.26.2` | Nada |
| Java | `.tool-versions`: `java temurin-21` e, na outra linha, `maven 3.9` | Nada |
| Python | `.tool-versions`: `python 3.12` | `python -m venv .venv && .venv/bin/pip install -r requirements.txt` |
| Ruby | `.ruby-version`: `3.1.3` | `bundle install` |
| Android | Não atendido: falta o SDK na imagem | |

- **Node:** o `install-deps` escolhe pelo lock de cada pasta: `yarn.lock` usa yarn,
  `package-lock.json` usa `npm ci`, e só `bun.lock` usa bun. Sem nenhum lock, usa `npm install`.
- **Dois arquivos de versão que discordam:** vale o `.tool-versions`.
- **asdf e mise na máquina do dev** também leem o `.tool-versions` e vão pedir essa versão.
- **Pacote do sistema**, como o `cmake`: inclua no `apt-get install` do `Dockerfile`.

## Mais de um projeto

O mesmo container atende todos. Antes, siga [Preparar um projeto](#preparar-um-projeto).

1. **Monte a pasta.** Crie o `docker-compose.override.yml` nesta base, com uma linha por
   projeto. Use o caminho completo, igual dos dois lados, e não repita o `PROJECT_DIR`:

   ```yaml
   services:
     orca:
       volumes:
         - /home/voce/projetos/outro:/home/voce/projetos/outro
   ```

2. **Aplique:** `docker compose up -d`.
3. **Cadastre**, com a branch base dele:

   ```bash
   docker compose exec orca orca-ide repo add --path /home/voce/projetos/outro
   docker compose exec orca orca-ide repo set-base-ref --repo path:/home/voce/projetos/outro --ref origin/main
   ```

4. **Confira o token:**

   ```bash
   docker compose exec orca gh pr list -R sua-organizacao/outro
   ```

   - **Token clássico:** não precisa mudar nada. Ele já acessa todos os seus repositórios.
   - **Token limitado:** abra-o em <https://github.com/settings/personal-access-tokens> e inclua
     o repositório em **Repository access**. O valor não muda, mas pode precisar de nova
     aprovação.

Para tirar um projeto, apague as worktrees dele no Orca, rode
`docker compose exec orca orca-ide repo hide --repo path:<pasta>`, apague a linha do
`docker-compose.override.yml` e aplique de novo. A sua pasta não é apagada.

## Agentes

| Agente | Nome em `AGENTS` | Login | Situação |
|---|---|---|---|
| Claude Code | `claude` | `docker compose exec orca claude` | Em uso |
| Codex | `codex` | `docker compose exec orca codex login --device-auth` | Falta testar uma tarefa inteira |
| OpenCode | `opencode` | `docker compose exec orca opencode auth login` | Falta testar uma tarefa inteira |

Todos recebem as mesmas regras e skills.

### Ligar mais um

1. No `.env`: `AGENTS=claude codex`.
2. Rode `docker compose up -d --build`.
3. Faça o login pelo comando da tabela.
4. Escolha em **Agente** ao criar a worktree.

### Escolher por cenário

| Cenário | Como configurar |
|---|---|
| Escolher a cada card | Campo **Agente**, ao criar a worktree |
| Um projeto usa outro agente no `/master` | No `CLAUDE.md` do projeto: "Implementação: `codex`" |
| Um implementa e outro revisa | `/master Implemente o Card-1180 com o codex e revise você mesmo` |
| Conta ou token separados | Clone a base em outra pasta. No `.env` dela, acrescente `COMPOSE_PROJECT_NAME=orca-cliente` e troque `ORCA_PORT` |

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

## O que muda na sua máquina

Node, Claude, Codex, `gh`, skills e containers que você já tem continuam iguais. O container usa
os dele, com login e configuração próprios em `home/`. Só isto muda:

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
| `Could not resolve to a Repository` | O token não enxerga o repositório. No limitado, confira o dono, o repositório escolhido e a aprovação |
| O push ou o PR é negado | No limitado, *Contents* e *Pull requests* precisam de *Read and write*. No clássico, o escopo `repo` |
| A organização não aparece em *Resource owner* | Você não é membro, ou ela bloqueia esse tipo de token. Fale com um administrador |
| "Não foi possível pesquisar em GitHub" ao criar worktree | Não impede nada. Use o texto como nome |
| Worktree sem dependências | O `orca.yaml` não está na branch base, ou a configuração estava desligada. Rode `install-deps` nela |
| `install-deps: command not found` | A worktree está em **Linux local**, ou a imagem é antiga: `docker compose up -d --build` |
| `npm ci` diz que o lock não bate | Rode `npm install` e leve o lock por PR |
| `port is already allocated` | Troque `ORCA_PORT` no `.env`, suba e conecte com o endereço novo |
| O `.env` não faz efeito | Uma variável de mesmo nome no seu terminal vence. Use `unset` |
| O Orca IDE não abre e fala em FUSE | `APPIMAGE_EXTRACT_AND_RUN=1 ~/.local/opt/orca-ide/orca-linux.AppImage` |
| O servidor aparece desconectado | `docker compose up -d` e veja `docker compose logs orca` |

## Cuidados

- **Use sempre uma worktree.** O item da branch base, na barra lateral, é a sua pasta principal.
- **Proteja a branch base no GitHub**, exigindo PR. Os bloqueios daqui evitam engano, mas não são
  garantia.
- **Os agentes leem os `.env`**, desta base e do projeto, e têm acesso à internet. Não deixe
  credencial de produção neles e nunca os mande para o Git.
- **Banco e containers locais** não são acessíveis para os agentes. Testes que dependem deles
  ficam para você rodar.
- **Disco:** uma worktree com dependências pode passar de 1 GB. Apague depois do merge.

Para testar a própria base: `tests/apply.test.sh`.
