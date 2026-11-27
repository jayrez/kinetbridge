#!/usr/bin/env bash
# Run as the same non-root user who will run Codex.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
[[ $EUID -ne 0 ]] || { echo 'Do not run agents as root.' >&2; exit 1; }
for cmd in git codex claude python3 timeout; do command -v "$cmd" || exit 1; done
codex --version
claude --version
python3 --version
codex login status
# Auth status is reported by native CLI; do not copy credentials to prompts.
claude auth status
for key in OPENAI_API_KEY CODEX_API_KEY ANTHROPIC_API_KEY ANTHROPIC_AUTH_TOKEN ANTHROPIC_BASE_URL CLAUDE_CODE_USE_BEDROCK CLAUDE_CODE_USE_VERTEX CLAUDE_CODE_USE_FOUNDRY; do
  if [[ -n ${!key:-} ]]; then printf 'CHECK: %s is set; verify billing/provider before proceeding (value hidden).\n' "$key"; fi
done
printf '\nDisk space and memory:\n'; df -h .; free -h
printf '\nGit status:\n'; git status --short
printf '\nOptional tools:\n'; for cmd in tmux node npm uv cmake gcc; do command -v "$cmd" || printf '%s not installed (may be needed later)\n' "$cmd"; done
printf '\nClaude smoke (uses account capacity):\n'
bash .agents/skills/claude-review/scripts/review.sh smoke
printf '\nDirect CLI preflight passed; nested Codex smoke still required.\n'
