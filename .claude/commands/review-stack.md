---
name: "review-stack"
description: "tech-architect の成果物（技術スタック・ルールファイル）を arch-reviewer でレビューする。tech-architect 完了後に実行する。"
argument-hint: "プロジェクト名（例: myapp）"
user-invocable: true
---

`arch-reviewer` エージェントを起動して、プロジェクト「$ARGUMENTS」の技術スタックをレビューしてください。

## arch-reviewer への引き渡し情報

仕様書パス:
- `./specs/$ARGUMENTS-infrastructure.md`
- `./specs/$ARGUMENTS-backend.md`
- `./specs/$ARGUMENTS-frontend.md`
- `./specs/$ARGUMENTS-tech-stack.md`

ルールファイルパス:
- `.claude/rules/code-style.md`
- `.claude/rules/test-strategy.md`
- `.claude/rules/architecture.md`

## arch-reviewer の実施内容

1. 上記ファイルをすべて読み込む
2. ユーザーに**運用価値観**と**セキュリティ方針**をヒアリングする（必須）
3. ヒアリング結果をもとにレビューを実施する
4. APPROVED または REQUEST_CHANGES を返す

## 完了後のネクストステップ

- **APPROVED**: `/run-sprint $ARGUMENTS 1 infrastructure` でスプリント1を開始
- **REQUEST_CHANGES**: tech-architect にフィードバックを渡して再選定（最大2回）
