#!/bin/bash
# PostToolUse フック：.steering/YYYYMMDD-*/commits/*.md が書き込まれたとき自動コミット
# コミットメッセージはそのファイルの内容をそのまま使用する

INPUT=$(cat)
FILE_PATH=$(echo "$INPUT" | python3 -c "
import sys, json
try:
    d = json.load(sys.stdin)
    print(d.get('tool_input', {}).get('file_path', ''))
except Exception:
    print('')
" 2>/dev/null)

# パターン: .steering/YYYYMMDD-*/commits/* にマッチするファイルのみ処理
if ! echo "$FILE_PATH" | grep -qE '\.steering/[0-9]{8}-[^/]+/commits/[^/]+'; then
  exit 0
fi

# ファイルが存在し内容があること
if [[ ! -f "$FILE_PATH" ]]; then
  exit 0
fi

COMMIT_MSG=$(cat "$FILE_PATH")
if [[ -z "$COMMIT_MSG" ]]; then
  exit 0
fi

# git リポジトリルートを特定
GIT_ROOT=$(git -C "$(dirname "$FILE_PATH")" rev-parse --show-toplevel 2>/dev/null)
if [[ -z "$GIT_ROOT" ]]; then
  exit 0
fi

cd "$GIT_ROOT"

# 変更をすべてステージング
git add -A

# ステージング済みの変更がなければスキップ
if git diff --cached --quiet; then
  echo '{"systemMessage": "auto-commit: nothing to commit (working tree clean)"}'
  exit 0
fi

# コミット実行
git commit -m "$COMMIT_MSG"

echo "{\"systemMessage\": \"auto-commit: committed successfully\"}"
exit 0
