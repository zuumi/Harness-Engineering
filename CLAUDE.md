# プロジェクトルール

## 5エージェント連携パイプライン

このプロジェクトは `spec-planner` → `tech-architect` → `arch-reviewer` → `sprint-generator` → `app-evaluator` の5エージェントで構成される開発パイプラインを持つ。

### エージェント選択の基準

| 状況 | 使うエージェント |
|------|-----------------|
| 何を作るか決まっていない / 仕様書がない | `spec-planner` |
| 仕様書はあるが技術スタック・ルールファイルが未決定 | `tech-architect` |
| ルールファイルはあるが運用・セキュリティレビューが未実施 | `arch-reviewer` |
| レビュー承認済みで実装を進めたい | `sprint-generator` |
| 実装済みの機能を検証したい | `app-evaluator` |

**オーケストレーター（Claude本体）は実装も評価もしない。** 実装は `sprint-generator`、評価は `app-evaluator` に必ず委譲する。

---

## 仕様書の規約

- 保存先: 
    - `./specs/<プロジェクト名>-infrastructure.md`
    - `./specs/<プロジェクト名>-backend.md`
    - `./specs/<プロジェクト名>-frontend.md`
- `spec-planner` が生成した仕様書のパスを次のエージェントに必ず渡す
- 仕様書は `sprint-generator` が編集してよい（スプリント進捗の更新）

---

## エージェント間ハンドオフの規約

### spec-planner → tech-architect

`spec-planner` 完了後、オーケストレーターは以下を `tech-architect` に渡す:

```
仕様書パス:
  - ./specs/<name>-infrastructure.md
  - ./specs/<name>-backend.md
  - ./specs/<name>-frontend.md
```

### tech-architect → arch-reviewer

`tech-architect` 完了後、オーケストレーターは以下を `arch-reviewer` に渡す:

```
仕様書パス:
  - ./specs/<name>-infrastructure.md
  - ./specs/<name>-backend.md
  - ./specs/<name>-frontend.md
  - ./specs/<name>-tech-stack.md
ルールファイルパス:
  - .claude/rules/code-style.md
  - .claude/rules/test-strategy.md
  - .claude/rules/architecture.md
```

### arch-reviewer → sprint-generator（APPROVED の場合）

`arch-reviewer` が **APPROVED** を返した場合、オーケストレーターは以下を `sprint-generator` に渡す:

```
仕様書パス:
  - ./specs/<name>-infrastructure.md
  - ./specs/<name>-backend.md
  - ./specs/<name>-frontend.md
  - ./specs/<name>-tech-stack.md
ルールファイルパス:
  - .claude/rules/code-style.md
  - .claude/rules/test-strategy.md
  - .claude/rules/architecture.md
実装開始スプリント: Sprint 1（または再開スプリント番号）
実装対象: infrastructure / backend / frontend（どの仕様書から着手するか）
arch-reviewer の留意事項: [APPROVED レポートの申し送り事項]
```

### arch-reviewer → tech-architect（REQUEST_CHANGES の場合）

`arch-reviewer` が **REQUEST_CHANGES** を返した場合:
- オーケストレーターは `tech-architect` を再度呼び出す
- 渡す内容: arch-reviewer レポートの「tech-architect へのフィードバック」セクション全文
- tech-architect が修正後、再度 arch-reviewer でレビューする
- 最大リトライ回数: **2回**。2回失敗したらオーケストレーターがユーザーにエスカレーション

### sprint-generator → app-evaluator

`sprint-generator` は各スプリント完了後、以下を含む情報を渡す:

```
実装済みスプリント: Sprint N
仕様書パス: ./specs/<name>-{infrastructure|backend|frontend}.md（対象ファイル）
アプリURL / テスト実行コマンド
評価対象の受け入れ基準（スプリントに対応する章）
```

### app-evaluator → sprint-generator（失敗時）

`app-evaluator` が **FAILED** を返した場合:
- オーケストレーターは `sprint-generator` を再度呼び出す
- 渡す内容: 評価レポートの「ジェネレーターへのフィードバック」セクション全文
- 同一スプリントを修正してから再評価する（次スプリントに進まない）
- 最大リトライ回数: **3回**。3回失敗したらオーケストレーターがユーザーにエスカレーション

---

## スプリント進行ルール

1. **1スプリント1評価**: `sprint-generator` が1スプリントを実装したら、必ず `app-evaluator` を呼ぶ
2. **PASS確認後に次スプリントへ**: 評価がPASSするまで次スプリントに進まない
3. **スプリント番号の管理**: `sprint-generator` が仕様書内の進捗マーカーを更新する
4. **全スプリント完了**: 仕様書の全スプリントがPASSしたらパイプライン終了をユーザーに報告

---

## オーケストレーターの禁止事項

- コードを自分で書かない（`sprint-generator` に委譲）
- アプリを自分でテストしない（`app-evaluator` に委譲）
- 評価レポートを受け取らずに次スプリントへ進まない
- `spec-planner` を仕様書が既存の状態で呼ばない（仕様書の二重生成を防ぐ）
- `tech-architect` をルールファイルが既存の状態で呼ばない（ルールの二重生成を防ぐ）
- `arch-reviewer` の APPROVED なしに `sprint-generator` を呼ばない
- ルールファイル（`.claude/rules/code-style.md` 等）が存在しない状態で `sprint-generator` を呼ばない

---

## 環境変数・シークレットの取り扱い

### エージェントへの禁止事項

- **全エージェント（spec-planner / tech-architect / arch-reviewer / sprint-generator / app-evaluator）は `.env` を直接 Read してはならない**
- `.env` のパスを推測して読もうとする行為も禁止
- シークレット値をログ・レポート・コードにハードコードしてはならない

### 変数名の把握方法

環境変数の変数名を知る必要がある場合は `.env.example` を参照する:

```
参照先: ./.env.example
```

`.env.example` には変数名のみが記載されており、実際の値は含まれていない。

### エージェントが環境変数を使う場合

- コード内では `process.env.VARIABLE_NAME` / `os.environ["VARIABLE_NAME"]` などで参照する
- 実際の値が必要なテスト・評価を行う場合は、ユーザーに `.env` の設定を依頼し、シェル経由で実行する
- `app-evaluator` がアプリを起動・評価する際も同様（`Bash` でコマンド実行し、OSが `.env` から値を注入する）
