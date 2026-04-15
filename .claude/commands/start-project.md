---
name: "start-project"
description: "新規プロジェクトの仕様書作成を開始する。プロダクトアイデアを spec-planner に渡して仕様書を生成する。"
argument-hint: "プロダクトアイデア（1〜4行）"
user-invocable: true
---

以下のプロダクトアイデアをもとに、`spec-planner` エージェントを起動して仕様書を作成してください。

プロダクトアイデア:
$ARGUMENTS

## spec-planner への指示

- infrastructure / backend / frontend の3仕様書を `./specs/` に生成する
- スプリント計画を含む包括的な仕様書にする
- 完了後、生成した仕様書のパスを報告する

## 完了後のネクストステップ

spec-planner が仕様書を生成したら、オーケストレーターは以下を確認してユーザーに報告する:

1. 生成された仕様書のパス一覧
2. `tech-architect` に渡すべき情報（仕様書パス）
3. 次のステップとして `/select-stack` コマンドの使用を案内する
