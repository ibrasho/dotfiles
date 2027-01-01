# shellcheck shell=bash
# Keyword search over Claude Code's memory notes. The scripts live in
# ibrasho/dotclaude; this installs qmd (the indexer), links both commands onto
# PATH and creates the index. Safe to re-run: finished parts are skipped.
#
# Sourced under setup.sh's set -e, so every call that can fail is guarded: a
# missing search index must not abort the rest of setup.

# Pinned: memory-search reads qmd's SQLite tables directly, and a new release
# can change them. Bump deliberately.
QMD_VERSION="2.9.0"
MEMORY_SEARCH_DIR="$HOME/.claude/scripts/memory-search"
QMD="$MEMORY_SEARCH_DIR/qmd"

if [ ! -x "$QMD" ] || [ ! -x "$MEMORY_SEARCH_DIR/memory-search" ]; then
  print_error "memory search skipped:" "$MEMORY_SEARCH_DIR is missing; clone or update dotclaude, then re-run setup.sh"
else
  print_info "Setting up Claude Code memory search"

  # Call the wrapper, not a bare `qmd`: npm installs into one Herd Node version
  # and the wrapper finds it whatever version is active.
  if ! "$QMD" --version >/dev/null 2>&1; then
    # Node comes from Herd, which is installed by hand, so a fresh machine has
    # no npm on the first run.
    if command -v npm >/dev/null 2>&1; then
      npm install -g "@tobilu/qmd@$QMD_VERSION" || true
    else
      print_error "npm not found:" "install Node 22 or later with Herd, then re-run setup.sh"
    fi
  fi

  if "$QMD" --version >/dev/null 2>&1; then
    mkdir -p "$HOME/.local/bin" "$HOME/.claude/projects"
    safeSymlink "$MEMORY_SEARCH_DIR/memory-search" "$HOME/.local/bin/memory-search" "$DOTFILES_BACKUP"
    safeSymlink "$QMD" "$HOME/.local/bin/qmd" "$DOTFILES_BACKUP"

    # The mask keeps session transcripts out of the index.
    if "$QMD" collection show memory >/dev/null 2>&1 \
       || "$QMD" collection add "$HOME/.claude/projects" --name memory \
            --mask "-Volumes-Code-*/memory/**/*.md"; then
      print_success "memory search ready"
    else
      print_error "could not create the memory index;" "see $MEMORY_SEARCH_DIR/README.md"
    fi
  else
    print_error "qmd is not installed; memory search is inactive" ""
  fi
fi
