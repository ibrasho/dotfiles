# shellcheck shell=bash
# Keyword search over Claude Code's memory notes. The scripts live in
# ibrasho/dotclaude; this installs qmd (the indexer), links both commands onto
# PATH and creates the index. Safe to re-run: finished parts are skipped.
#
# Sourced under setup.sh's set -e, so every call that can fail is guarded: a
# missing search index must not abort the rest of setup.

# Pinned: memory-search reads qmd's SQLite tables directly, and a new release
# can change them. Bump deliberately; re-running setup.sh then installs it.
QMD_VERSION="2.9.0"
MEMORY_SEARCH_DIR="$HOME/.claude/scripts/memory-search"
QMD="$MEMORY_SEARCH_DIR/qmd"

# Keeps session transcripts out of the index. It covers only projects under
# /Volumes/Code, which is what ~/.claude/CLAUDE.md promises.
MEMORY_MASK="-Volumes-Code-*/memory/**/*.md"

# `qmd --version` prints "qmd 2.9.0 (aa247d0)". Prints nothing if qmd is missing.
# Goes through the wrapper, not a bare `qmd`: npm installs into one Herd Node
# version and the wrapper finds it whatever version is active.
installed_qmd_version() {
  "$QMD" --version 2>/dev/null | awk '{print $2}' || true
}

# The wrapper runs the first qmd it finds, so a copy left under another Node
# version hides the one just installed. Remove every copy that is not the pinned
# version, but only if the wrapper can reach a working pinned one: npm also exits
# 0 when it installs under a Node that is too old or outside these folders, and an
# old qmd is better than none. Keep this folder list the same as the wrapper's.
remove_stale_qmd() {
  local node_bin version pinned_found="" stale=()
  for node_bin in \
    "$HOME/Library/Application Support/Herd/config/nvm/versions/node"/*/bin \
    "$HOME/.nvm/versions/node"/*/bin \
    /opt/homebrew/bin \
    /usr/local/bin
  do
    [ -x "$node_bin/qmd" ] && [ -x "$node_bin/node" ] || continue
    version="$(PATH="$node_bin:$PATH" "$node_bin/qmd" --version 2>/dev/null | awk '{print $2}' || true)"
    if [ "$version" = "$QMD_VERSION" ]; then
      pinned_found=1
    else
      stale+=("$node_bin")
    fi
  done

  [ -n "$pinned_found" ] || return 0
  for node_bin in "${stale[@]}"; do
    [ -x "$node_bin/npm" ] || continue
    print_info "Removing old qmd from $node_bin"
    PATH="$node_bin:$PATH" "$node_bin/npm" uninstall -g @tobilu/qmd || true
  done
}

# Prints nothing if the collection does not exist.
indexed_mask() {
  "$QMD" collection show memory 2>/dev/null | sed -n 's/^ *Pattern: *//p' || true
}

if [ ! -x "$QMD" ] || [ ! -x "$MEMORY_SEARCH_DIR/memory-search" ]; then
  print_error "memory search skipped:" "$MEMORY_SEARCH_DIR is missing; clone or update dotclaude, then re-run setup.sh"
else
  print_info "Setting up Claude Code memory search"

  if [ "$(installed_qmd_version)" != "$QMD_VERSION" ]; then
    # Node comes from Herd, which is installed by hand, so a fresh machine has
    # no npm on the first run.
    if command -v npm >/dev/null 2>&1; then
      if npm install -g "@tobilu/qmd@$QMD_VERSION"; then
        remove_stale_qmd
      fi
    else
      print_error "npm not found:" "install Node 22 or later with Herd, then re-run setup.sh"
    fi
  fi

  qmd_found="$(installed_qmd_version)"
  if [ "$qmd_found" = "$QMD_VERSION" ]; then
    mkdir -p "$HOME/.local/bin" "$HOME/.claude/projects"
    safeSymlink "$MEMORY_SEARCH_DIR/memory-search" "$HOME/.local/bin/memory-search" "$DOTFILES_BACKUP"
    safeSymlink "$QMD" "$HOME/.local/bin/qmd" "$DOTFILES_BACKUP"

    # qmd cannot change a collection's mask, so a different one means removing and
    # re-adding it. That drops only the index; the notes are not touched. Ask first:
    # dotclaude's README tells people with code elsewhere to use their own mask.
    current_mask="$(indexed_mask)"
    if [ -n "$current_mask" ] && [ "$current_mask" != "$MEMORY_MASK" ]; then
      ask_for_confirmation "The memory index covers '$current_mask'. Rebuild it for '$MEMORY_MASK'?"
      if answer_is_yes; then
        "$QMD" collection remove memory || true
        current_mask="$(indexed_mask)"
      fi
    fi

    if [ -n "$current_mask" ] \
       || "$QMD" collection add "$HOME/.claude/projects" --name memory --mask "$MEMORY_MASK"; then
      print_success "memory search ready (notes matching ${current_mask:-$MEMORY_MASK})"
    else
      print_error "could not create the memory index;" "see $MEMORY_SEARCH_DIR/README.md"
    fi
  else
    print_error "memory search is inactive:" "it needs qmd $QMD_VERSION, found ${qmd_found:-none}"
  fi
fi
