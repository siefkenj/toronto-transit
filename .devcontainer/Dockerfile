# Everything the report needs to build: Python 3.12 (the analysis uses only the standard library), Node.js 26 (the web
# page's build) and Typst 0.15.1 (the report). Also poppler-utils, whose pdftotext makes sources/text/ from new PDF
# sources; typstyle, the formatter tinymist uses; and vim, set as the editor and as git's editor and merge tool (as in
# the mat246 dev container). CI builds the report in this image too (.github/workflows/pages.yml), so a local build and
# CI's match.

FROM node:26-bookworm-slim AS node

FROM mcr.microsoft.com/devcontainers/python:3.12-bookworm

# Node.js and npm from the official image
COPY --from=node /usr/local/bin/node /usr/local/bin/node
COPY --from=node /usr/local/lib/node_modules /usr/local/lib/node_modules
RUN ln -s ../lib/node_modules/npm/bin/npm-cli.js /usr/local/bin/npm \
    && ln -s ../lib/node_modules/npm/bin/npx-cli.js /usr/local/bin/npx

RUN apt-get update \
    && apt-get install -y --no-install-recommends poppler-utils vim xz-utils \
    && rm -rf /var/lib/apt/lists/*

# vim as the editor everywhere: for git (commit messages, rebases), and for merges with `git mergetool`. These are
# system-wide git settings, so a ~/.gitconfig that VS Code copies in from the host still takes precedence.
ENV EDITOR=vim VISUAL=vim
RUN git config --system core.editor vim \
    && git config --system merge.tool vimdiff

# VS Code's Auto Attach debugger injects NODE_OPTIONS (and VSCODE_INSPECTOR_OPTIONS) into terminals, pointing at a
# bootloader.js in an extension folder; once that folder is updated the path goes stale and every node/npm command
# fails ("Cannot find module .../ms-vscode.js-debug/bootloader.js"). Unsetting them at the top of each shell fixes
# that without turning the debugger off (as the mat246 dev container does).
RUN for rc in /home/vscode/.bashrc /home/vscode/.zshrc /home/vscode/.profile; do \
        if [ -f "$rc" ]; then \
            printf '\n# Drop the stale VS Code Auto Attach debugger injection\nunset NODE_OPTIONS VSCODE_INSPECTOR_OPTIONS\n' >> "$rc"; \
        fi; \
    done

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

# typstyle, the formatter tinymist runs ("tinymist.formatterMode": "typstyle"), at the version matching Typst. It has
# no musl build for arm64, so that one is the glibc build.
ARG TYPSTYLE_VERSION=0.15.1
ARG TYPSTYLE_SHA256_X86_64=7aaa0b0fe54ee859c2e138c3f8d307960b06fe072ab9eb14bcf6ab50b5fe9c86
ARG TYPSTYLE_SHA256_AARCH64=2e7bff51079d2f1faaf8629972e79c3d51a3deeaf9b16386ea83334b94773ad1
RUN set -eux; \
    case "$(uname -m)" in \
        x86_64) name=typstyle-x86_64-unknown-linux-musl; sha="$TYPSTYLE_SHA256_X86_64" ;; \
        aarch64) name=typstyle-aarch64-unknown-linux-gnu; sha="$TYPSTYLE_SHA256_AARCH64" ;; \
        *) echo "no typstyle build for $(uname -m)" >&2; exit 1 ;; \
    esac; \
    curl -fsSL -o /tmp/typstyle "https://github.com/typstyle-rs/typstyle/releases/download/v$TYPSTYLE_VERSION/$name"; \
    echo "$sha  /tmp/typstyle" | sha256sum -c -; \
    install -m 755 /tmp/typstyle /usr/local/bin/typstyle; \
    rm /tmp/typstyle; \
    typstyle --version
