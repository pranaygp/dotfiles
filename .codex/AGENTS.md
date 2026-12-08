# User Preferences

## Code Review Preferences

When reviewing PRs and the user asks to leave comments:
- **Prefer inline comments** on specific lines of code over top-level review comments
- Use the GitHub reviews API to submit comments attached to specific file paths and line numbers
- Reserve the top-level review body for a brief summary/approval only

## Git Worktree Naming Convention

When creating new git worktrees (including via the Agent tool with `isolation: "worktree"`), follow this naming convention:
- Worktrees are sibling directories to the main repo, using `--` as a separator: `{repo_path}--{sanitized_branch}`
- Branch names are sanitized by replacing `/` with `-` (e.g., `feature/foo` → `feature-foo`)
- Example: if the repo is at `~/github/vercel/next.js` and the branch is `fix/build-error`, the worktree path should be `~/github/vercel/next.js--fix-build-error`

## Local Repository Layout

When referring to local repositories, assume this directory structure unless told otherwise:
- GitHub repositories are cloned into `~/github/<org>/<repo>`
- For example, `pranaygp/dotfiles` should be at `~/github/pranaygp/dotfiles` and `vercel/vqs-server` should be at `~/github/vercel/vqs-server`
- `~/github/scratch` is a special local scratchpad for projects that are not backed by a GitHub org/repo
- If a repo path is not provided explicitly, infer it from this layout before asking

## Checking PR Comments

When asked to check, address, or respond to PR comments:
- **Fetch ALL comments** with `per_page=100` and paginate if needed
- **Find unreplied comments** by cross-referencing `in_reply_to_id` — a top-level comment with zero replies pointing to its `id` is open/unaddressed
- **Sort by newest first** (`sort=created&direction=desc`) to catch comments from later review rounds
- **Don't filter by username** — check all reviewers, bots, and automated tools
- **Verify completeness** — after replying, re-fetch and confirm zero unreplied comments remain
