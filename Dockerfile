# Playground for trying these dotfiles (especially Neovim) without
# touching your real setup. Build and run:
#
#   docker build -t dotfiles .
#   docker run -it --rm dotfiles
#
# To try the Monkey C LSP against a real project, mount the project and
# your Connect IQ SDK (read-only) into the container:
#
#   docker run -it --rm \
#     -v "$HOME/Projects/dry-run:/root/project" \
#     -v "$HOME/.Garmin/ConnectIQ:/root/.Garmin/ConnectIQ:ro" \
#     -w /root/project/garmin \
#     dotfiles nvim source/
#
# Then check the setup inside Neovim with :checkhealth garmin-monkeyc
# Without the SDK mount Neovim still starts fine; the Monkey C plugin
# just warns that no LanguageServer.jar was found.
FROM archlinux:latest

ENV HOME=/root
ENV NVM_DIR=/root/.nvm

# Tools the configs expect: shell, editors, search, direnv, Node via nvm,
# and Java + lua-language-server for the LSP setup.
RUN pacman -Syu --noconfirm \
      git base-devel zsh curl wget unzip direnv \
      python pyenv jenv \
      vim neovim lua-language-server jdk17-openjdk tree-sitter-cli \
      fzf fd ripgrep ast-grep luarocks composer \
    && pacman -Scc --noconfirm

RUN mkdir -p "$NVM_DIR" && \
    curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.3/install.sh | bash && \
    . "$NVM_DIR/nvm.sh" && \
    nvm install --lts && \
    nvm alias default 'lts/*'

# Copy this checkout (not a fresh clone), so local changes and PR
# branches are what actually gets tested.
COPY . /root/dotfiles
WORKDIR /root/dotfiles
RUN chmod +x install.sh && ./install.sh

# Pre-install Neovim plugins so the first start is ready to play with.
# Mason servers and Treesitter parsers install on first start.
RUN nvim --headless "+Lazy! sync" +qa

CMD ["/bin/zsh"]
