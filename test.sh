#!/bin/bash
set -euo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
image="dev-env:test"
uid="$(id -u)"
gid="$(id -g)"

docker build \
    --build-arg USER_ID="${uid}" \
    --build-arg GROUP_ID="${gid}" \
    --tag "${image}" \
    "${script_dir}"

docker run --rm "${image}" bash -c '
    set -euo pipefail
    test "$(pwd)" = /dev-env
    test "$(id -u)" != 0
    rustc --version | grep -q "^rustc 1\.97\.1 "
    cargo --version
    cc --version
    go version | grep -q "^go version go1\.26\.5 "
    test "$(go env GOPATH)" = /home/ubuntu/go
    java --version | grep -q "^openjdk 25\.0\.3 "
    test "$(javac -version 2>&1)" = "javac 25.0.3"
    test "${JAVA_HOME}" = /opt/java/openjdk
    vim --version | grep -q "^VIM - Vi IMproved"
    nvim --version | grep -q "^NVIM v0\.12\.1$"
    test -f /home/ubuntu/.config/nvim/init.lua
    test -d /home/ubuntu/.local/share/nvim/lazy/NvChad
    command -v rg
    command -v fd
    tree-sitter --version | grep -q "^tree-sitter 0\.26\.11"
    test "$(getent passwd "$(id -u)" | cut -d: -f7)" = /bin/zsh
    test "${SHELL}" = /bin/zsh
    test -f /home/ubuntu/.oh-my-zsh/oh-my-zsh.sh
    test -f /home/ubuntu/.oh-my-zsh/custom/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh
    test -f /home/ubuntu/.oh-my-zsh/custom/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
    test -d /home/ubuntu/.oh-my-zsh/custom/plugins/zsh-completions/src
    zsh -ic "command -v rustc >/dev/null && command -v go >/dev/null"
'
