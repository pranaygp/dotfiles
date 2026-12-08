#!/usr/bin/env bash
# Composite Claude Code statusline.
#
# Renders the existing personal statusline (~/.claude/statusline.sh) intact,
# then appends an overlay line from the workflow repo's
# internal-dev-workbench skill — when it has anything to say. The overlay
# brings its own bold + bright styling. Stays additive: the personal line is
# always shown; the overlay is silent when no portless dev session is running,
# the script is missing (e.g. inside a worktree where the workflow repo isn't
# checked out), or anything else goes wrong.

set -u

input=""
if [ ! -t 0 ]; then
  input=$(cat)
fi

# Existing personal statusline (no trailing newline by design)
printf '%s' "$input" | bash "$HOME/.claude/statusline.sh"

# internal-dev-workbench portless overlay (worktree-aware, silent when
# nothing to show). The overlay script emits its own bold + bright color
# styling, so we don't wrap it in any additional ANSI sequences here.
overlay=""
overlay_script="$HOME/github/vercel/workflow/skills/internal-dev-workbench/statusline.sh"
if [ -x "$overlay_script" ]; then
  overlay=$(printf '%s' "$input" | bash "$overlay_script" 2>/dev/null || true)
fi

if [ -n "$overlay" ]; then
  printf '\n%s' "${overlay%$'\n'}"
fi
