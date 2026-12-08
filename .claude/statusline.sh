#!/usr/bin/env bash
# Claude Code statusline — mirrors starship prompt layout
# Left:  github(org/repo) {worktree} subdir
# Right: git_branch github_pr git_status | model context%

input=$(cat)
cwd=$(echo "$input" | jq -r '.workspace.current_dir')
model=$(echo "$input" | jq -r '.model.display_name')
context_pct=$(echo "$input" | jq -r '(.context.remaining_tokens / .context.total_tokens * 100) | floor // empty')

# ── Left: repo / directory ──────────────────────────────────
if [[ $cwd == "$HOME/github/"*/* ]]; then
  relative="${cwd#$HOME/github/}"
  org=$(echo "$relative" | cut -d'/' -f1)
  full_repo=$(echo "$relative" | cut -d'/' -f2)
  rest=$(echo "$relative" | cut -d'/' -f3-)

  if [[ "$full_repo" == *"--"* ]]; then
    repo="${full_repo%%--*}"
    wt_branch="${full_repo#*--}"
    printf '\033[3;32mgithub(\033[1;4m%s/%s\033[0m\033[3;32m)\033[0m ' "$org" "$repo"
    printf '\033[1;33m{%s}\033[0m ' "$wt_branch"
  else
    printf '\033[3;32mgithub(\033[1;4m%s/%s\033[0m\033[3;32m)\033[0m ' "$org" "$full_repo"
  fi
  [[ -n "$rest" ]] && printf '\033[1;36m%s\033[0m ' "$rest"
else
  printf '\033[1;36m%s\033[0m ' "$(basename "$cwd")"
fi

# ── Right: git info ─────────────────────────────────────────
if git -C "$cwd" rev-parse --git-dir >/dev/null 2>&1; then

  # git branch (bold purple,  symbol — matches starship git_branch)
  branch=$(git -C "$cwd" branch --show-current 2>/dev/null)
  [[ -n "$branch" ]] && printf '\033[1;35m %s\033[0m ' "$branch"

  # github PR (cached via bkt — matches starship custom.github_pr)
  if command -v bkt >/dev/null 2>&1; then
    scope="$(git -C "$cwd" rev-parse --show-toplevel):${branch}"
    data=$(bkt --ttl=10m --stale=30s --scope="$scope" -- gh pr view --json number,state,isDraft,reviewDecision 2>/dev/null)
    if [ $? -eq 0 ] && [ -n "$data" ]; then
      number=$(echo "$data" | jq -r '.number')
      state=$(echo "$data" | jq -r '.state')
      isDraft=$(echo "$data" | jq -r '.isDraft')
      review=$(echo "$data" | jq -r '.reviewDecision')
      if [ "$state" = "MERGED" ]; then color='\033[38;2;137;87;229m'; icon=' '
      elif [ "$state" = "CLOSED" ]; then color='\033[31m'; icon=' '
      elif [ "$isDraft" = "true" ]; then color='\033[90m'; icon=' '
      elif [ "$review" = "APPROVED" ]; then color='\033[32m'; icon=' '
      elif [ "$review" = "CHANGES_REQUESTED" ]; then color='\033[31m'; icon=' '
      else color='\033[33m'; icon=' '
      fi
      printf "${color}${icon}#${number}\033[0m "
    else
      # warm the cache in background
      bkt --ttl=10m --scope="$scope" --warm -- gh pr view --json number,state,isDraft,reviewDecision >/dev/null 2>&1 &
    fi
  fi

  # git status (yellow — matches starship git_status)
  status=""
  ahead=$(git -C "$cwd" rev-list --count '@{u}..HEAD' 2>/dev/null)
  behind=$(git -C "$cwd" rev-list --count 'HEAD..@{u}' 2>/dev/null)
  [[ "$ahead" -gt 0 ]] 2>/dev/null && status+="⇡${ahead}"
  [[ "$behind" -gt 0 ]] 2>/dev/null && status+="⇣${behind}"
  staged=$(git -C "$cwd" diff --cached --numstat 2>/dev/null | wc -l | tr -d ' ')
  modified=$(git -C "$cwd" diff --numstat 2>/dev/null | wc -l | tr -d ' ')
  untracked=$(git -C "$cwd" ls-files --others --exclude-standard 2>/dev/null | wc -l | tr -d ' ')
  deleted=$(git -C "$cwd" diff --diff-filter=D --name-only 2>/dev/null | wc -l | tr -d ' ')
  conflicts=$(git -C "$cwd" diff --name-only --diff-filter=U 2>/dev/null | wc -l | tr -d ' ')
  [[ "$conflicts" -gt 0 ]] && status+="="
  [[ "$staged" -gt 0 ]] && status+="+"
  [[ "$modified" -gt 0 ]] && status+="!"
  [[ "$untracked" -gt 0 ]] && status+="?"
  [[ "$deleted" -gt 0 ]] && status+="✘"
  [[ -n "$status" ]] && printf '\033[33m%s\033[0m ' "$status"
fi

# ── Model + context ─────────────────────────────────────────
printf '| %s' "$model"
if [[ -n "$context_pct" ]]; then
  if [[ "$context_pct" -le 10 ]]; then
    printf ' \033[31m%s%%\033[0m' "$context_pct"
  elif [[ "$context_pct" -le 30 ]]; then
    printf ' \033[33m%s%%\033[0m' "$context_pct"
  else
    printf ' \033[2m%s%%\033[0m' "$context_pct"
  fi
fi
