#!/bin/bash
# Claude Code hook: runs the quick checks before `git commit`. Exit code 2 stops the command and shows the reason.
jq -r '.tool_input.command // empty' | grep -qE '\bgit\b.*\bcommit\b' || exit 0
"$CLAUDE_PROJECT_DIR/tools/check.sh" >&2 || exit 2
