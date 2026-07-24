# Local development environment

An Ubuntu 24.04 development image with Rust 1.97.1, Go 1.26.5, Eclipse Temurin
OpenJDK 25.0.3, Vim, and Neovim 0.12.1 configured with NvChad. It also includes
the native tools needed to compile common projects. The container runs as an
unprivileged user whose UID and GID match the host, preventing root-owned files
in the bind mount.

The interactive shell is Zsh with Oh My Zsh, Git/Docker/Rust/Go helpers, extra
completions, command autosuggestions, and syntax highlighting. All third-party
shell components are pinned to exact revisions during the image build.

NvChad and its plugins are installed during the image build. For icons to render
correctly, configure the host terminal to use a Nerd Font. Run `nvim` inside the
container to start it and use `:Lazy sync` when you intentionally want to update
the installed plugins. The image also includes `ripgrep`, `fd`, and the pinned
Tree-sitter CLI required by NvChad.

## Build and run

From the repository root, build the image:

```bash
./build.sh
```

Then change to the project you want to work on and launch the environment using
the absolute or relative path to `run.sh`:

```bash
cd /path/to/project
/path/to/docker-source/run.sh
```

The directory from which `run.sh` is invoked is mounted at `/dev-env`, which is
also the container's working directory. Exit the shell to remove the container.

## Docker Compose

Compose cannot discover the host UID and GID itself. Export them before the
first build:

```bash
LOCAL_UID="$(id -u)" LOCAL_GID="$(id -g)" docker compose build
docker compose run --rm dev
```

## Smoke test

The smoke test builds a separate image and verifies the working directory,
non-root user, pinned Rust, Go, Java and Neovim versions, NvChad, Vim, Cargo,
and the native C compiler:

```bash
./test.sh
```

To upgrade a toolchain, change its version in `Dockerfile`, `compose.yaml`, and
the expected version in `test.sh` together.
