#!/bin/bash
# rm -rf コマンドの実行をブロックし、ユーザー承認を求めるフック
# PreToolUse (Bash) イベントで呼ばれる。標準入力にツール呼び出しの JSON が流れてくる。
# --dangerously-skip-permissions で起動していても、このフックは有効。

input=$(cat)

command=$(echo "$input" | python3 -c "
import sys, json
try:
    d = json.load(sys.stdin)
    print(d.get('tool_input', {}).get('command', ''))
except Exception:
    print('')
" 2>/dev/null)

# rm -rf / rm -fr パターンを検出（フラグ順不同・スペース有無に対応）
if echo "$command" | grep -qE '\brm\b[^|&;]*-[a-zA-Z]*r[a-zA-Z]*f|\brm\b[^|&;]*-[a-zA-Z]*f[a-zA-Z]*r|\brm\b[^|&;]*--recursive[^|&;]*--force|\brm\b[^|&;]*--force[^|&;]*--recursive'; then
    echo "🚫 ブロック: rm -rf の実行にはユーザーの明示的な承認が必要です。" >&2
    echo "   コマンド: $command" >&2
    echo "" >&2
    echo "   このコマンドを実行する前に、必ずユーザーに確認を求めてください。" >&2
    echo "   ユーザーが承認した場合のみ、再度実行してください。" >&2
    exit 2
fi

exit 0
