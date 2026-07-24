ARG GO_VERSION=1.26.5
ARG JAVA_VERSION=25.0.3_9
FROM golang:${GO_VERSION}-bookworm AS go-toolchain
FROM eclipse-temurin:${JAVA_VERSION}-jdk-noble AS java-toolchain

FROM ubuntu:24.04

ARG DEBIAN_FRONTEND=noninteractive
ARG USER_ID=1000
ARG GROUP_ID=1000
ARG RUST_VERSION=1.97.1
ARG GO_VERSION
ARG JAVA_VERSION
ARG NEOVIM_VERSION=0.12.1
ARG NVCHAD_COMMIT=e3572e1f5e1c297212c3deeb17b7863139ce663e
ARG TREE_SITTER_CLI_VERSION=0.26.11
ARG OH_MY_ZSH_COMMIT=677a4592b18c08ddea737f8aca70bac0e9fc9313
ARG ZSH_AUTOSUGGESTIONS_COMMIT=85919cd1ffa7d2d5412f6d3fe437ebdbeeec4fc5
ARG ZSH_SYNTAX_HIGHLIGHTING_COMMIT=1d85c692615a25fe2293bdd44b34c217d5d2bf04
ARG ZSH_COMPLETIONS_COMMIT=9903bae60284072de3fa0e3e20965f22368c5694
ARG TARGETARCH

RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential \
    ca-certificates \
    curl \
    fd-find \
    git \
    libclang-dev \
    libssl-dev \
    pkg-config \
    ripgrep \
    unzip \
    vim \
    zsh \
    && rm -rf /var/lib/apt/lists/*

# Ubuntu 24.04 ships an older Neovim than NvChad supports. Install the pinned
# upstream release archive and select the correct archive for the build target.
RUN case "${TARGETARCH}" in \
      amd64) nvim_arch=x86_64 ;; \
      arm64) nvim_arch=arm64 ;; \
      *) echo "Unsupported Neovim architecture: ${TARGETARCH}" >&2; exit 1 ;; \
    esac \
    && curl --proto '=https' --tlsv1.2 -sSfL \
      "https://github.com/neovim/neovim/releases/download/v${NEOVIM_VERSION}/nvim-linux-${nvim_arch}.tar.gz" \
      -o /tmp/neovim.tar.gz \
    && tar -xzf /tmp/neovim.tar.gz -C /opt \
    && mv "/opt/nvim-linux-${nvim_arch}" /opt/neovim \
    && ln -s /opt/neovim/bin/nvim /usr/local/bin/nvim \
    && ln -s /usr/bin/fdfind /usr/local/bin/fd \
    && rm /tmp/neovim.tar.gz

# Ubuntu 24.04 already provides this unprivileged account. Match it to the
# host user so files created in bind mounts retain the host's ownership.
RUN groupmod --gid "${GROUP_ID}" ubuntu \
    && usermod --uid "${USER_ID}" --gid "${GROUP_ID}" ubuntu \
    && usermod --shell /bin/zsh ubuntu \
    && mkdir -p /dev-env /home/ubuntu/.cargo /home/ubuntu/.rustup /home/ubuntu/go \
    && chown -R ubuntu:ubuntu /dev-env /home/ubuntu

COPY --from=go-toolchain /usr/local/go /usr/local/go
COPY --from=java-toolchain /opt/java/openjdk /opt/java/openjdk

USER ubuntu
ENV PATH="/home/ubuntu/.cargo/bin:/usr/local/go/bin:/home/ubuntu/go/bin:/opt/java/openjdk/bin:${PATH}" \
    CARGO_HOME="/home/ubuntu/.cargo" \
    RUSTUP_HOME="/home/ubuntu/.rustup" \
    GOPATH="/home/ubuntu/go" \
    GO_VERSION="${GO_VERSION}" \
    JAVA_HOME="/opt/java/openjdk" \
    JAVA_VERSION="${JAVA_VERSION}"

ENV SHELL="/bin/zsh" \
    ZSH="/home/ubuntu/.oh-my-zsh"

RUN curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs \
    | sh -s -- -y --default-toolchain "${RUST_VERSION}" --profile minimal \
    && cargo install --locked --version "${TREE_SITTER_CLI_VERSION}" tree-sitter-cli

# Install the official starter at a fixed revision, then let lazy.nvim resolve
# and install the NvChad plugin set during the image build.
RUN mkdir -p /home/ubuntu/.config/nvim \
    && cd /home/ubuntu/.config/nvim \
    && git init \
    && git remote add origin https://github.com/NvChad/starter.git \
    && git fetch --depth 1 origin "${NVCHAD_COMMIT}" \
    && git checkout --detach FETCH_HEAD \
    && rm -rf .git \
    && nvim --headless "+Lazy! sync" +qa

# Install Oh My Zsh and its companion plugins at fixed revisions. Using fetch
# by commit keeps the image reproducible without retaining repository metadata.
RUN set -e \
    && install_plugin() { \
      destination="$1"; repository="$2"; revision="$3"; \
      mkdir -p "${destination}"; \
      git -C "${destination}" init; \
      git -C "${destination}" remote add origin "${repository}"; \
      git -C "${destination}" fetch --depth 1 origin "${revision}"; \
      git -C "${destination}" checkout --detach FETCH_HEAD; \
      rm -rf "${destination}/.git"; \
    }; \
    install_plugin "${ZSH}" https://github.com/ohmyzsh/ohmyzsh.git "${OH_MY_ZSH_COMMIT}"; \
    install_plugin "${ZSH}/custom/plugins/zsh-autosuggestions" https://github.com/zsh-users/zsh-autosuggestions.git "${ZSH_AUTOSUGGESTIONS_COMMIT}"; \
    install_plugin "${ZSH}/custom/plugins/zsh-syntax-highlighting" https://github.com/zsh-users/zsh-syntax-highlighting.git "${ZSH_SYNTAX_HIGHLIGHTING_COMMIT}"; \
    install_plugin "${ZSH}/custom/plugins/zsh-completions" https://github.com/zsh-users/zsh-completions.git "${ZSH_COMPLETIONS_COMMIT}"

COPY --chown=ubuntu:ubuntu zshrc /home/ubuntu/.zshrc

WORKDIR /dev-env
CMD ["/bin/zsh"]
