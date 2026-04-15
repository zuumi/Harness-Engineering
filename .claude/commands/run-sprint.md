---
name: "run-sprint"
description: "指定スプリントを sprint-generator で実装し、app-evaluator で評価する。arch-reviewer の APPROVED 後に実行する。"
argument-hint: "プロジェクト名 スプリント番号 実装対象（例: myapp 1 infrastructure）"
user-invocable: true
---

以下の情報で `sprint-generator` エージェントを起動してスプリントを実装してください。

引数: $ARGUMENTS

引数のパース:
- 第1引数: プロジェクト名
- 第2引数: スプリント番号
- 第3引数: 実装対象（infrastructure / backend / frontend）

## sprint-generator への引き渡し情報

仕様書パス:
- `./specs/<プロジェクト名>-infrastructure.md`
- `./specs/<プロジェクト名>-backend.md`
- `./specs/<プロジェクト名>-frontend.md`
- `./specs/<プロジェクト名>-tech-stack.md`

ルールファイルパス:
- `.claude/rules/code-style.md`
- `.claude/rules/test-strategy.md`
- `.claude/rules/architecture.md`

実装開始スプリント: Sprint <スプリント番号>
実装対象: <実装対象>

## 実行フロー

1. sprint-generator がスプリントを実装する
2. 実装完了後、app-evaluator に評価を依頼する
3. **PASS**: 次スプリントへ進む（または全スプリント完了を報告）
4. **FAILED**: 同スプリントを修正・再評価（最大3回。超過時はユーザーにエスカレーション）

## 前提条件チェック

このコマンドを実行する前にオーケストレーターは以下を確認する:
- `./specs/<プロジェクト名>-tech-stack.md` が存在すること
- `.claude/rules/code-style.md` が存在すること
- `.claude/rules/test-strategy.md` が存在すること
- `.claude/rules/architecture.md` が存在すること
- arch-reviewer の APPROVED が取得済みであること

いずれか未満の場合は該当コマンド（`/select-stack` または `/review-stack`）の実行を促す。
