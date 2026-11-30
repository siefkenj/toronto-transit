# Everything the report needs to build: Python 3.12 (the analysis uses only the standard library), Node.js 22 (the web
# page's build) and Typst 0.15.1 (the report). Also poppler-utils, whose pdftotext makes sources/text/ from new PDF
# sources. CI builds the report in this image too (.github/workflows/pages.yml), so a local build and CI's match.

FROM node:22-bookworm-slim AS node

FROM mcr.microsoft.com/devcontainers/python:3.12-bookworm

# Node.js and npm from the official image
COPY --from=node /usr/local/bin/node /usr/local/bin/node
COPY --from=node /usr/local/lib/node_modules /usr/local/lib/node_modules
RUN ln -s ../lib/node_modules/npm/bin/npm-cli.js /usr/local/bin/npm \
    && ln -s ../lib/node_modules/npm/bin/npx-cli.js /usr/local/bin/npx

RUN apt-get update \
    && apt-get install -y --no-install-recommends poppler-utils xz-utils \
    && rm -rf /var/lib/apt/lists/*

# Typst, pinned and checked against the release's published SHA-256 digests. To upgrade, change the version and both
# digests (https://api.github.com/repos/typst/typst/releases/tags/vX.Y.Z lists them).
ARG TYPST_VERSION=0.15.1
ARG TYPST_SHA256_X86_64=a6d077d0a95eed5a2eba715b2dae06be954f624ccbf85758a03f389ded33118c
ARG TYPST_SHA256_AARCH64=5aa8d74a3d906e60ea12a66ac2f37f8eef1b14cbad7182a745e393a10c23dcee
RUN set -eux; \
    arch="$(uname -m)"; \
    case "$arch" in \
        x86_64) sha="$TYPST_SHA256_X86_64" ;; \
        aarch64) sha="$TYPST_SHA256_AARCH64" ;; \
        *) echo "no Typst build for $arch" >&2; exit 1 ;; \
    esac; \
    name="typst-$arch-unknown-linux-musl"; \
    curl -fsSL -o /tmp/typst.tar.xz "https://github.com/typst/typst/releases/download/v$TYPST_VERSION/$name.tar.xz"; \
    echo "$sha  /tmp/typst.tar.xz" | sha256sum -c -; \
    tar -xJf /tmp/typst.tar.xz -C /tmp; \
    install -m 755 "/tmp/$name/typst" /usr/local/bin/typst; \
    rm -rf /tmp/typst.tar.xz "/tmp/$name"; \
    typst --version; node --version; npm --version; python3 --version
