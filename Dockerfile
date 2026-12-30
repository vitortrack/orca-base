ARG NODE_VERSION=24
FROM node:${NODE_VERSION}-bookworm

ARG ORCA_VERSION=1.4.326
ARG ORCA_SHA256=fe3427e08578d9472ab55fa0d417f0fcff70b60899839a76ef266446bfae3529
RUN curl -fsSL -o /usr/share/keyrings/githubcli.gpg https://cli.github.com/packages/githubcli-archive-keyring.gpg \
  && echo "deb [arch=amd64 signed-by=/usr/share/keyrings/githubcli.gpg] https://cli.github.com/packages stable main" > /etc/apt/sources.list.d/github-cli.list \
  && apt-get update \
  && apt-get install -y --no-install-recommends cmake gh jq python3-venv ripgrep \
  && git config --system credential.https://github.com.helper '!gh auth git-credential' \
  && git config --system url.https://github.com/.insteadOf git@github.com: \
  && rm -rf /var/lib/apt/lists/* \
  && curl -fsSL -o /tmp/orca.tar.gz "https://github.com/stablyai/orca/releases/download/v${ORCA_VERSION}/orca-server-linux-x64.tar.gz" \
  && echo "${ORCA_SHA256}  /tmp/orca.tar.gz" | sha256sum --check \
  && mkdir /opt/orca \
  && tar -xzf /tmp/orca.tar.gz -C /opt/orca --strip-components=1 \
  && rm /tmp/orca.tar.gz \
  && ln -s /opt/orca/bin/orca-ide /usr/local/bin/orca-ide

ARG MISE_VERSION=2026.12.21
ARG MISE_SHA256=43f7f3f2176f0cbf5ff69345604c86d55d6dacf062a73c5a4805b952afe406c0
RUN curl -fsSL -o /usr/local/bin/mise "https://github.com/jdx/mise/releases/download/v${MISE_VERSION}/mise-v${MISE_VERSION}-linux-x64" \
  && echo "${MISE_SHA256}  /usr/local/bin/mise" | sha256sum --check \
  && chmod 755 /usr/local/bin/mise \
  && echo 'export PATH="$HOME/.local/share/mise/shims:$PATH"' > /etc/profile.d/mise.sh
ENV MISE_IDIOMATIC_VERSION_FILE_ENABLE_TOOLS=node,ruby

ARG AGENTS=claude
COPY agents /opt/agents
RUN set -e; for agent in ${AGENTS}; do sh -e "/opt/agents/${agent}.sh"; done

RUN for tool in crapper dryer mutator; do \
    printf '#!/bin/sh\nexec /usr/local/bin/node "$HOME/.claude/skills/ub-mode/tools/%s.mjs" "$@"\n' "$tool" > "/usr/local/bin/$tool"; \
    chmod +x "/usr/local/bin/$tool"; \
  done
COPY start.sh /opt/start.sh
COPY install-deps.sh /usr/local/bin/install-deps

ARG HOST_UID=1000
ARG HOST_GID=1000
RUN groupmod -o -g "${HOST_GID}" node && usermod -o -u "${HOST_UID}" node
USER node
HEALTHCHECK --interval=30s --timeout=10s --start-period=30s CMD orca-ide status --json | jq -e '.result.runtime.reachable'
ENTRYPOINT ["/opt/start.sh"]
