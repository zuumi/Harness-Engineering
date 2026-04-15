---
name: "select-stack"
description: "仕様書から技術スタックを選定し、ルールファイルを生成する。spec-planner 完了後に実行する。"
argument-hint: "プロジェクト名（例: myapp）"
user-invocable: true
---

`tech-architect` エージェントを起動して、プロジェクト「$ARGUMENTS」の技術スタックを選定してください。

## tech-architect への引き渡し情報

仕様書パス:
- `./specs/$ARGUMENTS-infrastructure.md`
- `./specs/$ARGUMENTS-backend.md`
- `./specs/$ARGUMENTS-frontend.md`

## tech-architect の実施内容

1. 仕様書を読み込み、要件を分析する
2. 必要に応じてユーザーにチームスキル・インフラ制約をヒアリングする
3. 技術スタックを選定し、選定理由を明示する
4. 以下のルールファイルを生成する:
   - `.claude/rules/code-style.md`
   - `.claude/rules/test-strategy.md`
   - `.claude/rules/architecture.md`
5. `./specs/$ARGUMENTS-tech-stack.md` に技術スタック決定書を保存する

## 完了後のネクストステップ

tech-architect 完了後、オーケストレーターは `arch-reviewer` を `/review-stack $ARGUMENTS` で起動することをユーザーに案内する。
