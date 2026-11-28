# syntax=docker/dockerfile:1.7

FROM docker.io/library/node:26.13.1-bookworm-slim@sha256:0042e17d232a87a2cd485be1da7900fca4d10a4ad11b29e9285da1d2e54798c9

ARG TARGETARCH
ARG PNPM_VERSION=12.23.0
ARG TASK_VERSION=3.54.0
ARG TASK_SHA256_AMD64=680859dbb4d881a9c72d4d9a8f510825450849af8567deacd7302c01124416fb
ARG TASK_SHA256_ARM64=d7189d439d4a6058e39e1b2acd7c8b27acd4856691b408f23b242e4294e1df5b

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

RUN apt-get update \
    && apt-get install --yes --no-install-recommends \
      ca-certificates \
      curl \
      default-mysql-client \
      git \
      iproute2 \
      jq \
      less \
      netcat-openbsd \
      openssh-client \
      procps \
      sudo \
      unzip \
    && npm install --global "pnpm@${PNPM_VERSION}" \
    && case "${TARGETARCH}" in \
      amd64) task_sha256="${TASK_SHA256_AMD64}" ;; \
      arm64) task_sha256="${TASK_SHA256_ARM64}" ;; \
      *) echo "Unsupported Task architecture: ${TARGETARCH}" >&2; exit 1 ;; \
    esac \
    && task_archive="/tmp/task_linux_${TARGETARCH}.tar.gz" \
    && curl --fail --location --show-error --silent \
      "https://github.com/go-task/task/releases/download/v${TASK_VERSION}/task_linux_${TARGETARCH}.tar.gz" \
      --output "${task_archive}" \
    && printf '%s  %s\n' "${task_sha256}" "${task_archive}" | sha256sum --check --strict \
    && tar --extract --gzip --file "${task_archive}" --directory /usr/local/bin task \
    && task --version \
    && pnpm --version \
    && find /tmp -mindepth 1 -maxdepth 1 -name 'task_linux_*.tar.gz' -delete \
    && apt-get clean \
    && find /var/lib/apt/lists -mindepth 1 -delete

ENV PNPM_HOME=/home/node/.local/share/pnpm
ENV PATH=${PNPM_HOME}:${PATH}

COPY --chmod=0755 scripts/container/prepare-dependency-volume.sh \
  /usr/local/sbin/prepare-dependency-volume
RUN printf '%s\n' \
      'node ALL=(root) NOPASSWD: /usr/local/sbin/prepare-dependency-volume' \
      >/etc/sudoers.d/devenv-dependency-volume \
    && chmod 0440 /etc/sudoers.d/devenv-dependency-volume \
    && visudo --check --file=/etc/sudoers.d/devenv-dependency-volume

WORKDIR /workspaces/devenv-hello-world
RUN mkdir -p /workspaces/devenv-hello-world/node_modules \
    && chown node:node /workspaces/devenv-hello-world/node_modules
USER node

CMD ["sleep", "infinity"]
