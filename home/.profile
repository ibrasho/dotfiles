# Load the shell dotfiles (POSIX sh compatible: no arrays, no `local`)
for file in .sh_path .sh_exports .sh_functions .sh_aliases; do
  if [ -r "$HOME/$file" ] && [ -f "$HOME/$file" ]; then
    . "$HOME/$file"
  fi
done
unset file

# Mise version manager (replaces rbenv, nvm, etc.)
# Zsh activates mise itself in .zshrc; only handle bash here.
if [ -z "$ZSH_VERSION" ] && command -v mise >/dev/null 2>&1; then
  eval "$(mise activate bash)"
fi

# User-level binaries (claude, dcg, uv, memory-search). Done here rather than by
# sourcing ~/.local/bin/env: only some installers create that file, so a fresh
# machine would not find these commands.
case ":$PATH:" in
  *:"$HOME/.local/bin":*) ;;
  *) PATH="$HOME/.local/bin:$PATH"; export PATH ;;
esac
