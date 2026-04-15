#!/bin/bash
# .env ファイルへの Edit / Write をブロックするフック
# PreToolUse イベントで呼ばれる。標準入力にツール呼び出しの JSON が流れてくる。

input=$(cat)

file_path=$(echo "$input" | python3 -c "
import sys, json
try:
    d = json.load(sys.stdin)
    print(d.get('tool_input', {}).get('file_path', ''))
except Exception:
    print('')
" 2>/dev/null)

# .env または .env.xxx にマッチする場合にブロック
if echo "$file_path" | grep -qE '(^|/)\.env(\.[^/]*)?$'; then
    echo "🚫 ブロック: .env ファイルの編集は禁止されています。" >&2
    echo "   対象ファイル: $file_path" >&2
    echo "   シークレットの変更はターミナルで手動で行ってください。" >&2
    exit 2
fi

exit 0
