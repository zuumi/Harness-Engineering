#!/bin/bash
# PostToolUse フック：Edit/Write 後にソースファイルを自動フォーマット
# 対象: Python (.py) — pyproject.toml + uv が存在する場合に ruff format を実行

INPUT=$(cat)
FILE_PATH=$(echo "$INPUT" | python3 -c "
import sys, json
try:
    d = json.load(sys.stdin)
    print(d.get('tool_input', {}).get('file_path', ''))
except Exception:
    print('')
" 2>/dev/null)

# ファイルパスが取得できない、またはファイルが存在しない場合はスキップ
if [[ -z "$FILE_PATH" || ! -f "$FILE_PATH" ]]; then
  exit 0
fi

# Python ファイルの場合: uv + ruff でフォーマット
if [[ "$FILE_PATH" == *.py ]]; then
  PROJECT_ROOT="$(git rev-parse --show-toplevel 2>/dev/null || echo "${CLAUDE_PROJECT_DIR:-$(pwd)}")"
  if [[ -f "$PROJECT_ROOT/pyproject.toml" ]] && command -v uv &>/dev/null; then
    cd "$PROJECT_ROOT" && uv run ruff format --quiet "$FILE_PATH" 2>/dev/null || true
  fi
fi

exit 0
