# claude-box: Claude Code running unattended, isolated from the Mac (OpenSpec change claude-box).
# Everything is pinned: base and uv by digest, packages from Debian/Tailscale signed repos,
# npm packages by version (npm checks registry integrity), herdr-core by sha256.

# Stage "uv": Astral's official uv image, used only to copy the uv/uvx binaries (COPY --from=uv).
# @sha256 pins the exact image; a tag like 0.13.9 could be moved to different contents.
FROM ghcr.io/astral-sh/uv:0.13.9@sha256:d3b601f0c7b118bc1753febf7c41cc80981df678445e0254284eecf84db79a7d AS uv

# Stage "base": the real starting point of the box, pinned the same way.
FROM debian:trixie-slim@sha256:8aa5a7bf5a1955bddbe7d74fcdd0b91ab30e74362a8b73af672b0481b35b44a0 AS base

ARG CLAUDE_CODE_VERSION=2.1.331
ARG OPENSPEC_VERSION=1.3.1
ARG HERDR_CORE_VERSION=0.1.22
ARG HERDR_CORE_SHA256_ARM64=98757985245d45f8d73dd85e68b139b7f167c28488bb89edd9834c3f5a5cf4cf
ARG HERDR_CORE_SHA256_AMD64=3054ec3992ce80c5715d721caa9dcefa6056721d15dc113f4750afce763ba5df

ENV DEBIAN_FRONTEND=noninteractive \
    DISABLE_AUTOUPDATER=1 \
    NPM_CONFIG_UPDATE_NOTIFIER=false

# System packages. No sudo.
RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      bind9-dnsutils ca-certificates curl fish gh git gnupg iproute2 iptables jq less \
      nodejs npm openssh-server procps tini util-linux \
 && rm -rf /var/lib/apt/lists/*

# Tailscale from its signed apt repo.
RUN curl -fsSL https://pkgs.tailscale.com/stable/debian/trixie.noarmor.gpg \
      -o /usr/share/keyrings/tailscale-archive-keyring.gpg \
 && curl -fsSL https://pkgs.tailscale.com/stable/debian/trixie.tailscale-keyring.list \
      -o /etc/apt/sources.list.d/tailscale.list \
 && apt-get update && apt-get install -y --no-install-recommends tailscale \
 && rm -rf /var/lib/apt/lists/*

# Claude Code and OpenSpec, pinned; updates happen by rebuilding.
RUN npm install -g --no-fund --no-audit \
      "@anthropic-ai/claude-code@${CLAUDE_CODE_VERSION}" \
      "@fission-ai/openspec@${OPENSPEC_VERSION}" \
 && npm cache clean --force

COPY --from=uv /uv /uvx /usr/local/bin/

# herdr-core seed: copied into the home volume on first start (the app updates it there).
RUN set -eu; \
    case "$(dpkg --print-architecture)" in \
      arm64) target=linux-aarch64; sum="${HERDR_CORE_SHA256_ARM64}" ;; \
      amd64) target=linux-x86_64;  sum="${HERDR_CORE_SHA256_AMD64}" ;; \
      *) echo "unsupported architecture" >&2; exit 1 ;; \
    esac; \
    curl -fsSL -o /tmp/hc.tgz "https://releases.herdr.dev/core/${HERDR_CORE_VERSION}/herdr-core-${target}.tar.gz"; \
    echo "${sum}  /tmp/hc.tgz" | sha256sum -c -; \
    mkdir -p /opt/herdr-core; tar -xzf /tmp/hc.tgz -C /opt/herdr-core; rm /tmp/hc.tgz; \
    chmod 0755 /opt/herdr-core/herdr-core; ln -s herdr-core /opt/herdr-core/hc; \
    /opt/herdr-core/hc --version

# Users: "claude" runs everything (never root: the design drops all privileges, and Claude Code
# refuses to skip permission prompts as root); "tailscale" runs tailscaled. UIDs don't matter on
# Docker Desktop: files written to the Mac always end up owned by the Mac user.
RUN useradd -m -U -s /usr/bin/fish claude \
 && useradd -r -M -d /var/lib/tailscale -s /usr/sbin/nologin tailscale \
 && passwd -l root \
 && mkdir -p /etc/ssh/authorized_keys /var/lib/tailscale /var/lib/claude-box/ssh-hostkeys \
 && chown tailscale:tailscale /var/lib/tailscale && chmod 0700 /var/lib/tailscale \
 && chown claude:claude /var/lib/claude-box/ssh-hostkeys && chmod 0700 /var/lib/claude-box/ssh-hostkeys

# No setuid/setgid binaries: nothing can regain privileges.
RUN find / -xdev -perm /6000 -type f -exec chmod a-s {} + \
 && test -z "$(find / -xdev -perm /6000 -type f)"

# System dirs only: root processes inherit this, so it must never include an agent-writable dir.
ENV PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin

FROM base AS final
# Config and scripts, root-owned (git keeps only the exec bit, so modes are set here).
# sshd StrictModes needs root-owned, non-writable authorized_keys.
COPY --chown=root:root rootfs/ /
RUN chmod 0755 /usr/local/sbin/claude-box-entrypoint /usr/local/sbin/claude-box-firewall \
      /usr/local/bin/claude-box-supervisor /usr/local/bin/claude-box-healthcheck \
 && chmod 0755 /etc/ssh/authorized_keys /etc/claude-code \
 && chmod 0644 /etc/ssh/authorized_keys/claude /etc/ssh/sshd_config /etc/profile.d/claude-box.sh /etc/fish/conf.d/claude-box.fish \
      /etc/claude-code/managed-settings.json /etc/claude-code/CLAUDE.md
HEALTHCHECK --interval=60s --timeout=20s --start-period=60s CMD ["/usr/local/bin/claude-box-healthcheck"]
ENTRYPOINT ["/usr/bin/tini", "--", "/usr/local/sbin/claude-box-entrypoint"]
